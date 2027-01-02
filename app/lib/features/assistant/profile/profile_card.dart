import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/bolo_widgets.dart';
import '../../../core/widgets/bolo_card.dart';
import '../../../core/widgets/with_text_controllers.dart';
import '../../../l10n/app_localizations.dart';
import '../online/weather.dart';
import 'user_profile.dart';

/// Settings → "You and Bolo": the name Bolo calls the user, the weather
/// city, and the online-answers switch (weather and Wikipedia).
class ProfileCard extends ConsumerWidget {
  const ProfileCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider);
    final store = ref.read(userProfileStoreProvider);
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.face_rounded, l.profileTitle, color: context.palette.sky),
        const SizedBox(height: Space.sm),
        Text(l.profileHint, style: theme.textTheme.bodySmall),
        ListTile(
          key: const ValueKey('profileName'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.badge_rounded),
          title: Text(l.profileName),
          subtitle: Text(profile.name ?? l.profileNameNone),
          onTap: () => _editName(context, store, profile.name),
          trailing: profile.name == null
              ? const Icon(Icons.edit_rounded)
              : IconButton(
                  tooltip: l.memoryForget,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => store.setUserName(null),
                ),
        ),
        Row(children: [
          const Icon(Icons.location_city_rounded),
          const SizedBox(width: 16),
          Expanded(child: Text(l.profileCity)),
          // Shares the row, so a long city name can't push it off the screen.
          Expanded(child: DropdownButton<String>(
            key: const ValueKey('profileCity'),
            isExpanded: true,
            value: cityById(profile.city)?.id ?? UserProfileStore.defaultCity,
            items: [for (final c in cities) DropdownMenuItem(value: c.id, child: Text(c.name(lang)))],
            onChanged: (id) {
              if (id != null) store.setHomeCity(id);
            },
          )),
        ]),
        SwitchListTile(
          key: const ValueKey('onlineAnswers'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.public_rounded),
          title: Text(l.onlineAnswers),
          subtitle: Text(l.onlineAnswersHint),
          value: profile.online,
          onChanged: store.setOnlineAnswers,
        ),
      ]),
    );
  }

  Future<void> _editName(BuildContext context, UserProfileStore store, String? current) async {
    final l = AppLocalizations.of(context);
    String? error;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => WithTextControllers(
        texts: [current ?? ''],
        builder: (ctx, setState, fields) => AlertDialog(
          title: Text(l.profileNameEdit),
          content: TextField(
            controller: fields.single,
            autofocus: true,
            maxLength: 30,
            decoration: InputDecoration(errorText: error),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
            FilledButton(
              onPressed: () {
                final clean = normalizeUserName(fields.single.text);
                if (clean == null) {
                  setState(() => error = l.profileNameInvalid);
                  return;
                }
                Navigator.pop(ctx, clean);
              },
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
    if (name != null) await store.setUserName(name);
  }
}
