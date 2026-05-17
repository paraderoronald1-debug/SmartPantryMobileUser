import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/responsive.dart';
import '../providers/app_providers.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'pantry_screen.dart';
import 'settings_screen.dart';

class ShellScreen extends ConsumerWidget {
  const ShellScreen({super.key});

  static const screens = [
    DashboardScreen(),
    PantryScreen(),
    AnalyticsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedIndexProvider);
    final mobile = Responsive.mobile(context);
    return Scaffold(
      body: Row(
        children: [
          if (!mobile) const _Sidebar(),
          Expanded(child: screens[index.clamp(0, screens.length - 1)]),
        ],
      ),
      bottomNavigationBar: mobile
          ? NavigationBar(
              selectedIndex: index.clamp(0, 3),
              onDestinationSelected: (value) =>
                  ref.read(selectedIndexProvider.notifier).set(value),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Pantry',
                ),
                NavigationDestination(
                  icon: Icon(Icons.analytics_outlined),
                  selectedIcon: Icon(Icons.analytics),
                  label: 'Reports',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            )
          : null,
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedIndexProvider);
    final items = [
      (Icons.dashboard_outlined, 'Dashboard'),
      (Icons.inventory_2_outlined, 'Pantry Management'),
      (Icons.analytics_outlined, 'Analytics & Reports'),
      (Icons.settings_outlined, 'Settings'),
    ];
    final collapsed = !Responsive.desktop(context);
    return Container(
      width: collapsed ? 88 : 260,
      padding: const EdgeInsets.all(18),
      color: Theme.of(context).cardTheme.color,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: collapsed
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.kitchen, color: Colors.white),
              ),
              if (!collapsed) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Smart Pantry',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 30),
          for (var i = 0; i < items.length; i++)
            _NavButton(
              icon: items[i].$1,
              label: items[i].$2,
              selected: index == i,
              collapsed: collapsed,
              onTap: () => ref.read(selectedIndexProvider.notifier).set(i),
            ),
          const Spacer(),
          _NavButton(
            icon: Icons.logout,
            label: 'Log Out',
            selected: false,
            collapsed: collapsed,
            onTap: () {
              ref.read(sessionProvider.notifier).set(false);
              ref.read(authServiceProvider).signOut();
            },
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tooltip(
        message: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: collapsed ? 12 : 16,
              vertical: 13,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: .10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: collapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.shade600,
                ),
                if (!collapsed) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
