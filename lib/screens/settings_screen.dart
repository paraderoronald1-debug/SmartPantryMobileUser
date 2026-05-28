import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/analytics_providers.dart';
import '../providers/app_providers.dart';
import '../providers/pantry_providers.dart';
import '../services/error_handler.dart';
import '../widgets/section_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    final household = ref.watch(currentHouseholdProvider).maybeWhen(
          data: (value) => value,
          orElse: () => null,
        );

    final isJoining = ref.watch(joinHouseholdProvider).isLoading;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Settings',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: 'Household Admin Profile',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(user.name),
                  subtitle: Text(user.email),
                ),
                ListTile(
                  leading: const Icon(Icons.home),
                  title: const Text('Household'),
                  subtitle: Text(
                    household?.householdName ?? 'No household joined yet.',
                    softWrap: true,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user),
                  title: const Text('Role'),
                  subtitle: Text(
                    user.role,
                    softWrap: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: 'Preferences',
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
          SectionCard(
            title: 'Account & Reports',
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(pantryItemsProvider);
                    ref.invalidate(householdExpensesProvider);
                    ref.invalidate(monthlyBudgetProvider);

                    _showMessage(
                      context,
                      'Reports refreshed.',
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh Reports'),
                ),
                FilledButton.icon(
                  onPressed: isJoining
                      ? null
                      : () => _showJoinHouseholdDialog(
                            context,
                            ref,
                            user.uid,
                          ),
                  icon: const Icon(Icons.group_add),
                  label: const Text('Join Household'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    if (user.email.isEmpty) {
                      _showMessage(
                        context,
                        'No email address is signed in.',
                      );
                      return;
                    }

                    try {
                      await ref.read(authServiceProvider).resetPassword(
                            user.email,
                          );

                      if (context.mounted) {
                        _showMessage(
                          context,
                          'Password reset request sent.',
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ErrorHandler.showError(context, error);
                      }
                    }
                  },
                  icon: const Icon(Icons.lock_reset),
                  label: const Text('Change Password'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await ref.read(authServiceProvider).signOut();
                    } catch (error) {
                      if (context.mounted) {
                        ErrorHandler.showError(context, error);
                      }
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showMessage(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  Future<void> _showJoinHouseholdDialog(
    BuildContext context,
    WidgetRef ref,
    String userId,
  ) async {
    if (userId.isEmpty) {
      _showMessage(
        context,
        'Sign in before joining a household.',
      );
      return;
    }

    final codeController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Join Household'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: codeController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Invite code',
                hintText: 'Example: 6PDJN5',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Invite code is required.';
                }

                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                try {
                  final supabase = Supabase.instance.client;
                  final code = codeController.text.trim().toUpperCase();

                  final invite = await supabase
                      .from('household_invites')
                      .select('id, household_id, invite_code, is_used')
                      .eq('invite_code', code)
                      .eq('is_used', false)
                      .maybeSingle();

                  if (invite == null) {
                    if (context.mounted) {
                      _showMessage(
                        context,
                        'Invalid invite code.',
                      );
                    }
                    return;
                  }

                  final existingMember = await supabase
                      .from('household_members')
                      .select()
                      .eq('household_id', invite['household_id'])
                      .eq('user_id', userId)
                      .maybeSingle();

                  if (existingMember != null) {
                    if (context.mounted) {
                      _showMessage(
                        context,
                        'You are already a member.',
                      );
                    }
                    return;
                  }

                  await supabase.from('household_members').insert({
                    'household_id': invite['household_id'],
                    'user_id': userId,
                    'role': 'member',
                  });

                  await supabase.from('household_invites').update({
                    'is_used': true,
                    'used_by': userId,
                    'used_at': DateTime.now().toIso8601String(),
                  }).eq('id', invite['id']);

                  ref.invalidate(currentHouseholdProvider);
                  ref.invalidate(pantryItemsProvider);

                  if (!context.mounted) {
                    return;
                  }

                  _showMessage(
                    context,
                    'Joined household successfully.',
                  );

                  Navigator.pop(context);
                } catch (error) {
                  if (context.mounted) {
                    ErrorHandler.showError(context, error);
                  }
                }
              },
              child: const Text('Join'),
            ),
          ],
        );
      },
    );
  }
}
