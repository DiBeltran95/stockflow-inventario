import 'dart:convert';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'vault_storage.dart';

/// Sesiones separadas por sitio de la bóveda.
///
/// El WebView de iOS comparte un único almacén de cookies para toda la app y
/// el paquete no permite crear almacenes independientes. Para que cada sitio
/// guardado (p. ej. dos cuentas de X) tenga su propia sesión, se guarda una
/// copia de las cookies de cada sitio en el Keychain y se intercambian al
/// abrirlo:
///
/// 1. Si el sitio que se abre ya es el activo, no se toca nada.
/// 2. Si no, se guardan las cookies vivas en la copia del sitio activo, se
///    borran todos los datos web (cookies, localStorage, caché…) y se
///    restauran las cookies guardadas del sitio que se abre.
///
/// Solo hay un WebView abierto a la vez, así que el intercambio es seguro.
class SiteSessions {
  SiteSessions._();
  static final SiteSessions instance = SiteSessions._();

  final _cookies = CookieManager.instance();

  /// Prepara el almacén web para [siteId]. Llamar antes de crear el WebView.
  Future<void> activate(String siteId) async {
    final storage = VaultStorage.instance;
    final active = await storage.getActiveSessionId();
    if (active == siteId) return;

    if (active == null) {
      // Primera vez con sesiones separadas: lo que ya hay en el almacén
      // (p. ej. una sesión de X iniciada antes de esta versión) se queda con
      // el sitio que se abre, en vez de perderse.
      await storage.setActiveSessionId(siteId);
      return;
    }

    await storage.saveSessionSnapshot(active, await _snapshot());
    await clearLiveData();
    final saved = await storage.getSessionSnapshot(siteId);
    if (saved != null) await _restore(saved);
    await storage.setActiveSessionId(siteId);
  }

  /// Cierra la sesión de un sitio: borra su copia y, si está activo, los
  /// datos vivos del WebView.
  Future<void> forget(String siteId) async {
    final storage = VaultStorage.instance;
    await storage.deleteSessionSnapshot(siteId);
    if (await storage.getActiveSessionId() == siteId) {
      await clearLiveData();
      await storage.clearActiveSessionId();
    }
  }

  /// Borra todo lo que el WebView tenga guardado ahora mismo.
  Future<void> clearLiveData() async {
    await _cookies.deleteAllCookies();
    try {
      await WebStorageManager.instance().removeDataModifiedSince(
        dataTypes: WebsiteDataType.ALL,
        date: DateTime.fromMillisecondsSinceEpoch(0),
      );
    } catch (_) {
      // Solo existe en iOS/macOS; en Android basta con las cookies.
    }
  }

  Future<String> _snapshot() async {
    final list = await _cookies.getAllCookies();
    return jsonEncode([
      for (final c in list)
        {
          'n': c.name,
          'v': c.value?.toString() ?? '',
          'd': c.domain,
          'p': c.path ?? '/',
          'e': c.expiresDate,
          's': c.isSecure,
          'h': c.isHttpOnly,
        },
    ]);
  }

  Future<void> _restore(String raw) async {
    final List<dynamic> list;
    try {
      list = jsonDecode(raw) as List<dynamic>;
    } catch (_) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final item in list) {
      final m = item as Map<String, dynamic>;
      final domain = m['d'] as String?;
      final expires = m['e'] as int?;
      if (domain == null || domain.isEmpty) continue;
      if (expires != null && expires < now) continue;
      final host = domain.startsWith('.') ? domain.substring(1) : domain;
      await _cookies.setCookie(
        url: WebUri('https://$host'),
        name: m['n'] as String,
        value: m['v'] as String,
        domain: domain,
        path: (m['p'] as String?) ?? '/',
        expiresDate: expires,
        isSecure: m['s'] as bool?,
        isHttpOnly: m['h'] as bool?,
      );
    }
  }
}
