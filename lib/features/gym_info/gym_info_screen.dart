import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/features/common/log_card.dart';
import 'package:logfitness_membership_flutter/features/common/section_header.dart';
import 'package:logfitness_membership_flutter/features/common/skeleton_box.dart';
import 'package:logfitness_membership_flutter/features/common/status_pill.dart';
import 'package:logfitness_membership_flutter/features/gym_info/gym_holidays.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/hero_section.dart'
    show openStateDetail;
import 'package:logfitness_membership_flutter/features/welcome/sections/plans_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/programs_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/shop_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/visit_us_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key gymInfoCallKey = Key('gym-info-call');
const Key gymInfoWhatsAppKey = Key('gym-info-whatsapp');
const Key gymInfoDirectionsKey = Key('gym-info-directions');

/// Gym info (`/gym-info`), for signed-in members, pushed over the tabs: open
/// or closed now and hours, Call / WhatsApp / Directions, plan and
/// personal-training prices, programs, the supplement bar, address and social
/// links. The same website feed and
/// sections as the guest home, without anything meant for a visitor (sign in,
/// book a visit, tagline, reviews, joining fees, language switch).
class GymInfoScreen extends ConsumerWidget {
  const GymInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<MarketingContent> feed = ref.watch(
      marketingContentProvider,
    );
    // The cached or bundled copy when offline; null only while that is being
    // read, or if neither is usable.
    final MarketingContent? content = feed.value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gymInfoTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Brand.gutter,
            Brand.spaceSm,
            Brand.gutter,
            Brand.spaceXl,
          ),
          child: content == null
              ? feed.hasError
                    ? Text(l10n.gymInfoUnavailable, textAlign: TextAlign.center)
                    : const SkeletonBox(height: 220, radius: Brand.radiusCard)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _Hours(hours: content.gym.hours),
                    const SizedBox(height: Brand.spaceMd),
                    _Actions(gym: content.gym),
                    if (content.pricing.allTiers.isNotEmpty) ...<Widget>[
                      const SizedBox(height: Brand.spaceMd),
                      PlansSection(pricing: content.pricing, showFees: false),
                      const SizedBox(height: Brand.spaceSm),
                      Text(
                        l10n.gymInfoConfirmPrice,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                    if (content.programs.isNotEmpty) ...<Widget>[
                      const SizedBox(height: Brand.spaceMd),
                      ProgramsSection(programs: content.programs),
                    ],
                    if (content.shop.isNotEmpty) ...<Widget>[
                      const SizedBox(height: Brand.spaceMd),
                      ShopSection(items: content.shop),
                    ],
                    const SizedBox(height: Brand.spaceMd),
                    VisitUsSection(
                      gym: content.gym,
                      showHoursAndActions: false,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Hours extends ConsumerStatefulWidget {
  const _Hours({required this.hours});

  final MarketingHours hours;

  @override
  ConsumerState<_Hours> createState() => _HoursState();
}

class _HoursState extends ConsumerState<_Hours> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Re-evaluate open/closed each minute while the screen is up.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String lang = Localizations.localeOf(context).languageCode;
    final DateTime now = ref.watch(welcomeClockProvider)();
    final DateTime wall = kathmanduWallClock(now);
    final DateTime today = DateTime.utc(wall.year, wall.month, wall.day);
    // Null while loading or when it cannot be read.
    final Map<DateTime, String>? holidays = ref
        .watch(gymHolidaysProvider(today))
        .value;
    final String? holiday = holidays?[today];
    final OpenState state = openStateAt(
      now,
      widget.hours,
      holidays: holidays?.keys.toSet() ?? const <DateTime>{},
    );
    final bool open = state is OpenNow;
    final String detail = openStateDetail(l10n, lang, state, now);
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(title: l10n.gymInfoHoursTitle),
        LogCard(
          padding: const EdgeInsets.all(Brand.spaceLg - 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: Brand.spaceSm,
                runSpacing: Brand.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  StatusPill(
                    label: open ? l10n.welcomeOpenNow : l10n.welcomeClosedNow,
                    icon: open
                        ? Icons.circle
                        : Icons.do_not_disturb_on_outlined,
                    emphasis: open ? PillEmphasis.strong : PillEmphasis.subtle,
                  ),
                  if (detail.isNotEmpty) Text(detail, style: muted),
                ],
              ),
              if (holiday != null) ...<Widget>[
                const SizedBox(height: Brand.spaceSm),
                Text(
                  l10n.gymInfoHoliday(holiday),
                  style: theme.textTheme.titleSmall,
                ),
              ],
              if (holidays == null) ...<Widget>[
                const SizedBox(height: Brand.spaceSm),
                Text(l10n.gymInfoRegularHoursNote, style: muted),
              ],
              const SizedBox(height: Brand.spaceMd),
              Text(
                widget.hours.display.of(lang),
                style: theme.textTheme.titleMedium,
              ),
              Text(widget.hours.closedDisplay.of(lang), style: muted),
            ],
          ),
        ),
      ],
    );
  }
}

/// Call, WhatsApp, Directions. Stacked full-width so long Nepali labels and
/// large text never truncate.
class _Actions extends ConsumerWidget {
  const _Actions({required this.gym});

  final MarketingGym gym;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          key: gymInfoCallKey,
          onPressed: () => openExternal(context, ref, 'tel:${gym.phoneE164}'),
          icon: const Icon(Icons.call_outlined),
          label: Text(l10n.welcomeCall),
        ),
        const SizedBox(height: Brand.spaceSm),
        FilledButton.tonalIcon(
          key: gymInfoWhatsAppKey,
          onPressed: () => openExternal(context, ref, gym.whatsappHref),
          icon: const Icon(Icons.chat_outlined),
          label: Text(l10n.welcomeWhatsApp),
        ),
        const SizedBox(height: Brand.spaceSm),
        FilledButton.tonalIcon(
          key: gymInfoDirectionsKey,
          onPressed: () => openExternal(context, ref, gym.mapsHref),
          icon: const Icon(Icons.directions_outlined),
          label: Text(l10n.welcomeDirections),
        ),
      ],
    );
  }
}
