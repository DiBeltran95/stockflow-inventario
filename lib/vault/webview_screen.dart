import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../core/models/hidden_site.dart';
import '../theme/app_theme.dart';

/// Visor web con sesión persistente. Las cookies (p. ej. la sesión de X) se
/// guardan en el almacén por defecto del dispositivo y sobreviven a reinicios:
/// - Android: almacén de cookies persistente del WebView.
/// - iOS: `sharedCookiesEnabled` usa el almacén persistente del sistema.
class WebViewScreen extends StatefulWidget {
  final HiddenSite site;
  const WebViewScreen({super.key, required this.site});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  InAppWebViewController? _controller;
  double _progress = 0;

  static final _settings = InAppWebViewSettings(
    javaScriptEnabled: true,
    cacheEnabled: true,
    clearCache: false,
    incognito: false,
    // Android: persistencia de cookies de terceros y almacenamiento DOM.
    thirdPartyCookiesEnabled: true,
    domStorageEnabled: true,
    databaseEnabled: true,
    // iOS: usar el almacén de cookies compartido (persistente).
    sharedCookiesEnabled: true,
    transparentBackground: true,
    supportZoom: true,
    mediaPlaybackRequiresUserGesture: false,
    allowsInlineMediaPlayback: true,
    // El WebView de iOS se identifica sin el sufijo "Safari", y X (y otros
    // sitios) tratan ese navegador como no compatible y no cargan. Con esto
    // el WebView se presenta como Safari móvil.
    applicationNameForUserAgent: 'Version/18.0 Mobile/15E148 Safari/604.1',
    // Enlaces con target="_blank" y ventanas abiertas por JavaScript: sin
    // esto iOS los ignora y parece que "no pasa nada" al tocarlos.
    javaScriptCanOpenWindowsAutomatically: true,
    supportMultipleWindows: true,
  );

  String? _error;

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
          title: Text(widget.site.name, style: AppTheme.display(size: 15)),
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
          ],
          bottom: _progress < 1
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(2),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 2,
                    backgroundColor: AppColors.surface,
                    valueColor: const AlwaysStoppedAnimation(AppColors.cyan),
                  ),
                )
              : null,
        ),
        body: Stack(
          children: [
            InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(widget.site.url)),
              initialSettings: _settings,
              onWebViewCreated: (c) => _controller = c,
              onProgressChanged: (c, p) => setState(() => _progress = p / 100),
              onLoadStart: (c, url) => setState(() => _error = null),
              // Abre las ventanas nuevas (target="_blank", popups) en la
              // misma vista en lugar de descartarlas.
              onCreateWindow: (c, action) async {
                final url = action.request.url;
                if (url != null) {
                  await c.loadUrl(urlRequest: URLRequest(url: url));
                }
                return false;
              },
              onReceivedError: (c, request, error) {
                if (request.isForMainFrame != true) return;
                // -999 en iOS = navegación cancelada (no es un fallo real).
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
