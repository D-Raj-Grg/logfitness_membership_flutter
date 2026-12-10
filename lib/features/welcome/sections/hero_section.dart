import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/app/theme.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/features/common/log_mark.dart';
import 'package:logfitness_membership_flutter/features/common/status_pill.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// A wall-clock minute of the day as "9:15 PM" / "राति ९:१५".
String formatGymClock(AppLocalizations l10n, String lang, int minuteOfDay) =>
    l10n.welcomeClock(
      clockPeriod(minuteOfDay).name,
      localDigits(twelveHourClock(minuteOfDay), lang),
    );

const List<String> _weekdayKeys = <String>[
  'sun',
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
];

/// "Closes at 9:15 PM", "Opens tomorrow at 5:00 AM", "Opens Sunday at ...".
String openStateDetail(
  AppLocalizations l10n,
  String lang,
  OpenState state,
  DateTime now,
) {
  int minuteOf(DateTime wall) => wall.hour * 60 + wall.minute;
  switch (state) {
    case OpenNow(:final DateTime closesAt):
      return l10n.welcomeClosesAt(
        formatGymClock(l10n, lang, minuteOf(closesAt)),
      );
    case ClosedNow(opensNext: null):
      return '';
    case ClosedNow(:final DateTime opensNext?):
      final String time = formatGymClock(l10n, lang, minuteOf(opensNext));
      final DateTime wall = kathmanduWallClock(now);
      final DateTime today = DateTime.utc(wall.year, wall.month, wall.day);
      final int days = DateTime.utc(
        opensNext.year,
        opensNext.month,
        opensNext.day,
      ).difference(today).inDays;
      return switch (days) {
        0 => l10n.welcomeOpensAt(time),
        1 => l10n.welcomeOpensTomorrowAt(time),
        // Past a week a weekday name would point at the wrong one.
        > 7 => '',
        _ => l10n.welcomeOpensDayAt(
          l10n.welcomeWeekday(_weekdayKeys[feedWeekday(opensNext)]),
          time,
        ),
      };
  }
}

/// The top of the guest home: always the brand's dark master pairing (white
/// on Tar Road, as on lordofgyms.com), whatever the app theme, with the
/// tagline, the training disciplines, and a live open/closed pill.
class HeroSection extends ConsumerStatefulWidget {
  const HeroSection({required this.content, super.key});

  final MarketingContent content;

  @override
  ConsumerState<HeroSection> createState() => _HeroSectionState();
}

class _HeroSectionState extends ConsumerState<HeroSection> {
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
    final String lang = Localizations.localeOf(context).languageCode;
    final bool appIsDark = Theme.of(context).brightness == Brightness.dark;
    final MarketingGym gym = widget.content.gym;

    final DateTime now = ref.watch(welcomeClockProvider)();
    final OpenState state = openStateAt(now, gym.hours);
    final bool open = state is OpenNow;
    final String detail = openStateDetail(l10n, lang, state, now);
    final String disciplines = widget.content.programs
        .map((MarketingProgram p) => p.name.of(lang))
        .join('  ·  ');

    return Theme(
      data: appDarkTheme,
      child: Builder(
        builder: (BuildContext context) {
          final ThemeData theme = Theme.of(context);
          final ColorScheme scheme = theme.colorScheme;
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Brand.radiusCard),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Brand.tarRoadElevated, Brand.tarRoad],
              ),
              // On a dark app the card would melt into the page; a hairline
              // keeps its edge.
              border: appIsDark
                  ? Border.all(color: scheme.outlineVariant)
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Brand.radiusCard),
              child: Stack(
                children: <Widget>[
                  // Oversized, barely-there mark bleeding off the corner.
                  Positioned(
                    right: -60,
                    bottom: -24,
                    child: ExcludeSemantics(
                      child: LogMark(
                        size: 300,
                        color: Brand.white.withValues(alpha: 0.04),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Brand.spaceLg,
                      Brand.spaceLg,
                      Brand.spaceLg,
                      Brand.spaceLg + 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: Brand.spaceSm,
                          runSpacing: Brand.spaceXs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            StatusPill(
                              label: open
                                  ? l10n.welcomeOpenNow
                                  : l10n.welcomeClosedNow,
                              icon: open
                                  ? Icons.circle
                                  : Icons.do_not_disturb_on_outlined,
                              emphasis: open
                                  ? PillEmphasis.strong
                                  : PillEmphasis.subtle,
                            ),
                            if (detail.isNotEmpty)
                              Text(
                                detail,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: Brand.spaceXl),
                        Semantics(
                          label: gym.name.of(lang),
                          child: const LogMark(size: 120, color: Brand.paper),
                        ),
                        const SizedBox(height: Brand.spaceLg),
                        Text(
                          gym.tagline.of(lang),
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            height: 1.08,
                            letterSpacing: -0.8,
                          ),
                        ),
                        if (disciplines.isNotEmpty) ...<Widget>[
                          const SizedBox(height: Brand.spaceMd),
                          Text(
                            disciplines.toUpperCase(),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 1.6,
                            ),
                          ),
                        ],
                        const SizedBox(height: Brand.spaceLg),
                        Container(height: 1, color: scheme.outlineVariant),
                        const SizedBox(height: Brand.spaceMd),
                        _HeroFact(
                          icon: Icons.schedule,
                          text: gym.hours.display.of(lang),
                          sub: gym.hours.closedDisplay.of(lang),
                        ),
                        const SizedBox(height: Brand.spaceSm + 4),
                        _HeroFact(
                          icon: Icons.place_outlined,
                          text: gym.address.of(lang),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeroFact extends StatelessWidget {
  const _HeroFact({required this.icon, required this.text, this.sub});

  final IconData icon;
  final String text;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: Brand.spaceSm + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(text, style: theme.textTheme.titleSmall),
              if (sub != null && sub!.isNotEmpty)
                Text(
                  sub!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
