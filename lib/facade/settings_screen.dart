import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/secret_gate.dart';
import '../theme/app_theme.dart';
import 'widgets/glass_card.dart';

/// Ajustes de la fachada. Gesto secreto alterno: 5 toques rápidos sobre el
/// número de versión arman la puerta (igual que el long-press del logo).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _taps = 0;
  DateTime _lastTap = DateTime.fromMillisecondsSinceEpoch(0);

  void _onVersionTap() {
    final now = DateTime.now();
    if (now.difference(_lastTap) > const Duration(milliseconds: 800)) {
      _taps = 0;
    }
    _lastTap = now;
    _taps++;
    if (_taps >= 5) {
      _taps = 0;
      SecretGate.instance.arm();
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(milliseconds: 900),
          backgroundColor: AppColors.surfaceHi,
          content: Text(
            'Modo desarrollador activado',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Text('Ajustes', style: AppTheme.display(size: 20, spacing: 1)),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            children: [
              _tile(Icons.business, 'Organización', 'Almacén Central'),
              _divider(),
              _tile(Icons.person_outline, 'Usuario', 'operador@stockflow'),
              _divider(),
              _switchTile(
                Icons.notifications_outlined,
                'Alertas de stock',
                true,
              ),
              _divider(),
              _switchTile(Icons.dark_mode_outlined, 'Tema oscuro', true),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            children: [
              _tile(
                Icons.sync_alt,
                'Intervalo de sincronización',
                'Cada 15 min',
              ),
              _divider(),
              _tile(Icons.storage_outlined, 'Almacenamiento usado', '48,2 MB'),
              _divider(),
              _tile(Icons.shield_outlined, 'Copia de seguridad', 'Activada'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Número de versión: gesto secreto alterno (5 toques).
        Center(
          child: GestureDetector(
            onTap: _onVersionTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'StockFlow Inventario · v12.4.1 (build 3480)',
                style: AppTheme.mono(size: 11, color: AppColors.textFaint),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tile(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textMuted, size: 20),
          const SizedBox(width: 14),
          Text(
            title,
            style: const TextStyle(color: AppColors.text, fontSize: 14),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _switchTile(IconData icon, String title, bool value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textMuted, size: 20),
          const SizedBox(width: 14),
          Text(
            title,
            style: const TextStyle(color: AppColors.text, fontSize: 14),
          ),
          const Spacer(),
          Switch(
            value: value,
            onChanged: (_) {},
            activeThumbColor: AppColors.cyan,
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Divider(color: AppColors.border.withValues(alpha: 0.5), height: 1);
}
