import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../auth/account_session.dart';
import '../backup/backup_screen.dart';
import '../security/app_lock.dart';

/// Signing out is built and tested but not offered while there is no way to
/// sign in again (v1.9.6, founder's decision; docs/47 A1).
const signOutOffered = false;

/// You → App and account → Account (v1.9.5, docs/47): who is using Bolo, where
/// their records are, signing out, and the truth about deleting an account.
class AccountCard extends ConsumerStatefulWidget {
  const AccountCard({super.key, this.footer, this.canSignOut = signOutOffered});

  /// Tests switch it on.
  final bool canSignOut;

  /// Shown last (the progress of the move of early guest data).
  final Widget? footer;

  @override
  ConsumerState<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends ConsumerState<AccountCard> {
  bool _busy = false;

  void _openBackup() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BackupScreen()));

  Future<void> _signOut() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await ensureOwner(ref.read) || !mounted) return;
    final choice = await showDialog<_SignOutChoice>(context: context, builder: (_) => const _SignOutDialog());
    if (!mounted || choice == null) return;
    if (choice == _SignOutChoice.backup) return _openBackup();
    setState(() => _busy = true);
    final result = await ref.read(accountSessionProvider).signOut();
    messenger.showSnackBar(SnackBar(
      content: Text(switch (result) {
        SignOutResult.done => l.signOutDone,
        SignOutResult.noAccount => l.signOutNoAccount,
        SignOutResult.locked => l.signOutLocked,
        SignOutResult.unsaved => l.signOutUnsaved,
        SignOutResult.failed => l.signOutFailed,
      }),
      duration: const Duration(seconds: 8),
    ));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _aboutDeleting() => showDialog<void>(
        context: context,
        builder: (context) {
          final l = AppLocalizations.of(context);
          return AlertDialog(
            title: Text(l.accountDeleteTitle),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.accountDeleteNotYet),
                const SizedBox(height: Space.md),
                Text(l.accountDeleteCloud),
                const SizedBox(height: Space.md),
                Text(l.accountDeletePhone),
              ]),
            ),
            actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(l.accountUnderstood))],
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final registered = ref.watch(registeredUidProvider) != null;
    final email = registered ? ref.watch(currentUserProvider)?.email ?? '' : '';
    return BoloCard(
      key: const ValueKey('accountCard'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.account_circle_outlined, l.account),
        const SizedBox(height: Space.sm),
        if (ref.watch(accountLostProvider) && !registered) ...[const AccountLostBanner(), const SizedBox(height: Space.md)],
        _Line(l.accountType, registered ? l.accountTypeEmail : l.accountTypeGuest),
        if (email.isNotEmpty) _Line(l.email, email),
        _Line(l.accountStatus, registered ? l.accountStatusIn : l.accountStatusGuest),
        const SizedBox(height: Space.xs),
        Text(registered ? l.accountWhere : l.guestLocalOnly),
        const SizedBox(height: Space.md),
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          OutlinedButton(key: const ValueKey('accountBackup'), onPressed: _busy ? null : _openBackup, child: Text(l.privBackupOpen)),
          if (registered) ...[
            if (widget.canSignOut)
              OutlinedButton(
                key: const ValueKey('signOut'),
                onPressed: _busy ? null : _signOut,
                child: Text(_busy ? l.signOutBusy : l.signOut),
              ),
            TextButton(key: const ValueKey('aboutDeleting'), onPressed: _busy ? null : _aboutDeleting, child: Text(l.accountDeleteTitle)),
          ],
        ]),
        ?widget.footer,
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: MergeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          Text(value, style: theme.textTheme.titleSmall),
        ]),
      ),
    );
  }
}

enum _SignOutChoice { signOut, backup }

/// What signing out does, before it is done. The button works only after the
/// user has ticked that they can't come back with this version: there is no
/// sign-in screen until registered sync (docs/13, docs/47).
class _SignOutDialog extends StatefulWidget {
  const _SignOutDialog();

  @override
  State<_SignOutDialog> createState() => _SignOutDialogState();
}

class _SignOutDialogState extends State<_SignOutDialog> {
  bool _understood = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.signOutTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          InfoBanner(icon: Icons.warning_amber_rounded, text: l.signOutNoReturn, color: context.palette.warning),
          const SizedBox(height: Space.md),
          Text(l.signOutCloud),
          const SizedBox(height: Space.md),
          Text(l.signOutPhone),
          const SizedBox(height: Space.sm),
          CheckboxListTile(
            key: const ValueKey('signOutUnderstood'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _understood,
            onChanged: (v) => setState(() => _understood = v ?? false),
            title: Text(l.signOutAgree),
          ),
          const SizedBox(height: Space.sm),
          // Inside the scrolling part: with large text on a small phone three
          // buttons below it would leave no room.
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(alignment: WrapAlignment.end, spacing: Space.sm, runSpacing: Space.sm, children: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
              TextButton(onPressed: () => Navigator.pop(context, _SignOutChoice.backup), child: Text(l.signOutBackupFirst)),
              FilledButton(
                key: const ValueKey('signOutConfirm'),
                onPressed: _understood ? () => Navigator.pop(context, _SignOutChoice.signOut) : null,
                child: Text(l.signOut),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The account's records look gone because its session ended: say so.
class AccountLostBanner extends ConsumerWidget {
  const AccountLostBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Column(key: const ValueKey('accountLost'), crossAxisAlignment: CrossAxisAlignment.end, children: [
      InfoBanner(icon: Icons.no_accounts_outlined, text: l.accountLost, color: context.palette.warning),
      TextButton(onPressed: () => ref.read(accountLostProvider.notifier).dismiss(), child: Text(l.accountUnderstood)),
    ]);
  }
}
