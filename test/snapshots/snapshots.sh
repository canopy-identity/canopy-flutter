#!/bin/sh
# Draws every state of the embedded forms in two looks, flutter-android (the
# test renderer on this computer, as on an Android phone) and flutter-ios (the
# engine on an iPhone SE (3rd generation) simulator), and either checks the
# images against the approved ones or records new ones.
#
#   snapshots.sh check [look]
#       Compares against the snapshots repository at the commit in
#       test/snapshots/pin, fetched into build/snapshots, or against the
#       checkout CANOPY_SNAPSHOTS_REFERENCE names. Exits non-zero when any
#       state differs, with each one's images under build/snapshots/failures.
#
#   snapshots.sh record <checkout of canopy-mobile-snapshots> [look]
#       Replaces the checkout's flutter-android and flutter-ios folders with
#       every state drawn now, and writes rendered-with.txt in each. Commits
#       nothing.
#
# Both looks are drawn unless one is named. The brand variant is drawn with
# the look in the fixtures folder of the same checkout.
#
# The simulator is the one named "Canopy Snapshots" on the iOS runtime of the
# selected Xcode's simulator SDK, created when there is none. It is set to the
# largest accessibility text size while the images are drawn, set back after,
# and shut down afterwards if this script booted it.

set -eu

root=$(cd "$(dirname "$0")/../.." && pwd)
work="$root/build/snapshots"
repository=https://github.com/canopy-identity/canopy-mobile-snapshots.git
looks="flutter-android flutter-ios"
device_name="Canopy Snapshots"
device_type=com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation
largest_text=accessibility-extra-extra-extra-large
udid=
booted_here=
text_size=

usage() {
  echo "usage: $0 check [look] | record <checkout of canopy-mobile-snapshots> [look]" >&2
  echo "looks: $looks" >&2
  exit 64
}

restore() {
  if [ -n "$text_size" ]; then
    xcrun simctl ui "$udid" content_size "$text_size" >/dev/null 2>&1 || true
  fi

  if [ -n "$booted_here" ]; then
    xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
  fi
}

trap restore EXIT INT TERM

# The Flutter SDK, as `flutter --version --machine` reports it.
flutter_json=$(flutter --version --machine 2>/dev/null)
flutter_value() {
  echo "$flutter_json" | jq -r ".$1"
}

# The runtime the simulator SDK is built for, as "<identifier> <version> <build>".
runtime() {
  sdk=$(xcrun --sdk iphonesimulator --show-sdk-version)
  found=$(xcrun simctl list runtimes --json | jq -r --arg sdk "$sdk" '
    [.runtimes[] | select(.platform == "iOS" and .isAvailable
      and (.version == $sdk or (.version | startswith($sdk + "."))))][0]
    | select(. != null) | "\(.identifier) \(.version) \(.buildversion)"')

  if [ -z "$found" ]; then
    echo "No iOS $sdk simulator runtime is installed (Xcode > Settings > Components)." >&2
    exit 1
  fi

  echo "$found"
}

# Finds the "Canopy Snapshots" simulator on the runtime, or creates it, boots
# it, and sets it to the largest text size.
boot() {
  runtime_id=$1
  udid=$(xcrun simctl list devices --json | jq -r --arg runtime "$runtime_id" \
    --arg name "$device_name" \
    '[.devices[$runtime][]? | select(.name == $name and .isAvailable)][0].udid // empty')

  if [ -z "$udid" ]; then
    udid=$(xcrun simctl create "$device_name" "$device_type" "$runtime_id")
    echo "Created the $device_name simulator ($udid)."
  fi

  state=$(xcrun simctl list devices --json |
    jq -r --arg udid "$udid" '[.devices[][] | select(.udid == $udid)][0].state')

  if [ "$state" != "Booted" ]; then
    booted_here=1
    xcrun simctl bootstatus "$udid" -b >/dev/null
  fi

  size=$(xcrun simctl ui "$udid" content_size)

  if [ "$size" != "$largest_text" ]; then
    text_size=$size
    xcrun simctl ui "$udid" content_size "$largest_text"
  fi
}

# The fixtures folder of a checkout of the snapshots repository: what the
# brand variant is drawn with on every platform.
fixtures() {
  if [ ! -f "$1/fixtures/brand-theme.json" ] || [ ! -f "$1/fixtures/brand-logo.png" ]; then
    echo "$1/fixtures has no brand-theme.json and brand-logo.png to draw the brand variant." >&2
    exit 1
  fi

  echo "$1/fixtures"
}

# Draws a look in a mode, with its images directory, the fixtures one and,
# comparing, the failures one. Its output goes to build/snapshots/<look>.log.
run_tests() {
  look=$1
  mode=$2
  shift 2
  log="$work/$look.log"
  defines="--dart-define=CANOPY_SNAPSHOTS_MODE=$mode
    --dart-define=CANOPY_SNAPSHOTS=$1
    --dart-define=CANOPY_SNAPSHOTS_FIXTURES=$2
    --dart-define=CANOPY_SNAPSHOTS_FAILURES=${3:-}"

  mkdir -p "$work"

  case $look in
  flutter-android)
    # shellcheck disable=SC2086
    (cd "$root" && flutter test test/snapshots/flutter_android.dart \
      --reporter failures-only $defines \
      --dart-define=FLUTTER_ROOT="$(flutter_value flutterRoot)") >"$log" 2>&1
    ;;
  flutter-ios)
    set -- $(runtime)
    boot "$1"
    # shellcheck disable=SC2086
    (cd "$root/example" && flutter test integration_test/flutter_ios.dart \
      -d "$udid" --reporter failures-only $defines \
      --dart-define=CANOPY_SNAPSHOTS_ROOT="$root") >"$log" 2>&1
    ;;
  esac
}

