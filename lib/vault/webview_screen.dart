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
  );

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
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.cyan),
                  ),
                )
              : null,
        ),
        body: InAppWebView(
          initialUrlRequest:
              URLRequest(url: WebUri(widget.site.url)),
          initialSettings: _settings,
          onWebViewCreated: (c) => _controller = c,
          onProgressChanged: (c, p) =>
              setState(() => _progress = p / 100),
        ),
      ),
    );
  }
}
