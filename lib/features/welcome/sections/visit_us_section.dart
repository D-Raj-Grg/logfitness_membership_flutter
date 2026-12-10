import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/features/common/log_card.dart';
import 'package:logfitness_membership_flutter/features/common/section_header.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// Visit us (address, hours, directions) and Contact (call, WhatsApp,
/// landline, Instagram, TikTok, website). Every link opens outside the app.
///
/// With [showHoursAndActions] false (Gym info, which shows hours and the Call /
/// WhatsApp / Directions buttons at the top) those are not repeated here.
class VisitUsSection extends ConsumerWidget {
  const VisitUsSection({
    required this.gym,
    this.showHoursAndActions = true,
    super.key,
  });

  final MarketingGym gym;
  final bool showHoursAndActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String lang = Localizations.localeOf(context).languageCode;

    void open(String href) => openExternal(context, ref, href);

    Widget fact(IconData icon, String text, [String? sub]) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 22, color: scheme.onSurfaceVariant),
        const SizedBox(width: Brand.spaceMd - 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(text, style: theme.textTheme.titleMedium),
              if (sub != null && sub.isNotEmpty)
                Text(
                  sub,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    Widget link(IconData icon, String title, String subtitle, String href) =>
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceLg - 4,
          ),
          leading: Icon(icon, color: scheme.onSurface),
          title: Text(title, style: theme.textTheme.titleSmall),
          subtitle: subtitle.isEmpty
              ? null
              : Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
          trailing: Icon(
            Icons.arrow_outward,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          onTap: () => open(href),
        );

    final String websiteHost = Uri.tryParse(gym.websiteHref)?.host ?? '';
    String handle(String href) {
      final List<String> segments =
          Uri.tryParse(href)?.pathSegments ?? const <String>[];
      final String last = segments.isEmpty ? '' : segments.last;
      return last.isEmpty || last.startsWith('@') ? last : '@$last';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(title: l10n.welcomeVisitTitle),
        LogCard(
          padding: const EdgeInsets.all(Brand.spaceLg - 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              fact(Icons.place_outlined, gym.address.of(lang)),
              if (showHoursAndActions) ...<Widget>[
                const SizedBox(height: Brand.spaceMd),
                fact(
                  Icons.schedule,
                  gym.hours.display.of(lang),
                  gym.hours.closedDisplay.of(lang),
                ),
                const SizedBox(height: Brand.spaceLg - 4),
                FilledButton.tonalIcon(
                  onPressed: () => open(gym.mapsHref),
                  icon: const Icon(Icons.directions_outlined),
                  label: Text(l10n.welcomeDirections),
                ),
              ],
            ],
          ),
        ),
        SectionHeader(title: l10n.welcomeContactTitle),
        LogCard(
          padding: const EdgeInsets.symmetric(vertical: Brand.spaceSm),
          child: Column(
            children: <Widget>[
              if (showHoursAndActions) ...<Widget>[
                link(
                  Icons.call_outlined,
                  l10n.welcomeCall,
                  gym.phoneDisplay,
                  'tel:${gym.phoneE164}',
                ),
                link(
                  Icons.chat_outlined,
                  l10n.welcomeWhatsApp,
                  gym.phoneDisplay,
                  gym.whatsappHref,
                ),
              ],
              link(
                Icons.phone_in_talk_outlined,
                l10n.welcomeLandline,
                gym.landlineDisplay,
                'tel:${gym.landlineE164}',
              ),
              link(
                Icons.photo_camera_outlined,
                l10n.welcomeInstagram,
                handle(gym.instagramHref),
                gym.instagramHref,
              ),
              link(
                Icons.music_note_outlined,
                l10n.welcomeTikTok,
                handle(gym.tiktokHref),
                gym.tiktokHref,
              ),
              link(
                Icons.language,
                l10n.welcomeWebsite,
                websiteHost,
                gym.websiteHref,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
