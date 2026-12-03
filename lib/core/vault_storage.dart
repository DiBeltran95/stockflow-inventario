import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'models/hidden_site.dart';

/// Almacenamiento seguro de la bóveda.
/// Guarda SOLO el hash de la contraseña (nunca el texto plano) y la lista
/// de sitios, todo en Keychain (iOS) / Keystore (Android).
class VaultStorage {
  VaultStorage._();
  static final VaultStorage instance = VaultStorage._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // Claves disfrazadas como si fueran config de una app de inventario.
  static const _kHash = 'sync_server_token';
  static const _kSalt = 'sync_server_salt';
  static const _kDuressHash = 'sync_backup_token';
  static const _kSites = 'sync_endpoints';
  static const _kActive = 'sync_active_endpoint';
  static const _kSnapshot = 'sync_cache_';

  // ---- Contraseña principal ----

  Future<bool> hasPassword() async =>
      (await _storage.read(key: _kHash)) != null;

  Future<void> setPassword(String password) async {
    final salt = _newSalt();
    await _storage.write(key: _kSalt, value: salt);
    await _storage.write(key: _kHash, value: _hash(password, salt));
  }

  Future<bool> verifyPassword(String password) async {
    final salt = await _storage.read(key: _kSalt);
    final stored = await _storage.read(key: _kHash);
    if (salt == null || stored == null) return false;
    return _constantTimeEquals(_hash(password, salt), stored);
  }

  // ---- Clave de pánico (duress): borra todo al introducirse ----

  Future<void> setDuressPassword(String password) async {
    final salt = await _storage.read(key: _kSalt) ?? _newSalt();
    await _storage.write(key: _kSalt, value: salt);
    await _storage.write(key: _kDuressHash, value: _hash(password, salt));
  }

  Future<bool> isDuressPassword(String password) async {
    final salt = await _storage.read(key: _kSalt);
    final stored = await _storage.read(key: _kDuressHash);
    if (salt == null || stored == null) return false;
    return _constantTimeEquals(_hash(password, salt), stored);
  }

  Future<void> wipeEverything() async => _storage.deleteAll();

  // ---- Sitios ocultos ----

  Future<List<HiddenSite>> getSites() async {
    final raw = await _storage.read(key: _kSites);
    if (raw == null || raw.isEmpty) return [];
    try {
      return HiddenSite.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSites(List<HiddenSite> sites) async {
    await _storage.write(key: _kSites, value: HiddenSite.encodeList(sites));
  }

  Future<void> updateSite(HiddenSite site) async {
    final sites = await getSites();
    await saveSites([for (final s in sites) s.id == site.id ? site : s]);
  }

  // ---- Sesiones separadas por sitio (ver SiteSessions) ----

  Future<String?> getActiveSessionId() => _storage.read(key: _kActive);

  Future<void> setActiveSessionId(String id) =>
      _storage.write(key: _kActive, value: id);

  Future<void> clearActiveSessionId() => _storage.delete(key: _kActive);

  Future<String?> getSessionSnapshot(String siteId) =>
      _storage.read(key: '$_kSnapshot$siteId');

  Future<void> saveSessionSnapshot(String siteId, String data) =>
      _storage.write(key: '$_kSnapshot$siteId', value: data);

  Future<void> deleteSessionSnapshot(String siteId) =>
      _storage.delete(key: '$_kSnapshot$siteId');

  // ---- Helpers ----

  String _hash(String password, String salt) {
    final bytes = utf8.encode('$salt::$password::stockflow');
    return sha256.convert(bytes).toString();
  }

  String _newSalt() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64Url.encode(bytes);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
