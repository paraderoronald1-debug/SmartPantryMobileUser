import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../widgets/section_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Settings',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 18),

          /// PROFILE
          SectionCard(
            title: 'Household Profile',
            height: 240,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(user.name),
                  subtitle: Text(user.email),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user),
                  title: const Text('Role'),
                  subtitle: Text(user.role),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          /// PREFERENCES
          SectionCard(
            title: 'Preferences',
            height: 360,
            child: ListView(
              children: [
                SwitchListTile(
                  value: ref.watch(darkModeProvider),
                  onChanged: (value) {
                    ref.read(darkModeProvider.notifier).set(value);
                  },
                  title: const Text('Dark mode'),
                  secondary: const Icon(Icons.dark_mode_outlined),
                ),

                SwitchListTile(
                  value: ref.watch(expirationNotificationsProvider),
                  onChanged: (value) {
                    ref
                        .read(expirationNotificationsProvider.notifier)
                        .set(value);
                  },
                  title: const Text('Expiration alerts'),
                  secondary: const Icon(Icons.calendar_month),
                ),

                SwitchListTile(
                  value: ref.watch(stockNotificationsProvider),
                  onChanged: (value) {
                    ref.read(stockNotificationsProvider.notifier).set(value);
                  },
                  title: const Text('Low stock alerts'),
                  secondary: const Icon(Icons.inventory_outlined),
                ),

                SwitchListTile(
                  value: ref.watch(budgetNotificationsProvider),
                  onChanged: (value) {
                    ref.read(budgetNotificationsProvider.notifier).set(value);
                  },
                  title: const Text('Budget and waste warnings'),
                  secondary: const Icon(Icons.savings_outlined),
                ),

                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Currency'),
                  trailing: DropdownButton<String>(
                    value: ref.watch(currencyProvider),
                    items: const ['PHP', 'USD', 'EUR']
                        .map(
                          (currency) => DropdownMenuItem(
                            value: currency,
                            child: Text(currency),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(currencyProvider.notifier).set(value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          /// ACCOUNT
          SectionCard(
            title: 'Account & Reports',
            height: 230,
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    _showMessage(
                      context,
                      'Report export is not configured yet.',
                    );
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Export Reports'),
                ),

                OutlinedButton.icon(
                  onPressed: () async {
                    await ref
                        .read(authServiceProvider)
                        .resetPassword(user.email);

                    if (context.mounted) {
                      _showMessage(context, 'Password reset request sent.');
                    }
                  },
                  icon: const Icon(Icons.lock_reset),
                  label: const Text('Change Password'),
                ),

                OutlinedButton.icon(
                  onPressed: () {
                    _showMessage(
                      context,
                      'Cloud sync will be enabled after backend deployment.',
                    );
                  },
                  icon: const Icon(Icons.cloud_done_outlined),
                  label: const Text('Cloud Sync Status'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
