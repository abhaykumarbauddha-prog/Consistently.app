import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/auth_models.dart';
import 'auth_providers.dart';

/// Optional **Settings → Account & Sync** section.
///
/// Renders `SizedBox.shrink()` when `ENABLE_CLOUD_SYNC=false`, guaranteeing
/// zero login UI and zero network calls in offline-only v1 builds.
class AccountSyncSection extends ConsumerWidget {
  const AccountSyncSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(cloudSyncEnabledProvider);
    if (!enabled) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authStateProvider);
    final os = ref.watch(authTargetOsProvider);
    final capability = PlatformAuthCapability.forOs(os);
    final controller = ref.read(authStateProvider.notifier);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.authSectionTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            if (!auth.isSignedIn) ...<Widget>[
              Text(
                l10n.authGuestNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.icon(
                    icon: const Icon(Icons.mail_outline_rounded, size: 18),
                    label: Text(l10n.authEmailOtpButton),
                    onPressed: () => _showEmailOtpDialog(context, ref),
                  ),
                  if (capability.offeredProviders.contains(
                    AuthProviderKind.google,
                  ))
                    OutlinedButton.icon(
                      icon: const Icon(Icons.account_circle_outlined, size: 18),
                      label: Text(l10n.authGoogleButton),
                      onPressed: () => controller.signInWithGoogle(),
                    ),
                  if (capability.offeredProviders.contains(
                    AuthProviderKind.apple,
                  ))
                    OutlinedButton.icon(
                      icon: const Icon(Icons.apple, size: 18),
                      label: Text(l10n.authAppleButton),
                      onPressed: () => controller.signInWithApple(),
                    ),
                ],
              ),
            ] else ...<Widget>[
              Text(auth.user!.email),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => controller.signOut(),
                    child: Text(l10n.authSignOutButton),
                  ),
                  TextButton(
                    onPressed: () => _confirmDeleteAccount(context, ref),
                    child: Text(
                      l10n.authDeleteAccountButton,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showEmailOtpDialog(BuildContext context, WidgetRef ref) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _EmailOtpDialog(ref: ref),
    );
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final first = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.authDeleteConfirmTitle),
        content: Text(l10n.authDeleteConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.authDeleteAccountButton),
          ),
        ],
      ),
    );
    if (first == true) {
      await ref.read(authStateProvider.notifier).deleteAccount();
    }
  }
}

class _EmailOtpDialog extends StatefulWidget {
  const _EmailOtpDialog({required this.ref});

  final WidgetRef ref;

  @override
  State<_EmailOtpDialog> createState() => _EmailOtpDialogState();
}

class _EmailOtpDialogState extends State<_EmailOtpDialog> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = widget.ref.read(authStateProvider.notifier);
    return AlertDialog(
      title: Text(l10n.authEmailOtpButton),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: l10n.authEmailLabel),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: InputDecoration(labelText: l10n.authOtpCodeLabel),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => controller.sendEmailOtp(_emailController.text),
          child: Text(l10n.authSendCodeButton),
        ),
        FilledButton(
          onPressed: () async {
            await controller.verifyEmailOtp(
              email: _emailController.text,
              code: _codeController.text,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: Text(l10n.authVerifyButton),
        ),
      ],
    );
  }
}
