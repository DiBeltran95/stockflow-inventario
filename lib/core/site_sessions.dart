import 'dart:convert';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'models/hidden_site.dart';
import 'vault_storage.dart';

/// Sesiones separadas por sitio de la bóveda.
///
/// El WebView de iOS comparte un único almacén de cookies para toda la app y
/// el paquete no permite crear almacenes independientes. Para que cada sitio
/// guardado (p. ej. dos cuentas de X) tenga su propia sesión, se guarda una
/// copia de las cookies de cada sitio en el Keychain y se intercambian al
/// abrirlo.
///
/// La copia se actualiza mientras se navega ([saveActive]: al cargar páginas,
/// cada minuto, al salir del sitio y al pasar la app a segundo plano). Así no
/// depende de que iOS haya grabado las cookies del WebView en disco antes de
/// cerrar la app, que era lo que hacía perder la sesión.
class SiteSessions {
  SiteSessions._();
  static final SiteSessions instance = SiteSessions._();

  final _cookies = CookieManager.instance();

  /// Prepara el almacén web para [site]. Llamar antes de crear el WebView.
  Future<void> activate(HiddenSite site) async {
    final storage = VaultStorage.instance;
    final active = await storage.getActiveSessionId();
    final saved = await storage.getSessionSnapshot(site.id);

    if (active == null) {
      // Primera vez con sesiones separadas: lo que ya hay en el almacén se
      // queda con el sitio que se abre, en vez de perderse.
      await storage.setActiveSessionId(site.id);
      await saveActive(site.id);
      return;
    }

    if (active == site.id) {
      // El almacén ya es de este sitio. Si iOS perdió sus cookies (app
      // cerrada antes de grabarlas), se recuperan de la copia.
      if (saved != null && !await _hasCookiesFor(site.url)) {
        await clearLiveData();
        await _restore(saved);
      }
      return;
    }

    // Cambio de sitio: guardar el que estaba activo (si el almacén tiene
    // algo; si está vacío se conserva su última copia buena).
    await saveActive(active);
    await clearLiveData();
    if (saved != null) await _restore(saved);
    await storage.setActiveSessionId(site.id);
  }

  /// Guarda las cookies vivas como copia de [siteId], solo si es el sitio
  /// activo y el almacén no está vacío (para no pisar una copia buena).
  Future<void> saveActive(String siteId) async {
    final storage = VaultStorage.instance;
    if (await storage.getActiveSessionId() != siteId) return;
    final list = await _cookies.getAllCookies();
    if (list.isEmpty) return;
    await storage.saveSessionSnapshot(siteId, _encode(list));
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

  Future<bool> _hasCookiesFor(String url) async {
    final host = Uri.tryParse(url)?.host ?? '';
    if (host.isEmpty) return false;
    final list = await _cookies.getAllCookies();
    return list.any((c) {
      final d = (c.domain ?? '').replaceFirst(RegExp(r'^\.'), '');
      return d.isNotEmpty && (host == d || host.endsWith('.$d'));
    });
  }

  String _encode(List<Cookie> list) => jsonEncode([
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
