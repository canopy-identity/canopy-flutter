import '../direct_api_types.dart';
import 'form_value.dart';
import 'wording_key.dart';
import 'words.dart';

/// One thing in the footer's row, in the order it is drawn: a [FooterLink],
/// or the [FooterAttribution] mark.
sealed class FooterItem extends FormValue {
  const FooterItem();
}

/// A link that opens outside the form, in the system browser.
final class FooterLink extends FooterItem {
  /// A link saying [label] to [url].
  const FooterLink(this.label, this.url);

  /// What it says.
  final String label;

  /// Where it leads.
  final String url;

  @override
  List<Object?> get props => [label, url];
}

/// The attribution mark, with what a screen reader says for it.
final class FooterAttribution extends FooterItem {
  /// The mark, heard as [label].
  const FooterAttribution(this.label);

  /// What a screen reader says for it.
  final String label;

  @override
  List<Object?> get props => [label];
}

/// What the form draws under its card, as the web form's footer links do: the
/// support, terms and privacy links the branding sets, in that order, each
/// only when its address is one the API takes for its field, then the
/// attribution mark while the branding keeps it. The branding's notice and
/// footer HTML are not drawn.
class FormFooter extends FormValue {
  /// A footer of [items].
  const FormFooter(this.items);

  /// The footer, or `null` when there is none of it or no words to draw it
  /// with.
  static FormFooter? of(CanopyDirectAuthBranding? branding, Words? words) {
    if (branding == null || words == null) {
      return null;
    }

    final entries = [
      (branding.supportUrl, WordingKey.shellNeedHelp, FooterAddress.support),
      (branding.termsUrl, WordingKey.shellTerms, FooterAddress.policy),
      (branding.privacyUrl, WordingKey.shellPrivacy, FooterAddress.policy),
    ];
    final items = <FooterItem>[
      for (final (address, key, rule) in entries)
        if (address != null && rule.admits(address))
          FooterLink(words.get(key), address),
      if (branding.attribution)
        FooterAttribution(words.get(WordingKey.shellAttribution)),
    ];

    return items.isEmpty ? null : FormFooter(items);
  }

  /// The footer's row, in order.
  final List<FooterItem> items;

  /// The links, without the mark.
  List<FooterLink> get links => items.whereType<FooterLink>().toList();

  /// What a screen reader says for the attribution mark, when it is drawn.
  String? get attribution =>
      items.whereType<FooterAttribution>().firstOrNull?.label;

  @override
  List<Object?> get props => [items];
}

/// The addresses the API takes for a footer link, as the web form checks them
/// before drawing one.
enum FooterAddress {
  /// `support_url`: an https address or a `mailto:` address.
  support,

  /// `terms_url` and `privacy_url`: an absolute https address, `https` in any
  /// case, with no space, `<` or `>`.
  policy;

  static final RegExp _support = RegExp(
    r'^(https://\S+|mailto:[^\s@]+@[^\s@]+\.[^\s@]+)$',
  );
  static final RegExp _policy = RegExp(
    r'^https://[^\s<>/?#][^\s<>]*$',
    caseSensitive: false,
  );

  /// Whether the API takes [address] for this kind of link: the whole address
  /// matches, as JavaScript's `$` without the multiline flag does.
  bool admits(String address) {
    final rule = this == support ? _support : _policy;
    final match = rule.firstMatch(address);

    return match != null && match.start == 0 && match.end == address.length;
  }
}
