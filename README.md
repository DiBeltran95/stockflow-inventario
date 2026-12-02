# StockFlow Inventario

Aplicación Flutter de gestión de inventario (Android / iOS) con panel, listado de
productos, sincronización y ajustes. Estética oscura/futurista, animada.

## Compilación automática (GitHub Actions)

En cada `push` a `main` el workflow [`build.yml`](.github/workflows/build.yml)
genera:

- **iOS:** `StockFlow-unsigned.ipa` — artefacto **sin firmar**. Para instalarlo
  en un iPhone necesitas hacer *sideload* con **AltStore**, **SideStore** o
  **Sideloadly** (no se instala desde la App Store ni con doble clic). La firma
  la aplica la herramienta de sideload con tu propia cuenta de Apple.
- **Android:** `app-release.apk` — instalable directamente activando "orígenes
  desconocidos".

Los artefactos se descargan desde la pestaña **Actions → (run) → Artifacts**.

### Ejecutar en local

```bash
flutter pub get
flutter run
```

## Notas

- La clave de acceso se define **en el dispositivo** la primera vez; no viaja en
  el código ni se guarda en el repositorio. Se almacena solo como hash
  (SHA-256 + salt) en el Keychain/Keystore del sistema.
- `flutter build ios --no-codesign` no firma la app; el `.ipa` resultante es
  para sideload personal.
