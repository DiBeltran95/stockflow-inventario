import 'package:flutter/material.dart';

import '../core/vault_storage.dart';
import '../theme/app_theme.dart';

/// Configuración inicial (solo primer uso, tras el gesto secreto).
/// Disfrazado como "registrar un nuevo servidor". Define la contraseña real
/// y, opcionalmente, una clave de pánico que borra la bóveda.
/// Devuelve `true` si se creó correctamente.
Future<bool?> showPasswordSetupDialog(BuildContext context) {
  final passCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  final duressCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.purple.withValues(alpha: 0.35)),
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.vpn_key_outlined,
                    color: AppColors.purple,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text('Registrar servidor', style: AppTheme.display(size: 15)),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Primer acceso: define una clave de acceso. No podrá recuperarse si la olvidas.',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              _field(
                passCtrl,
                'Clave de acceso',
                validator: (v) {
                  if (v == null || v.length < 4) return 'Mínimo 4 caracteres';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              _field(
                confirmCtrl,
                'Confirmar clave',
                validator: (v) {
                  if (v != passCtrl.text) return 'No coincide';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              _field(
                duressCtrl,
                'Clave de pánico (opcional)',
                validator: (v) {
                  if (v != null && v.isNotEmpty && v == passCtrl.text) {
                    return 'Debe ser distinta a la clave de acceso';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 4),
              const Text(
                'La clave de pánico borra todo en lugar de abrir la bóveda.',
                style: TextStyle(color: AppColors.textFaint, fontSize: 11),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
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
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        await VaultStorage.instance.setPassword(passCtrl.text);
                        if (duressCtrl.text.isNotEmpty) {
                          await VaultStorage.instance.setDuressPassword(
                            duressCtrl.text,
                          );
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop(true);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.purple,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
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
      ),
    ),
  );
}

Widget _field(
  TextEditingController ctrl,
  String hint, {
  String? Function(String?)? validator,
}) {
  return TextFormField(
    controller: ctrl,
    obscureText: true,
    validator: validator,
    style: const TextStyle(color: AppColors.text),
    decoration: InputDecoration(hintText: hint),
  );
}
