import 'package:flutter/material.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/features/common/log_card.dart';
import 'package:logfitness_membership_flutter/features/common/section_header.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

IconData _iconFor(String id) => switch (id) {
  'strength' => Icons.fitness_center,
  'cardio' => Icons.directions_run,
  'zumba' => Icons.music_note_outlined,
  'dance' => Icons.nightlife_outlined,
  _ => Icons.bolt_outlined,
};

/// "What you can train": strength, cardio, Zumba, dance, from the feed.
class ProgramsSection extends StatelessWidget {
  const ProgramsSection({required this.programs, super.key});

  final List<MarketingProgram> programs;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String lang = Localizations.localeOf(context).languageCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(title: l10n.welcomeProgramsTitle),
        LogCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceLg - 4,
            vertical: Brand.spaceSm,
          ),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < programs.length; i++) ...<Widget>[
                if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: Brand.spaceMd - 2,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(
                            Brand.radiusMedium,
                          ),
                        ),
                        child: Icon(
                          _iconFor(programs[i].id),
                          color: scheme.onPrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: Brand.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              programs[i].name.of(lang),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              programs[i].body.of(lang),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
