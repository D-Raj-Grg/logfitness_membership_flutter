import 'package:flutter/material.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/domain/format/money.dart';
import 'package:logfitness_membership_flutter/features/common/log_card.dart';
import 'package:logfitness_membership_flutter/features/common/section_header.dart';
import 'package:logfitness_membership_flutter/features/common/status_pill.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// Key of the term segment for [months] on the card of tier [tierId].
Key planSegmentKey(String tierId, int months) =>
    ValueKey<String>('plan-$tierId-$months');

/// Integer paisa as "Rs 7,920" / "रु ७,९२०". The one money formatter does the
/// conversion; only the symbol and the digits are localised here.
String formatPrice(AppLocalizations l10n, String lang, int paisa) =>
    localDigits(formatMoney(paisa, currency: l10n.welcomeCurrency), lang);

/// Plans & prices: one card per membership tier, then personal training,
/// one-time fees and the footnote. Every figure comes from the website feed.
class PlansSection extends StatelessWidget {
  const PlansSection({required this.pricing, this.showFees = true, super.key});

  final MarketingPricing pricing;

  /// False for members: admission and card fees are for people joining.
  final bool showFees;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String lang = Localizations.localeOf(context).languageCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(title: l10n.welcomePlansTitle),
        Text(
          l10n.welcomePlansSubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Brand.spaceMd),
        for (final MarketingTier tier in pricing.tiers) ...<Widget>[
          TierCard(tier: tier),
          const SizedBox(height: Brand.spaceMd - 4),
        ],
        if (pricing.training.isNotEmpty) ...<Widget>[
          SectionHeader(title: l10n.welcomeTrainingTitle),
          for (final MarketingTier tier in pricing.training) ...<Widget>[
            TierCard(tier: tier),
            const SizedBox(height: Brand.spaceMd - 4),
          ],
          _Note(icon: Icons.info_outline, text: pricing.trainingNote.of(lang)),
        ],
        if (showFees && pricing.fees.isNotEmpty) ...<Widget>[
          SectionHeader(title: l10n.welcomeFeesTitle),
          LogCard(
            tone: LogCardTone.tonal,
            padding: const EdgeInsets.symmetric(
              horizontal: Brand.spaceLg - 4,
              vertical: Brand.spaceSm,
            ),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < pricing.fees.length; i++) ...<Widget>[
                  if (i > 0)
                    Divider(height: 1, color: theme.colorScheme.outlineVariant),
                  _FeeRow(fee: pricing.fees[i]),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: Brand.spaceMd - 4),
        Text(
          pricing.footnote.of(lang),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// One tier with its 1 / 3 / 6 / 12-month selector. Opens on 3 months.
class TierCard extends StatefulWidget {
  const TierCard({required this.tier, super.key});

  final MarketingTier tier;

  @override
  State<TierCard> createState() => _TierCardState();
}

class _TierCardState extends State<TierCard> {
  late MarketingPlan _plan = _defaultPlan(widget.tier);

  /// Cards open on 3 months (owner decision 2026-12-08); a tier without a
  /// 3-month plan falls back to its longest term.
  static MarketingPlan _defaultPlan(MarketingTier tier) =>
      tier.planForMonths(3) ??
      tier.plans.reduce(
        (MarketingPlan a, MarketingPlan b) => b.months > a.months ? b : a,
      );

  @override
  void didUpdateWidget(TierCard old) {
    super.didUpdateWidget(old);
    // A refreshed feed: keep the chosen length if the tier still has it.
    _plan =
        widget.tier.planForMonths(_plan.months) ?? _defaultPlan(widget.tier);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String lang = Localizations.localeOf(context).languageCode;
    final MarketingTier tier = widget.tier;

    return LogCard(
      padding: const EdgeInsets.all(Brand.spaceLg - 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // The pill wraps under the name when both do not fit (long
          // Nepali labels on a narrow phone).
          Wrap(
            spacing: Brand.spaceSm,
            runSpacing: Brand.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                tier.name.of(lang),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_plan.best)
                StatusPill(
                  label: l10n.welcomeBestValue,
                  icon: Icons.workspace_premium_outlined,
                  emphasis: PillEmphasis.strong,
                ),
            ],
          ),
          const SizedBox(height: Brand.spaceXs),
          Text(
            tier.summary.of(lang),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (tier.focus.isNotEmpty) ...<Widget>[
            const SizedBox(height: Brand.spaceSm + 4),
            Wrap(
              spacing: Brand.spaceSm - 2,
              runSpacing: Brand.spaceSm - 2,
              children: <Widget>[
                for (final Bilingual f in tier.focus) _FocusChip(f.of(lang)),
              ],
            ),
          ],
          const SizedBox(height: Brand.spaceMd),
          if (tier.plans.length > 1) ...<Widget>[
            _TermSelector(
              tierId: tier.id,
              plans: tier.plans,
              selected: _plan,
              onSelected: (MarketingPlan p) => setState(() => _plan = p),
            ),
            const SizedBox(height: Brand.spaceMd + 4),
          ],
          AnimatedSwitcher(
            duration: Brand.motionBase,
            switchInCurve: Brand.motionCurve,
            layoutBuilder: (Widget? current, List<Widget> previous) => Stack(
              alignment: Alignment.topLeft,
              children: <Widget>[...previous, ?current],
            ),
            child: _PriceBlock(
              key: ValueKey<int>(_plan.months),
              plan: _plan,
              showTerm: tier.plans.length == 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _TermSelector extends StatelessWidget {
  const _TermSelector({
    required this.tierId,
    required this.plans,
    required this.selected,
    required this.onSelected,
  });

  final String tierId;
  final List<MarketingPlan> plans;
  final MarketingPlan selected;
  final ValueChanged<MarketingPlan> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String lang = Localizations.localeOf(context).languageCode;

    return Container(
      padding: const EdgeInsets.all(Brand.spaceXs),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Brand.radiusLarge),
      ),
      child: Row(
        children: <Widget>[
          for (final MarketingPlan plan in plans)
            Expanded(
              child: Semantics(
                button: true,
                selected: plan.months == selected.months,
                label: plan.term.of(lang),
                excludeSemantics: true,
                child: InkWell(
                  key: planSegmentKey(tierId, plan.months),
                  borderRadius: BorderRadius.circular(Brand.radiusMedium + 4),
                  onTap: () => onSelected(plan),
                  child: AnimatedContainer(
                    duration: Brand.motionFast,
                    curve: Brand.motionCurve,
                    padding: const EdgeInsets.symmetric(
                      vertical: Brand.spaceSm,
                    ),
                    decoration: BoxDecoration(
                      color: plan.months == selected.months
                          ? scheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        Brand.radiusMedium + 4,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Text(
                          localDigits('${plan.months}', lang),
                          style: theme.textTheme.titleLarge?.copyWith(
                            height: 1.1,
                            fontWeight: FontWeight.w900,
                            color: plan.months == selected.months
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
                        ),
                        Text(
                          l10n.welcomeMonthsShort(plan.months),
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: plan.months == selected.months
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.plan, required this.showTerm, super.key});

  final MarketingPlan plan;
  final bool showTerm;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String lang = Localizations.localeOf(context).languageCode;
    final int? original = plan.originalPaisa;
    final int? perMonth = plan.perMonthPaisa;
    final Bilingual? save = plan.save;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showTerm)
          Text(
            plan.term.of(lang),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        Wrap(
          spacing: Brand.spaceSm + 2,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: <Widget>[
            Text(
              formatPrice(l10n, lang, plan.totalPaisa),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
                height: 1.1,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            if (original != null && original > plan.totalPaisa)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Semantics(
                  label: l10n.welcomeWasPrice(
                    formatPrice(l10n, lang, original),
                  ),
                  excludeSemantics: true,
                  child: Text(
                    formatPrice(l10n, lang, original),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (perMonth != null || save != null) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          Wrap(
            spacing: Brand.spaceSm + 2,
            runSpacing: Brand.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (perMonth != null)
                Text(
                  l10n.welcomePerMonth(formatPrice(l10n, lang, perMonth)),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              if (save != null)
                StatusPill(
                  label: save.of(lang),
                  icon: Icons.local_offer_outlined,
                  emphasis: PillEmphasis.standard,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FocusChip extends StatelessWidget {
  const _FocusChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: StadiumBorder(
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Brand.spaceSm + 4,
          vertical: Brand.spaceXs + 1,
        ),
        child: Text(label, style: theme.textTheme.labelMedium),
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({required this.fee});

  final MarketingFee fee;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String lang = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Brand.spaceSm + 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(fee.label.of(lang), style: theme.textTheme.titleSmall),
                Text(
                  fee.note.of(lang),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Brand.spaceMd),
          Text(
            formatPrice(l10n, lang, fee.amountPaisa),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color ink = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: Brand.spaceXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: ink),
          const SizedBox(width: Brand.spaceSm),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}
