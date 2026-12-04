import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../core/models/hidden_site.dart';
import '../core/site_sessions.dart';
import '../core/vault_storage.dart';
import '../theme/app_theme.dart';

/// Visor web de un sitio de la bóveda.
///
/// - Cada sitio tiene su propia sesión: antes de crear el WebView se cargan
///   sus cookies (ver [SiteSessions]).
/// - Imágenes y video se pueden desactivar por sitio desde el menú ⚙.
/// - Todo vive dentro de la app; nada pasa por Safari ni su historial.
class WebViewScreen extends StatefulWidget {
  final HiddenSite site;
  const WebViewScreen({super.key, required this.site});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  InAppWebViewController? _controller;
  late HiddenSite _site = widget.site;
  double _progress = 0;
  bool _ready = false;
  String? _error;
  Timer? _saveTimer;
  late final AppLifecycleListener _life;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    SiteSessions.instance.activate(_site).whenComplete(() {
      if (mounted) setState(() => _ready = true);
    });
    // La copia de la sesión se mantiene al día mientras se navega.
    _saveTimer = Timer.periodic(const Duration(minutes: 1), (_) => _save());
    // Antes de que la app pase a segundo plano o se bloquee el teléfono.
    _life = AppLifecycleListener(onInactive: _save);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _life.dispose();
    // Al salir del sitio (bloquear, atrás o bloqueo automático).
    unawaited(SiteSessions.instance.saveActive(_site.id));
    super.dispose();
  }

  Future<void> _save() async {
    if (!_ready) return;
    _lastSave = DateTime.now();
    await SiteSessions.instance.saveActive(_site.id);
  }

  void _saveThrottled() {
    if (DateTime.now().difference(_lastSave).inSeconds >= 20) _save();
  }

  // ---------- Ajustes del WebView ----------

  static InAppWebViewSettings _settingsFor(HiddenSite s) =>
      InAppWebViewSettings(
        javaScriptEnabled: true,
        cacheEnabled: true,
        clearCache: false,
        incognito: false,
        thirdPartyCookiesEnabled: true,
        domStorageEnabled: true,
        databaseEnabled: true,
        // Las cookies viven en el almacén del WebView, que es el que
        // SiteSessions intercambia. El almacén compartido de la app las
        // mezclaría entre sitios.
        sharedCookiesEnabled: false,
        transparentBackground: true,
        supportZoom: true,
        mediaPlaybackRequiresUserGesture: s.blockMedia,
        allowsInlineMediaPlayback: true,
        // El WebView de iOS se identifica sin el sufijo "Safari", y X (y otros
        // sitios) lo tratan como navegador no compatible. Con esto se
        // presenta como Safari móvil (solo cambia cómo se identifica).
        applicationNameForUserAgent: 'Version/18.0 Mobile/15E148 Safari/604.1',
        // Enlaces con target="_blank" y ventanas abiertas por JavaScript.
        javaScriptCanOpenWindowsAutomatically: true,
        supportMultipleWindows: true,
        // Sin menú de mantener pulsado (Guardar imagen, Compartir, Copiar
        // enlace…) ni vista previa de enlaces.
        disableLongPressContextMenuOnLinks: true,
        allowsLinkPreview: false,
        contentBlockers: _blockersFor(s),
      );

  static ContentBlocker _block(
    String filter, [
    List<ContentBlockerTriggerResourceType> types = const [],
  ]) => ContentBlocker(
    trigger: ContentBlockerTrigger(urlFilter: filter, resourceType: types),
    action: ContentBlockerAction(type: ContentBlockerActionType.BLOCK),
  );

  static ContentBlocker _hide(String selector) => ContentBlocker(
    trigger: ContentBlockerTrigger(urlFilter: '.*'),
    action: ContentBlockerAction(
      type: ContentBlockerActionType.CSS_DISPLAY_NONE,
      selector: selector,
    ),
  );

  static List<ContentBlocker> _blockersFor(HiddenSite s) => [
    if (s.blockImages) ...[
      _block('.*', [ContentBlockerTriggerResourceType.IMAGE]),
      _hide('img, picture'),
    ],
    if (s.blockMedia) ...[
      _block('.*', [ContentBlockerTriggerResourceType.MEDIA]),
      // Muchos sitios bajan el video por trozos (no como "media"), así
      // que también se bloquean los formatos de video más comunes.
      _block(r'.*\.mp4'),
      _block(r'.*\.m3u8'),
      _block(r'.*\.m4s'),
      _block(r'.*\.webm'),
      _block(r'^https?://video\.twimg\.com/'),
      _hide('video, audio'),
    ],
  ];

  /// Si algo de video se cuela, se pausa y silencia en cuanto intenta sonar.
  static const _stopMediaJs = '''
(function () {
  function stop(e) {
    var m = e.target;
    try { m.pause(); m.muted = true; m.autoplay = false; } catch (_) {}
  }
  document.addEventListener('play', stop, true);
  document.addEventListener('playing', stop, true);
})();
''';

  /// Impide sacar imágenes de la página: sin menú de mantener pulsado, sin
  /// arrastrarlas y sin la hoja de Compartir de iOS (que permite "Guardar
  /// imagen" en Fotos o Archivos).
  static const _noSaveJs = '''
(function () {
  var css = '*{-webkit-touch-callout:none!important}' +
            'img,video,picture{-webkit-user-drag:none!important}';
  function addStyle() {
    var s = document.createElement('style');
    s.textContent = css;
    (document.head || document.documentElement).appendChild(s);
  }
  if (document.documentElement) addStyle();
  else document.addEventListener('DOMContentLoaded', addStyle);
  try {
    Object.defineProperty(navigator, 'share', { value: undefined });
    Object.defineProperty(navigator, 'canShare', { value: function () { return false; } });
  } catch (_) {}
  document.addEventListener('contextmenu', function (e) { e.preventDefault(); }, true);
  document.addEventListener('dragstart', function (e) { e.preventDefault(); }, true);
})();
''';

  static List<UserScript> _scriptsFor(HiddenSite s) => [
    UserScript(
      source: _noSaveJs,
      injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
      forMainFrameOnly: false,
    ),
    if (s.blockMedia)
      UserScript(
        source: _stopMediaJs,
        injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        forMainFrameOnly: false,
      ),
  ];

  Future<void> _applyBlocking(HiddenSite updated) async {
    setState(() => _site = updated);
    await VaultStorage.instance.updateSite(updated);
    final c = _controller;
    if (c == null) return;
    await c.setSettings(settings: _settingsFor(updated));
    await c.removeAllUserScripts();
    await c.addUserScripts(userScripts: _scriptsFor(updated));
    // iOS compila las reglas de bloqueo en segundo plano.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await c.reload();
  }

  // ---------- Navegación ----------

  Future<bool> _handleBack() async {
    final c = _controller;
    if (c != null && await c.canGoBack()) {
      await c.goBack();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldExit = await _handleBack();
        if (shouldExit && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          title: Text(_site.name, style: AppTheme.display(size: 15)),
          leading: IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Bloquear',
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _controller?.reload(),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.tune),
              tooltip: 'Contenido',
              color: AppColors.surfaceHi,
              onSelected: (v) {
                if (v == 'img') {
                  _applyBlocking(
                    _site.copyWith(blockImages: !_site.blockImages),
                  );
                } else if (v == 'media') {
                  _applyBlocking(_site.copyWith(blockMedia: !_site.blockMedia));
                }
              },
              itemBuilder: (_) => [
                CheckedPopupMenuItem(
                  value: 'img',
                  checked: !_site.blockImages,
                  child: const Text('Mostrar imágenes'),
                ),
                CheckedPopupMenuItem(
                  value: 'media',
                  checked: !_site.blockMedia,
                  child: const Text('Mostrar video'),
                ),
              ],
            ),
          ],
          bottom: _progress < 1
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(2),
                  child: LinearProgressIndicator(
                    value: _ready ? _progress : null,
                    minHeight: 2,
                    backgroundColor: AppColors.surface,
                    valueColor: const AlwaysStoppedAnimation(AppColors.cyan),
                  ),
                )
              : null,
        ),
        body: !_ready
            ? const SizedBox.expand()
            : Stack(
                children: [
                  InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri(_site.url)),
                    initialSettings: _settingsFor(_site),
                    initialUserScripts: UnmodifiableListView(
                      _scriptsFor(_site),
                    ),
                    onWebViewCreated: (c) => _controller = c,
                    onProgressChanged: (c, p) =>
                        setState(() => _progress = p / 100),
                    onLoadStart: (c, url) => setState(() => _error = null),
                    onLoadStop: (c, url) => _saveThrottled(),
                    // Abre las ventanas nuevas (target="_blank", popups) en
                    // la misma vista en lugar de descartarlas.
                    onCreateWindow: (c, action) async {
                      final url = action.request.url;
                      if (url != null) {
                        await c.loadUrl(urlRequest: URLRequest(url: url));
                      }
                      return false;
                    },
                    onReceivedError: (c, request, error) {
                      if (request.isForMainFrame != true) return;
                      // -999 en iOS = navegación cancelada (no es un fallo).
                      if (error.type == WebResourceErrorType.CANCELLED) return;
                      setState(() => _error = error.description);
                    },
                    onReceivedHttpError: (c, request, response) {
                      if (request.isForMainFrame != true) return;
                      setState(
                        () => _error =
                            'El sitio respondió con error ${response.statusCode}',
                      );
                    },
                  ),
                  if (_error != null)
                    _ErrorPanel(
                      message: _error!,
                      onRetry: () {
                        setState(() => _error = null);
                        _controller?.reload();
                      },
                    ),
                ],
              ),
      ),
    );
  }
}

/// Aviso visible cuando la página principal no carga, para no quedarse en
/// una pantalla en blanco sin saber qué pasó.
class _ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorPanel({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bg,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, color: AppColors.textMuted, size: 40),
          const SizedBox(height: 12),
          const Text(
            'No se pudo cargar la página',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