# What a look's images were drawn with, one "name: value" line each.
rendered_with() {
  echo "flutter: $(flutter_value frameworkVersion) ($(flutter_value frameworkRevision | cut -c 1-10))"
  echo "dart: $(flutter_value dartSdkVersion)"
  echo "engine: $(flutter_value engineRevision | cut -c 1-10)"

  if [ "$1" = flutter-ios ]; then
    set -- $(runtime)
    xcode=$(xcodebuild -version | tr '\n' ' ' | sed 's/ Build version / (/; s/ *$/)/')
    echo "xcode: $xcode"
    echo "runtime: iOS $2 ($3)"
    echo "device: iPhone SE (3rd generation)"
  fi
}

# The looks named on the command line, or both.
chosen() {
  if [ -z "${1:-}" ]; then
    echo "$looks"

    return
  fi

  case " $looks " in
  *" $1 "*) echo "$1" ;;
  *) usage ;;
  esac
}

check() {
  if [ -n "${CANOPY_SNAPSHOTS_REFERENCE:-}" ]; then
    reference=$(cd "$CANOPY_SNAPSHOTS_REFERENCE" && pwd)
  else
    pin=$(tr -d '[:space:]' <"$root/test/snapshots/pin")
    reference="$work/reference"
    mkdir -p "$reference"
    git -C "$reference" init -q
    git -C "$reference" fetch -q --depth 1 "$repository" "$pin"
    git -C "$reference" checkout -q --force FETCH_HEAD
    git -C "$reference" clean -q -f -d -x
  fi

  brand=$(fixtures "$reference")
  failures="$work/failures"
  rm -rf "$failures"
  mkdir -p "$failures"
  failed=

  for look in $(chosen "${1:-}"); do
    if [ ! -d "$reference/$look" ]; then
      echo "$reference has no $look folder of approved images." >&2
      exit 1
    fi

    approved=$(sed -n -E 's/^(flutter|runtime): //p' "$reference/$look/rendered-with.txt" 2>/dev/null || true)
    here=$(rendered_with "$look" | sed -n -E 's/^(flutter|runtime): //p')

    if [ "$approved" != "$here" ]; then
      echo "Note: the approved $look images were drawn with" \
        "$(echo "${approved:-unrecorded tools}" | paste -s -d ',' - | sed 's/,/, /g'), this run draws with" \
        "$(echo "$here" | paste -s -d ',' - | sed 's/,/, /g'). Differences may come from the tools, not the change."
    fi

    started=$(date +%s)

    if run_tests "$look" compare "$reference/$look" "$brand" "$failures/$look"; then
      echo "$look: every state matches its approved image ($(($(date +%s) - started))s)."
    else
      failed=1
      echo "$look: states differ from their approved images, or the tests failed:" >&2

      if [ -s "$failures/$look/failures.txt" ]; then
        sed 's/^/  /' "$failures/$look/failures.txt" >&2
      else
        tail -n 40 "$work/$look.log" >&2
      fi
    fi
  done

  if [ -n "$failed" ]; then
    echo "Each differing state's actual, expected and diff images are in $failures;" \
      "the full output of each look is in $work/<look>.log." >&2
    exit 1
  fi
}

record() {
  [ -d "$1" ] || usage
  checkout=$(cd "$1" && pwd)
  brand=$(fixtures "$checkout")

  for look in $(chosen "${2:-}"); do
    target="$checkout/$look"
    rm -rf "$target"
    mkdir -p "$target"
    started=$(date +%s)

    if ! run_tests "$look" record "$target" "$brand"; then
      echo "$look: the tests failed:" >&2
      tail -n 40 "$work/$look.log" >&2
      exit 1
    fi

    rendered_with "$look" >"$target/rendered-with.txt"
    echo "Recorded every state into $target ($(($(date +%s) - started))s)."
  done
}

[ $# -ge 1 ] || usage

case $1 in
check)
  [ $# -le 2 ] || usage
  check "${2:-}"
  ;;
record)
  [ $# -ge 2 ] && [ $# -le 3 ] || usage
  record "$2" "${3:-}"
  ;;
*)
  usage
  ;;
esac
