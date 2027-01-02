import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/widgets/bolo_widgets.dart';
import '../../core/widgets/with_text_controllers.dart';
import '../../core/theme.dart';
import '../../core/bangla_digits.dart';
import '../../core/dhaka_time.dart';
import '../../core/providers.dart';
import '../../data/device_identity.dart';
import '../../core/widgets/bolo_card.dart';
import '../assistant/tools/tool_bridge.dart';
import '../assistant/tools/tool_providers.dart';
import 'backup_service.dart';

/// The records of whoever uses Bolo now: for an account, its notes, income,
/// budgets and savings are kept under the account on this phone. Until v1.9.5
/// only the guest's records were read, so an account's backup missed them.
final backupServiceProvider = Provider<BackupService>((ref) {
  final uid = ref.watch(registeredUidProvider);
  return BackupService(
    ref.watch(databaseProvider),
    ownerScope: uid == null ? ref.watch(deviceIdentityProvider).guestScope : DeviceIdentity.accountScope(uid),
    kinds: uid == null ? BackupService.tables : BackupService.accountTables,
    clock: ref.watch(clockProvider),
  );
});

/// You → Backup (v1.5): save everything on this phone to a file the user
/// picks (optionally password-protected), or bring records back from one.
/// Nothing is uploaded by Bolo; restoring never deletes anything.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key, this.action});

  /// 'backup' or 'restore' when opened by voice: that button is highlighted.
  final String? action;

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  String? _status;
  bool _error = false;

  bool get _en => Localizations.localeOf(context).languageCode == 'en';
  String t(String bn, String e) => _en ? e : bn;
  String n(int v) => _en ? '$v' : toBanglaDigits('$v');
  ToolBridge get _bridge => ref.read(toolBridgeProvider);

  void _show(String text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _status = text;
      _error = error;
    });
  }

  /// Asks for a password (twice when [confirm]). Null = cancelled; '' = no password.
  Future<String?> _askPassword({required bool confirm}) {
    String? problem;
    return showDialog<String>(
      context: context,
      builder: (_) => WithTextControllers(
        texts: const ['', ''],
        builder: (ctx, setD, fields) => AlertDialog(
          title: Text(confirm ? t('পাসওয়ার্ড দিয়ে সুরক্ষা', 'Protect with a password') : t('ব্যাকআপের পাসওয়ার্ড', 'Backup password')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(confirm
                  ? t('পাসওয়ার্ড দিলে ফাইলটা অন্য কেউ খুলতে পারবে না; না দিলে ফাইলটা যার হাতে যাবে সে-ই সব পড়তে পারবে। পাসওয়ার্ড ভুলে গেলে ব্যাকআপও আর খোলা যাবে না; বলো এটা কোথাও রাখে না।',
                      'With a password nobody else can open the file. Without one, anyone who gets the file can read everything in it. If you forget it, the backup can’t be opened; Bolo doesn’t keep it anywhere.')
                  : t('এই ব্যাকআপ পাসওয়ার্ড দিয়ে সুরক্ষিত।', 'This backup is password-protected.')),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('backupPassword'),
                controller: fields[0],
                obscureText: true,
                autofocus: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(labelText: t('পাসওয়ার্ড', 'Password')),
              ),
              if (confirm)
                TextField(
                  key: const ValueKey('backupPassword2'),
                  controller: fields[1],
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: t('আবার লিখুন', 'Type it again')),
                ),
              if (problem != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(problem!, style: TextStyle(color: Theme.of(ctx).colorScheme.error))),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('বাতিল', 'Cancel'))),
            if (confirm) TextButton(key: const ValueKey('backupNoPassword'), onPressed: () => Navigator.pop(ctx, ''), child: Text(t('পাসওয়ার্ড ছাড়া', 'No password'))),
            FilledButton(
              key: const ValueKey('backupPasswordOk'),
              onPressed: () {
                final password = fields[0].text;
                if (password.length < 6) return setD(() => problem = t('অন্তত ৬ অক্ষর দিন।', 'Use at least 6 characters.'));
                if (confirm && password != fields[1].text) return setD(() => problem = t('দুটো পাসওয়ার্ড মেলেনি।', 'The passwords don’t match.'));
                Navigator.pop(ctx, password);
              },
              child: Text(t('ঠিক আছে', 'OK')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _backup() async {
    if (_busy) return;
    final password = await _askPassword(confirm: true);
    if (password == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final info = await PackageInfo.fromPlatform();
      final service = ref.read(backupServiceProvider);
      final data = await service.export(appVersion: info.version);
      final counts = BackupService.liveCounts(data);
      final total = counts.values.fold(0, (a, b) => a + b);
      Uint8List bytes = BackupService.encode(data);
      if (password.isNotEmpty) {
        final enc = await _bridge.invoke('encryptBackup', {'bytes': bytes, 'password': password});
        if (enc is! Uint8List) return _show(t('ফাইল সুরক্ষিত করা গেল না।', 'Couldn’t protect the file.'), error: true);
        bytes = enc;
      }
      final day = DhakaTime.isoDate(ref.read(clockProvider)());
      final saved = await _bridge.invoke('saveBackupFile', {'name': 'bolo-backup-$day.bolo', 'bytes': bytes});
      switch (saved) {
        case 'saved':
          _show(t('ব্যাকআপ সেভ হলো: ${n(total)}টি রেকর্ড${password.isEmpty ? '' : ', পাসওয়ার্ড দিয়ে সুরক্ষিত'}। ফাইলটা নিরাপদ জায়গায় রাখুন (যেমন আপনার ড্রাইভ বা কম্পিউটারে)।',
              'Backup saved: $total records${password.isEmpty ? '' : ', password-protected'}. Keep the file somewhere safe (your Drive or computer).'));
        case 'unverified':
          _show(t('ফাইল লেখা হয়েছে, কিন্তু পড়ে মিলিয়ে দেখা গেল না। ভরসা করার আগে "ফাইল থেকে ফিরিয়ে আনুন" দিয়ে ফাইলটা একবার খুলে দেখুন; নিশ্চিত না করলে কিছু বদলাবে না।',
              'The file was written, but Bolo couldn’t read it back to check it. Before relying on it, open it once with “Restore from a file”; nothing changes unless you confirm.'), error: true);
        case 'cancelled':
          _show(t('ব্যাকআপ বাতিল করা হলো।', 'Backup cancelled.'));
        default:
          _show(t('ফাইল সেভ করা গেল না।', 'Couldn’t save the file.'), error: true);
      }
    } catch (_) {
      _show(t('ব্যাকআপ নেওয়া গেল না।', 'Couldn’t make the backup.'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Records in the backup that were left alone, and why.
  String _leftAlone(RestoreCounts r) => [
        if (r.deletedHere > 0)
          t(' ${n(r.deletedHere)}টি এই ফোনে পরে মোছা হয়েছিল, মোছাই থাকল।', ' ${r.deletedHere} were deleted on this phone later and stay deleted.'),
        if (r.otherOwner > 0)
          t(' ${n(r.otherOwner)}টি এই ফোনের অন্য অ্যাকাউন্টের (বা অতিথির), তাই ছোঁয়া হয়নি।', ' ${r.otherOwner} belong to another account (or the guest) on this phone and were left alone.'),
        if (r.inAccount > 0)
          t(' ${n(r.inAccount)}টি রিমাইন্ডার, কাজ, খরচ বা ধার; অ্যাকাউন্টে এগুলো ফাইল থেকে ফেরানো যায় না।', ' ${r.inAccount} are reminders, tasks, expenses or debts, which can’t be restored into an account from a file.'),
      ].join();

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await _bridge.invoke('openBackupFile');
      if (picked is! Uint8List) return _show(t('কোনো ফাইল বাছাই করা হয়নি।', 'No file was chosen.'));
      var bytes = picked;
      if (await _bridge.invoke('isEncryptedBackup', {'bytes': bytes}) == true) {
        if (!mounted) return;
        final password = await _askPassword(confirm: false);
        if (password == null || password.isEmpty) return _show(t('ফিরিয়ে আনা বাতিল।', 'Restore cancelled.'));
        final plain = await _bridge.invoke('decryptBackup', {'bytes': bytes, 'password': password});
        if (plain is! Uint8List) return _show(t('পাসওয়ার্ড ভুল, অথবা ফাইলটা নষ্ট।', 'Wrong password, or the file is damaged.'), error: true);
        bytes = plain;
      }
      final service = ref.read(backupServiceProvider);
      final data = service.decode(bytes);
      if (data == null) {
        return _show(t('এটা বলোর ব্যাকআপ ফাইল নয়, অথবা বলোর নতুন ভার্সনের ফাইল।', 'This isn’t a Bolo backup, or it is from a newer Bolo.'), error: true);
      }
      final total = BackupService.liveCounts(data).values.fold(0, (a, b) => a + b);
      final when = BackupService.exportedAt(data);
      // What would happen, before asking. Writes nothing.
      final plan = await service.restore(data, dryRun: true);
      if (!mounted) return;
      if (plan.added + plan.updated == 0) {
        return _show('${t('ফেরানোর মতো নতুন কিছু নেই। ফোনের কিছু বদলায়নি।', 'There is nothing new to restore. Nothing on the phone changed.')}${_leftAlone(plan)}');
      }
      final lang = _en ? 'en' : 'bn';
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t('ব্যাকআপ থেকে ফিরিয়ে আনবেন?', 'Restore from this backup?')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t(
                '${when == null ? '' : '${DhakaTime.formatDate(when, lang)}-এর '}ব্যাকআপে ${n(total)}টি রেকর্ড আছে। এই ফোনে ${n(plan.added)}টি যোগ হবে। ফোন থেকে কিছু মুছবে না।',
                'This backup${when == null ? '' : ' from ${DhakaTime.formatDate(when, lang)}'} has $total records. ${plan.added} will be added to this phone. Nothing on the phone is deleted.',
              )),
              if (plan.updated > 0) ...[
                const SizedBox(height: Space.md),
                InfoBanner(
                  key: const ValueKey('restoreOverwrites'),
                  icon: Icons.warning_amber_rounded,
                  text: t(
                    'ফোনের ${n(plan.updated)}টি রেকর্ড ব্যাকআপের নতুন কপি দিয়ে বদলে যাবে। এটা আর ফেরানো যায় না, তাই চাইলে আগে এখনকার একটা ব্যাকআপ নিন।',
                    '${plan.updated} on this phone will be replaced by the backup’s newer copy. That can’t be undone, so you may want to back up what is here first.',
                  ),
                ),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('বাতিল', 'Cancel'))),
            FilledButton(key: const ValueKey('restoreConfirm'), onPressed: () => Navigator.pop(ctx, true), child: Text(t('ফিরিয়ে আনুন', 'Restore'))),
          ],
        ),
      );
      if (ok != true) return _show(t('ফিরিয়ে আনা বাতিল।', 'Restore cancelled.'));
      final r = await service.restore(data);
      // Reminders ring again from the restored list.
      try {
        // Straight from the records: the providers may still hold the list
        // from before, because no page on screen is listening to them.
        final records = ref.read(recordsRepositoryProvider);
        final reminders = await records.watchPendingReminders().first.timeout(const Duration(seconds: 8));
        final tasks = await records.watchOpenTasks().first.timeout(const Duration(seconds: 8));
        await ref.read(reminderSchedulerProvider).resync(reminders: reminders, tasks: tasks);
      } catch (_) {}
      _show('${t('ফিরিয়ে আনা হলো: নতুন ${n(r.added)}টি, হালনাগাদ ${n(r.updated)}টি, আগেরটাই রাখা ${n(r.kept)}টি।',
          'Restored: ${r.added} added, ${r.updated} updated, ${r.kept} already up to date.')}${_leftAlone(r)}');
    } on FormatException {
      _show(t('ফাইলটা নষ্ট বা বদলানো হয়েছে, তাই ফিরিয়ে আনা হয়নি। ফোনের কিছু বদলায়নি।', 'The file is damaged or was changed, so it wasn’t restored. Nothing on the phone changed.'), error: true);
    } catch (_) {
      _show(t('ফিরিয়ে আনা গেল না। ফোনের কিছু বদলায়নি।', 'Couldn’t restore. Nothing on the phone changed.'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final registered = ref.watch(registeredUidProvider) != null;
    final highlightRestore = widget.action == 'restore';
    return Scaffold(
      appBar: AppBar(title: Text(t('ব্যাকআপ ও ফিরিয়ে আনা', 'Backup & restore'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxxl), children: [
        InfoBanner(
          icon: Icons.phone_android_rounded,
          text: t('আপনার হিসাব শুধু এই ফোনে থাকে। ফোন হারালে বা রিসেট হলে সব চলে যায়। মাঝে মাঝে ব্যাকআপ ফাইল বানিয়ে নিরাপদ জায়গায় রাখুন; নতুন ফোনে সেটা থেকে সব ফিরিয়ে আনা যাবে।',
              'Your records live only on this phone. If it is lost or reset, they are gone. Make a backup file now and then and keep it somewhere safe; a new phone can restore everything from it.'),
        ),
        if (registered) ...[
          const SizedBox(height: 8),
          Text(t('সাইন-ইন করা অ্যাকাউন্টের রিমাইন্ডার, কাজ, খরচ আর দেনা-পাওনা আপনার অ্যাকাউন্টে থাকে, এই ফাইলে নয়।', 'For a signed-in account, reminders, tasks, expenses and debts stay in your account, not in this file.'),
              style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 16),
        BoloCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            CardTitle(Icons.save_alt_rounded, t('ব্যাকআপ', 'Backup'), color: context.palette.accent),
            const SizedBox(height: Space.sm),
            Text(t('রিমাইন্ডার, কাজ, খরচ, আয়, দেনা-পাওনা, নোট, বাজেট আর সঞ্চয় — সব একটা ফাইলে। কোথায় রাখবেন আপনি বেছে নেবেন; বলো কোথাও আপলোড করে না। সেটিংস, আপনার নাম, বলো যা মনে রাখে আর অপেক্ষমাণ বাক্য এতে থাকে না।',
                'Reminders, tasks, expenses, income, debts, notes, budgets and savings in one file. You choose where it goes; Bolo uploads nothing. Settings, your name, what Bolo remembers and waiting sentences are not in it.'),
                style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            (highlightRestore ? OutlinedButton.icon : FilledButton.icon)(
              key: const ValueKey('makeBackup'),
              onPressed: _busy ? null : _backup,
              icon: const Icon(Icons.save_alt_rounded),
              label: Text(t('ব্যাকআপ ফাইল বানান', 'Create a backup file')),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        BoloCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            CardTitle(Icons.settings_backup_restore_rounded, t('ফিরিয়ে আনা', 'Restore'), color: context.palette.sky),
            const SizedBox(height: Space.sm),
            Text(t('বলোর ব্যাকআপ ফাইল বেছে নিন। যা নেই তা যোগ হবে, পুরোনোটা নতুন দিয়ে বদলাবে; কিছু মুছবে না।',
                'Pick a Bolo backup file. Missing records are added and older ones updated; nothing is deleted.'),
                style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            (highlightRestore ? FilledButton.icon : OutlinedButton.icon)(
              key: const ValueKey('restoreBackup'),
              onPressed: _busy ? null : _restore,
              icon: const Icon(Icons.settings_backup_restore_rounded),
              label: Text(t('ফাইল থেকে ফিরিয়ে আনুন', 'Restore from a file')),
            ),
          ]),
        ),
        if (_busy) const Padding(padding: EdgeInsets.only(top: Space.lg), child: LoadingState()),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_status!, key: const ValueKey('backupStatus'), style: theme.textTheme.bodyLarge?.copyWith(color: _error ? theme.colorScheme.error : null)),
          ),
      ]),
    );
  }
}
