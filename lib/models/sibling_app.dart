/// A sibling app eligible for cross-promotion.
///
/// Loaded from `assets/cross_promo/cross_promo.json`. Fields mirror the
/// schema used by the sibling Emoji Guess app so the model is shared across
/// the studio's app family — only the values differ.
class SiblingApp {
  final String id;
  final String title;
  final String tagline;

  /// Flutter asset path to the app's icon image, e.g.
  /// `"assets/cross_promo/icons/emoji_guess.png"`.
  /// The widget falls back to a letter avatar if the asset is missing.
  final String iconAsset;

  /// Android package name, e.g. `"com.yourstudio.emojiguess"`.
  /// Used for install-detection; must match the `<queries>` entry in
  /// AndroidManifest.xml.
  final String androidPackage;

  /// Full Play Store URL with UTM referrer already encoded.
  final String storeUrl;

  const SiblingApp({
    required this.id,
    required this.title,
    required this.tagline,
    required this.iconAsset,
    required this.androidPackage,
    required this.storeUrl,
  });

  factory SiblingApp.fromJson(Map<String, dynamic> json) {
    return SiblingApp(
      id: json['id'] as String,
      title: json['title'] as String,
      tagline: json['tagline'] as String,
      iconAsset: json['iconAsset'] as String,
      androidPackage: json['androidPackage'] as String,
      storeUrl: json['storeUrl'] as String,
    );
  }

  @override
  String toString() => 'SiblingApp($id, package: $androidPackage)';
}
