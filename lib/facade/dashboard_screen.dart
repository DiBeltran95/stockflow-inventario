import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/secret_gate.dart';
import '../theme/app_theme.dart';
import 'fake_data.dart';
import 'widgets/dashboard_widgets.dart';
import 'widgets/glass_card.dart';

/// Panel principal de la fachada de inventario.
/// Gesto secreto: mantener pulsado ~1.2s el logo del encabezado arma la puerta.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _armGate(BuildContext context) {
    SecretGate.instance.arm();
    HapticFeedback.mediumImpact();
    // Pista mínima y ambigua, como un simple "refresco". No revela nada.
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          duration: Duration(milliseconds: 900),
          backgroundColor: AppColors.surfaceHi,
          content: Text(
            'Índice local actualizado',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        _header(context),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: KpiTile(
                label: 'Unidades totales',
                value: _fmt(kTotalUnits),
                delta: '4.2%',
                deltaUp: true,
                icon: Icons.inventory_2,
                color: AppColors.cyan,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiTile(
                label: 'Valor inventario',
                value: '\$${_fmt(kTotalValue.round())}',
                delta: '1.8%',
                deltaUp: true,
                icon: Icons.payments,
                color: AppColors.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: KpiTile(
                label: 'SKU activos',
                value: '${kProducts.length}',
                delta: '0.0%',
                deltaUp: true,
                icon: Icons.qr_code_2,
                color: AppColors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiTile(
                label: 'Stock bajo',
                value: '${kLowStock.length}',
                delta: '2 nuevos',
                deltaUp: false,
                icon: Icons.warning_amber,
                color: AppColors.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const InventoryBarChart(),
        const SizedBox(height: 16),
        _lowStockPanel(),
      ],
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        // El logo es el gesto secreto (long-press). A simple vista, decorativo.
        GestureDetector(
          onLongPress: () => _armGate(context),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: AppColors.neonGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.cyan.withValues(alpha: 0.4),
                  blurRadius: 18,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: const Icon(
              Icons.hexagon_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('StockFlow', style: AppTheme.display(size: 18, spacing: 1.5)),
            const Text(
              'Panel de inventario',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
        const Spacer(),
        GlassCard(
          padding: const EdgeInsets.all(10),
          child: const Icon(
            Icons.notifications_none,
            color: AppColors.textMuted,
            size: 20,
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _lowStockPanel() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber, color: AppColors.amber, size: 18),
              const SizedBox(width: 8),
              Text(
                'Reposición sugerida',
                style: AppTheme.display(size: 14, spacing: 0.5),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final p in kLowStock.take(4))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Icon(p.icon, color: p.statusColor, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          p.sku,
                          style: AppTheme.mono(
                            size: 11,
                            color: AppColors.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${p.stock} u',
                      style: AppTheme.mono(size: 11, color: p.statusColor),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms, delay: 250.ms);
  }

  String _fmt(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
