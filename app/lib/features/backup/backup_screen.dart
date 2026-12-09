import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/widgets/bolo_widgets.dart';
import '../../core/theme.dart';
import '../../core/bangla_digits.dart';
import '../../core/dhaka_time.dart';
import '../../core/providers.dart';
import '../../core/widgets/bolo_card.dart';
import '../assistant/tools/tool_bridge.dart';
import '../assistant/tools/tool_providers.dart';
import 'backup_service.dart';

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    ref.watch(databaseProvider),
    ownerScope: ref.watch(deviceIdentityProvider).guestScope,
    clock: ref.watch(clockProvider),
  ),
);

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
  Future<String?> _askPassword({required bool confirm}) async {
    final a = TextEditingController(), b = TextEditingController();
    String? problem;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(confirm ? t('পাসওয়ার্ড দিয়ে সুরক্ষা', 'Protect with a password') : t('ব্যাকআপের পাসওয়ার্ড', 'Backup password')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(confirm
                  ? t('পাসওয়ার্ড দিলে ফাইলটা অন্য কেউ খুলতে পারবে না। পাসওয়ার্ড ভুলে গেলে ব্যাকআপও আর খোলা যাবে না; বলো এটা কোথাও রাখে না।',
                      'With a password nobody else can open the file. If you forget it, the backup can’t be opened; Bolo doesn’t keep it anywhere.')
                  : t('এই ব্যাকআপ পাসওয়ার্ড দিয়ে সুরক্ষিত।', 'This backup is password-protected.')),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('backupPassword'),
                controller: a,
                obscureText: true,
                autofocus: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(labelText: t('পাসওয়ার্ড', 'Password')),
              ),
              if (confirm)
                TextField(
                  key: const ValueKey('backupPassword2'),
                  controller: b,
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
                if (a.text.length < 6) return setD(() => problem = t('অন্তত ৬ অক্ষর দিন।', 'Use at least 6 characters.'));
                if (confirm && a.text != b.text) return setD(() => problem = t('দুটো পাসওয়ার্ড মেলেনি।', 'The passwords don’t match.'));
                Navigator.pop(ctx, a.text);
              },
              child: Text(t('ঠিক আছে', 'OK')),
            ),
          ],
        ),
      ),
    );
    a.dispose();
    b.dispose();
    return result;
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
      final counts = BackupService.liveCounts(data);
      final total = counts.values.fold(0, (a, b) => a + b);
      final when = BackupService.exportedAt(data);
      if (!mounted) return;
      final lang = _en ? 'en' : 'bn';
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t('ব্যাকআপ থেকে ফিরিয়ে আনবেন?', 'Restore from this backup?')),
          content: Text(t(
            '${when == null ? '' : '${DhakaTime.formatDate(when, lang)}-এর '}ব্যাকআপে ${n(total)}টি রেকর্ড আছে। ফোনে যা নেই তা যোগ হবে; যা আছে তা নতুনটা রাখা হবে। ফোন থেকে কিছু মুছবে না।',
            'This backup${when == null ? '' : ' from ${DhakaTime.formatDate(when, lang)}'} has $total records. Records missing on this phone are added; for the others the newer copy is kept. Nothing on the phone is deleted.',
          )),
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
        final reminders = await ref.read(remindersProvider.future);
        final tasks = await ref.read(tasksProvider.future);
        await ref.read(reminderSchedulerProvider).resync(reminders: reminders, tasks: tasks);
      } catch (_) {}
      _show(t('ফিরিয়ে আনা হলো: নতুন ${n(r.added)}টি, হালনাগাদ ${n(r.updated)}টি, আগেরটাই রাখা ${n(r.kept)}টি।',
          'Restored: ${r.added} added, ${r.updated} updated, ${r.kept} already up to date.'));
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
            Text(t('রিমাইন্ডার, কাজ, খরচ, আয়, দেনা-পাওনা, নোট, বাজেট আর সঞ্চয় — সব একটা ফাইলে। কোথায় রাখবেন আপনি বেছে নেবেন; বলো কোথাও আপলোড করে না।',
                'Reminders, tasks, expenses, income, debts, notes, budgets and savings in one file. You choose where it goes; Bolo uploads nothing.'),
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
