# Changelog

Every change to the `canopy_flutter` package that reaches an app installing it
is recorded here, in the [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
style. Versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html);
while the major version is 0, a minor version may change what callers write.

Each released version's section is the body of its GitHub Release, verbatim.

## [Unreleased]

## [0.1.0] - 2026-12-03

### Added

- The plugin skeleton: the `canopy_flutter` package for iOS 15 and later and
  Android 7.0 (API level 24) and later, with `canopySdkVersion` as its only
  public declaration. Its Android side depends on `canopy-android` 0.2.0, and
  its iOS side, built through Swift Package Manager only, on `canopy-ios`
  0.2.1.
