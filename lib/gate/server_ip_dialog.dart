import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';

/// Segundo diálogo: pide la "IP del servidor". El texto introducido es, en
/// realidad, la contraseña de la bóveda. [error] muestra un mensaje de fallo
/// (p. ej. tras un intento incorrecto), manteniendo la apariencia de un error
/// real de red.
Future<String?> showServerIpDialog(
  BuildContext context, {
  String? error,
}) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: AppColors.cyan.withValues(alpha: 0.12),
              blurRadius: 30,
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.dns_outlined, color: AppColors.cyan, size: 22),
                const SizedBox(width: 10),
                Text('Configuración de red', style: AppTheme.display(size: 15)),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Introduce la IP del servidor de inventario para reintentar la conexión.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              obscureText: true,
              // Se oculta como si fuera una IP; el teclado de texto permite la
              // contraseña real sin levantar sospechas.
              keyboardType: TextInputType.visiblePassword,
              style: AppTheme.mono(size: 15, color: AppColors.text),
              decoration: InputDecoration(
                hintText: '192.168.0.___',
                prefixIcon: const Icon(
                  Icons.lan_outlined,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                errorText: error,
              ),
              onSubmitted: (v) => Navigator.of(ctx).pop(v),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(null),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
                      HapticFeedback.selectionClick();
                      Navigator.of(ctx).pop(controller.text);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.cyan,
                      foregroundColor: AppColors.bg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Conectar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().scale(begin: const Offset(0.9, 0.9), duration: 200.ms),
  );
}
