import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:screen_protector/screen_protector.dart';

import '../core/models/hidden_site.dart';
import '../core/site_sessions.dart';
import '../core/vault_storage.dart';
import '../facade/widgets/glass_card.dart';
import '../theme/app_theme.dart';
import 'webview_screen.dart';

/// Pantalla de la bóveda: lista de sitios ocultos con sus sesiones
/// persistentes. Permite abrir, añadir, editar y borrar sitios.
class SiteSelectorScreen extends StatefulWidget {
  const SiteSelectorScreen({super.key});

  @override
  State<SiteSelectorScreen> createState() => _SiteSelectorScreenState();
}

class _SiteSelectorScreenState extends State<SiteSelectorScreen> {
  List<HiddenSite> _sites = [];
  bool _loading = true;
  late final AppLifecycleListener _life;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _load();
    _protect(true);
    // Salir de la app (inicio, otra app) o bloquear el teléfono cierra la
    // bóveda: al volver se ve la app de inventario, no el navegador.
    _life = AppLifecycleListener(onHide: _lockVault, onPause: _lockVault);
  }

  @override
  void dispose() {
    _life.dispose();
    _protect(false);
    super.dispose();
  }

  /// Mientras la bóveda está abierta:
  /// - las capturas y grabaciones de pantalla salen en negro;
  /// - en el selector de apps se ve una pantalla lisa en vez del contenido.
  Future<void> _protect(bool on) async {
    try {
      if (on) {
        await ScreenProtector.preventScreenshotOn();
        await ScreenProtector.protectDataLeakageWithColor(AppColors.bg);
      } else {
        await ScreenProtector.preventScreenshotOff();
        await ScreenProtector.protectDataLeakageWithColorOff();
      }
    } catch (_) {
      // Plataforma sin soporte: la bóveda funciona igual.
    }
  }

  void _lockVault() {
    if (_locked || !mounted) return;
    _locked = true;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _load() async {
    var sites = await VaultStorage.instance.getSites();
    // Semilla inicial: X.
    if (sites.isEmpty) {
      sites = [
        HiddenSite(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: 'X',
          url: 'https://x.com',
        ),
      ];
      await VaultStorage.instance.saveSites(sites);
    }
    if (mounted) {
      setState(() {
        _sites = sites;
        _loading = false;
      });
    }
  }

  Future<void> _persist() => VaultStorage.instance.saveSites(_sites);

  Future<void> _open(HiddenSite site) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => WebViewScreen(site: site)));
    // El visor puede haber cambiado sus opciones de imágenes/video.
    final sites = await VaultStorage.instance.getSites();
    if (mounted) setState(() => _sites = sites);
  }

  /// Copia del sitio con sesión vacía, para entrar con otra cuenta.
  Future<void> _duplicate(HiddenSite site) async {
    final copy = site.copyWith(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nextName(site.name),
    );
    final i = _sites.indexWhere((s) => s.id == site.id);
    setState(() => _sites = [..._sites]..insert(i + 1, copy));
    await _persist();
  }

  String _nextName(String base) {
    final root = base.replaceFirst(RegExp(r'\s+\d+$'), '');
    var n = 2;
    while (_sites.any((s) => s.name == '$root $n')) {
      n++;
    }
    return '$root $n';
  }

  Future<void> _logout(HiddenSite site) async {
    await SiteSessions.instance.forget(site.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.surfaceHi,
        content: Text(
          'Sesión de ${site.name} cerrada',
          style: const TextStyle(color: AppColors.text),
        ),
      ),
    );
  }

  Future<void> _addOrEdit([HiddenSite? existing]) async {
    final result = await showDialog<HiddenSite>(
      context: context,
      builder: (_) => _SiteDialog(existing: existing),
    );
    if (result == null) return;
    setState(() {
      if (existing == null) {
        _sites = [..._sites, result];
      } else {
        _sites = _sites.map((s) => s.id == result.id ? result : s).toList();
      }
    });
    await _persist();
  }

  Future<void> _delete(HiddenSite site) async {
    setState(() => _sites = _sites.where((s) => s.id != site.id).toList());
    await _persist();
    await SiteSessions.instance.forget(site.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FuturisticBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.lock_outline,
                        color: AppColors.text,
                      ),
                      tooltip: 'Bloquear',
                    ),
                    Text(
                      'Bóveda',
                      style: AppTheme.display(size: 18, spacing: 1),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => _addOrEdit(),
                      icon: const Icon(Icons.add, color: AppColors.cyan),
                      tooltip: 'Añadir sitio',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppColors.cyan),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _sites.length,
                        itemBuilder: (context, i) {
                          final s = _sites[i];
                          return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: GlassCard(
                                  glow: AppColors.cyan,
                                  onTap: () => _open(s),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          gradient: AppColors.neonGradient,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            s.name.isNotEmpty
                                                ? s.name[0].toUpperCase()
                                                : '?',
                                            style: AppTheme.display(
                                              size: 20,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s.name,
                                              style: const TextStyle(
                                                color: AppColors.text,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              [
                                                s.url,
                                                if (s.blockImages)
                                                  'sin imágenes',
                                                if (s.blockMedia) 'sin video',
                                              ].join(' · '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTheme.mono(
                                                size: 11,
                                                color: AppColors.textFaint,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        color: AppColors.surfaceHi,
                                        icon: const Icon(
                                          Icons.more_vert,
                                          color: AppColors.textMuted,
                                        ),
                                        onSelected: (v) {
                                          if (v == 'edit') _addOrEdit(s);
                                          if (v == 'dup') _duplicate(s);
                                          if (v == 'logout') _logout(s);
                                          if (v == 'delete') _delete(s);
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text(
                                              'Editar',
                                              style: TextStyle(
                                                color: AppColors.text,
                                              ),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'dup',
                                            child: Text(
                                              'Duplicar (otra cuenta)',
                                              style: TextStyle(
                                                color: AppColors.text,
                                              ),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'logout',
                                            child: Text(
                                              'Cerrar sesión',
                                              style: TextStyle(
                                                color: AppColors.text,
                                              ),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              'Eliminar',
                                              style: TextStyle(
                                                color: AppColors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .animate()
                              .fadeIn(duration: 300.ms, delay: (i * 50).ms)
                              .slideY(begin: 0.1, end: 0);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SiteDialog extends StatefulWidget {
  final HiddenSite? existing;
  const _SiteDialog({this.existing});

  @override
  State<_SiteDialog> createState() => _SiteDialogState();
}

class _SiteDialogState extends State<_SiteDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final TextEditingController _url = TextEditingController(
    text: widget.existing?.url ?? 'https://',
  );
  late bool _images = !(widget.existing?.blockImages ?? false);
  late bool _media = !(widget.existing?.blockMedia ?? false);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? 'Nuevo sitio' : 'Editar sitio',
              style: AppTheme.display(size: 15),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              style: const TextStyle(color: AppColors.text),
              decoration: const InputDecoration(hintText: 'Nombre'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              style: AppTheme.mono(size: 13, color: AppColors.text),
              decoration: const InputDecoration(hintText: 'https://…'),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeThumbColor: AppColors.cyan,
              title: const Text(
                'Mostrar imágenes',
                style: TextStyle(color: AppColors.text),
              ),
              value: _images,
              onChanged: (v) => setState(() => _images = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeThumbColor: AppColors.cyan,
              title: const Text(
                'Mostrar video',
                style: TextStyle(color: AppColors.text),
              ),
              value: _media,
              onChanged: (v) => setState(() => _media = v),
            ),
            const Text(
              'Cada sitio guarda su propia sesión. Para otra cuenta de la '
              'misma página, añádela otra vez o usa «Duplicar».',
              style: TextStyle(color: AppColors.textFaint, fontSize: 11),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final name = _name.text.trim();
                      var url = _url.text.trim();
                      if (name.isEmpty || url.isEmpty) return;
                      if (!url.startsWith('http')) url = 'https://$url';
                      Navigator.of(context).pop(
                        HiddenSite(
                          id:
                              widget.existing?.id ??
                              DateTime.now().microsecondsSinceEpoch.toString(),
                          name: name,
                          url: url,
                          blockImages: !_images,
                          blockMedia: !_media,
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.cyan,
                      foregroundColor: AppColors.bg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Guardar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
