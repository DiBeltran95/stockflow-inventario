/// Estado en memoria del "gesto secreto".
///
/// El gesto (mantener pulsado el logo, o 5 toques en la versión) "arma" el
/// botón de sincronizar. Solo si está armado, el botón dispara el flujo real
/// de error → IP → contraseña. Sin el gesto, el botón se comporta de forma
/// inocua. El flag NO se persiste: se arma de nuevo en cada sesión, así nadie
/// tropieza con el acceso por accidente.
class SecretGate {
  SecretGate._();
  static final SecretGate instance = SecretGate._();

  DateTime? _armedAt;

  /// Ventana de validez del gesto (segundos) antes de "desarmarse".
  static const Duration _ttl = Duration(seconds: 45);

  void arm() {
    _armedAt = DateTime.now();
  }

  void disarm() {
    _armedAt = null;
  }

  bool get isArmed {
    final t = _armedAt;
    if (t == null) return false;
    if (DateTime.now().difference(t) > _ttl) {
      _armedAt = null;
      return false;
    }
    return true;
  }
}
