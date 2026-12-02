import 'dart:convert';

/// Un sitio guardado en la bóveda oculta (nombre visible + URL).
class HiddenSite {
  final String id;
  final String name;
  final String url;

  const HiddenSite({required this.id, required this.name, required this.url});

  HiddenSite copyWith({String? name, String? url}) => HiddenSite(
        id: id,
        name: name ?? this.name,
        url: url ?? this.url,
      );

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'url': url};

  factory HiddenSite.fromMap(Map<String, dynamic> m) => HiddenSite(
        id: m['id'] as String,
        name: m['name'] as String,
        url: m['url'] as String,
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
