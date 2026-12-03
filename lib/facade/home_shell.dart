import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'widgets/glass_card.dart';
import 'dashboard_screen.dart';
import 'products_screen.dart';
import 'sync_screen.dart';
import 'settings_screen.dart';

/// Contenedor principal de la fachada con barra de navegación inferior.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final _pages = const [
    DashboardScreen(),
    ProductsScreen(),
    SyncScreen(),
    SettingsScreen(),
  ];

  static const _items = [
    (icon: Icons.dashboard_outlined, active: Icons.dashboard, label: 'Panel'),
    (
      icon: Icons.inventory_2_outlined,
      active: Icons.inventory_2,
      label: 'Productos',
    ),
    (icon: Icons.sync_outlined, active: Icons.sync, label: 'Sincronizar'),
    (icon: Icons.settings_outlined, active: Icons.settings, label: 'Ajustes'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: FuturisticBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(index: _index, children: _pages),
        ),
      ),
      bottomNavigationBar: _buildNavBar(),
    );
  }

  Widget _buildNavBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: GlassCard(
        radius: 24,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < _items.length; i++)
              _NavButton(
                item: _items[i],
                selected: _index == i,
                onTap: () => setState(() => _index = i),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final ({IconData icon, IconData active, String label}) item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: const EdgeInsets.symmetric(vertical: 8),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: selected
                ? LinearGradient(
                    colors: [
                      AppColors.cyan.withValues(alpha: 0.22),
                      AppColors.purple.withValues(alpha: 0.22),
                    ],
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? item.active : item.icon,
                color: selected ? AppColors.cyan : AppColors.textMuted,
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 10,
                  color: selected ? AppColors.text : AppColors.textFaint,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
