import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/models/hidden_site.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var sites = await VaultStorage.instance.getSites();
    // Semilla inicial: X.
    if (sites.isEmpty) {
      sites = [
        HiddenSite(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: 'X',
            url: 'https://x.com'),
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

  void _open(HiddenSite site) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WebViewScreen(site: site)),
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
                      icon: const Icon(Icons.lock_outline,
                          color: AppColors.text),
                      tooltip: 'Bloquear',
                    ),
                    Text('Bóveda', style: AppTheme.display(size: 18, spacing: 1)),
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
                        child: CircularProgressIndicator(
                            color: AppColors.cyan))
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
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: Text(
                                        s.name.isNotEmpty
                                            ? s.name[0].toUpperCase()
                                            : '?',
                                        style: AppTheme.display(
                                            size: 20, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(s.name,
                                            style: const TextStyle(
                                                color: AppColors.text,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 2),
                                        Text(s.url,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.mono(
                                                size: 11,
                                                color: AppColors.textFaint)),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    color: AppColors.surfaceHi,
                                    icon: const Icon(Icons.more_vert,
                                        color: AppColors.textMuted),
                                    onSelected: (v) {
                                      if (v == 'edit') _addOrEdit(s);
                                      if (v == 'delete') _delete(s);
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Editar',
                                              style: TextStyle(
                                                  color: AppColors.text))),
                                      PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Eliminar',
                                              style: TextStyle(
                                                  color: AppColors.red))),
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
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _url =
      TextEditingController(text: widget.existing?.url ?? 'https://');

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
            Text(widget.existing == null ? 'Nuevo sitio' : 'Editar sitio',
                style: AppTheme.display(size: 15)),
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
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Cancelar',
                      style: TextStyle(color: AppColors.textMuted)),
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
                    Navigator.of(context).pop(HiddenSite(
                      id: widget.existing?.id ??
                          DateTime.now().microsecondsSinceEpoch.toString(),
                      name: name,
                      url: url,
                    ));
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.cyan,
                    foregroundColor: AppColors.bg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Guardar',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
