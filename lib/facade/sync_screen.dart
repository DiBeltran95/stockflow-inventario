import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/secret_gate.dart';
import '../core/site_sessions.dart';
import '../core/vault_storage.dart';
import '../gate/fake_error_dialog.dart';
import '../gate/server_ip_dialog.dart';
import '../gate/password_setup_dialog.dart';
import '../theme/app_theme.dart';
import '../vault/site_selector_screen.dart';
import 'widgets/glass_card.dart';

/// Pantalla de "Sincronización". El botón principal se comporta de forma
/// inocua, salvo que el gesto secreto esté armado: entonces dispara el flujo
/// de error → IP → contraseña que abre la bóveda.
class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  bool _busy = false;
  String _lastSync = 'hace 3 min';

  Future<void> _onSync() async {
    if (_busy) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() => _busy = false);

    if (SecretGate.instance.isArmed) {
      await _secretFlow();
    } else {
      // Comportamiento normal e inofensivo.
      setState(() => _lastSync = 'hace un momento');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.surfaceHi,
          content: Text(
            'Inventario sincronizado · 0 conflictos',
            style: TextStyle(color: AppColors.green),
          ),
        ),
      );
    }
  }

  Future<void> _secretFlow() async {
    final storage = VaultStorage.instance;

    // Primer uso: aún no hay contraseña -> configurarla.
    if (!await storage.hasPassword()) {
      if (!mounted) return;
      final created = await showPasswordSetupDialog(context);
      if (created == true && mounted) {
        SecretGate.instance.disarm();
        _openVault();
      }
      return;
    }

    if (!mounted) return;
    final proceed = await showSyncErrorDialog(context);
    if (!proceed || !mounted) return;

    String? err;
    while (mounted) {
      final input = await showServerIpDialog(context, error: err);
      if (input == null || !mounted) return; // cancelado
      if (input.isEmpty) {
        err = 'La dirección no puede estar vacía.';
        continue;
      }
      // Clave de pánico: borra todo y simula un fallo cualquiera.
      if (await storage.isDuressPassword(input)) {
        await storage.wipeEverything();
        await SiteSessions.instance.clearLiveData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceHi,
            content: Text(
              'Host inalcanzable. Revisa tu conexión.',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        );
        SecretGate.instance.disarm();
        return;
      }
      if (await storage.verifyPassword(input)) {
        SecretGate.instance.disarm();
        _openVault();
        return;
      }
      err = 'No se pudo resolver el host. Verifica la IP.';
    }
  }

  void _openVault() {
    if (!mounted) return;
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SiteSelectorScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Text('Sincronización', style: AppTheme.display(size: 20, spacing: 1)),
        const SizedBox(height: 16),
        GlassCard(
          glow: AppColors.cyan,
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              SizedBox(
                height: 120,
                width: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedOpacity(
                      opacity: _busy ? 1 : 0.35,
                      duration: const Duration(milliseconds: 300),
                      child: const CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation(AppColors.cyan),
                      ),
                    ),
                    Icon(
                          _busy ? Icons.sync : Icons.cloud_done_outlined,
                          size: 46,
                          color: _busy ? AppColors.cyan : AppColors.green,
                        )
                        .animate(
                          target: _busy ? 1 : 0,
                          onPlay: (c) => c.repeat(),
                        )
                        .rotate(duration: 1200.ms),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _busy ? 'Conectando…' : 'Todo al día',
                style: AppTheme.display(size: 16),
              ),
              const SizedBox(height: 4),
              Text(
                'Última sincronización: $_lastSync',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _onSync,
                  icon: const Icon(Icons.sync),
                  label: const Text('Sincronizar con el servidor'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.cyan,
                    foregroundColor: AppColors.bg,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estado del servicio',
                style: AppTheme.display(size: 14, spacing: 0.5),
              ),
              const SizedBox(height: 14),
              _statusRow('Base de datos local', 'Conectada', AppColors.green),
              _statusRow('Servidor remoto', 'Pendiente', AppColors.amber),
              _statusRow('Cola de cambios', '0 elementos', AppColors.textMuted),
              _statusRow('Versión de esquema', 'v12.4.1', AppColors.textMuted),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(color: AppColors.text, fontSize: 13),
          ),
          const Spacer(),
          Text(value, style: AppTheme.mono(size: 12, color: color)),
        ],
      ),
    );
  }
}
