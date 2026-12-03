import 'dart:convert';

/// Un sitio guardado en la bóveda oculta (nombre visible + URL).
/// Cada sitio tiene su propia sesión (ver SiteSessions), así que puede haber
/// varios con la misma URL para usar cuentas distintas.
class HiddenSite {
  final String id;
  final String name;
  final String url;

  /// No cargar imágenes en este sitio.
  final bool blockImages;

  /// No cargar ni reproducir video/audio en este sitio.
  final bool blockMedia;

  const HiddenSite({
    required this.id,
    required this.name,
    required this.url,
    this.blockImages = false,
    this.blockMedia = false,
  });

  HiddenSite copyWith({
    String? id,
    String? name,
    String? url,
    bool? blockImages,
    bool? blockMedia,
  }) => HiddenSite(
    id: id ?? this.id,
    name: name ?? this.name,
    url: url ?? this.url,
    blockImages: blockImages ?? this.blockImages,
    blockMedia: blockMedia ?? this.blockMedia,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'url': url,
    'blockImages': blockImages,
    'blockMedia': blockMedia,
  };

  factory HiddenSite.fromMap(Map<String, dynamic> m) => HiddenSite(
    id: m['id'] as String,
    name: m['name'] as String,
    url: m['url'] as String,
    blockImages: m['blockImages'] as bool? ?? false,
    blockMedia: m['blockMedia'] as bool? ?? false,
  );

  static String encodeList(List<HiddenSite> list) =>
      jsonEncode(list.map((e) => e.toMap()).toList());

  static List<HiddenSite> decodeList(String raw) {
    final data = jsonDecode(raw) as List<dynamic>;
    return data
        .map((e) => HiddenSite.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
