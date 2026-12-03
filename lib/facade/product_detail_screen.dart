import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';
import 'fake_data.dart';
import 'widgets/glass_card.dart';

/// Detalle de un producto (fachada, solo visual).
class ProductDetailScreen extends StatelessWidget {
  final FakeProduct product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FuturisticBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, color: AppColors.text),
                  ),
                  Text(
                    'Detalle',
                    style: AppTheme.display(size: 16, spacing: 1),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GlassCard(
                    glow: product.statusColor,
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: product.statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            product.icon,
                            color: product.statusColor,
                            size: 40,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          product.name,
                          style: AppTheme.display(size: 18),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${product.sku} · ${product.category}',
                          style: AppTheme.mono(
                            size: 12,
                            color: AppColors.textFaint,
                          ),
                        ),
                      ],
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 350.ms)
                  .scale(begin: const Offset(0.96, 0.96)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _stat(
                      'Stock actual',
                      '${product.stock} u',
                      product.statusColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _stat(
                      'Stock mínimo',
                      '${product.minStock} u',
                      AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _stat(
                      'Precio unit.',
                      '\$${product.price.toStringAsFixed(2)}',
                      AppColors.cyan,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _stat(
                      'Valor total',
                      '\$${(product.stock * product.price).toStringAsFixed(0)}',
                      AppColors.purple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Historial reciente',
                      style: AppTheme.display(size: 14, spacing: 0.5),
                    ),
                    const SizedBox(height: 12),
                    _movement('Entrada', '+40 u', '12 nov', AppColors.green),
                    _movement('Salida', '-18 u', '09 nov', AppColors.red),
                    _movement('Ajuste', '+5 u', '03 nov', AppColors.amber),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(value, style: AppTheme.display(size: 18, color: color)),
        ],
      ),
    );
  }

  Widget _movement(String type, String qty, String date, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Text(
            type,
            style: const TextStyle(color: AppColors.text, fontSize: 13),
          ),
          const Spacer(),
          Text(qty, style: AppTheme.mono(size: 13, color: color)),
          const SizedBox(width: 12),
          Text(
            date,
            style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
