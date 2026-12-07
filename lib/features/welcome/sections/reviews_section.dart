import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/features/common/section_header.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// Real Google reviews, quoted verbatim, in a sideways carousel that bleeds
/// to the screen edges, plus a link to all of them on Google. No average is
/// shown: these are a selection, and an average of a selection would mislead.
class ReviewsSection extends ConsumerWidget {
  const ReviewsSection({
    required this.reviews,
    required this.reviewsHref,
    super.key,
  });

  final List<MarketingReview> reviews;
  final String reviewsHref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double screen = MediaQuery.sizeOf(context).width;
    final double cardWidth = math.min(300, screen * 0.8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Brand.gutter),
          child: SectionHeader(title: l10n.welcomeReviewsTitle),
        ),
        SizedBox(
          // Grows with the reader's text size so stars, quote and author
          // keep their room.
          height: MediaQuery.textScalerOf(context).scale(210),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Brand.gutter),
            itemCount: reviews.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: Brand.spaceSm + 4),
            itemBuilder: (BuildContext context, int i) =>
                SizedBox(width: cardWidth, child: _ReviewCard(reviews[i])),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Brand.gutter - 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => openExternal(context, ref, reviewsHref),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(l10n.welcomeReviewsReadAll),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.review);

  final MarketingReview review;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String lang = Localizations.localeOf(context).languageCode;

    return Container(
      padding: const EdgeInsets.all(Brand.spaceLg - 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Brand.radiusCard),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            label: l10n.welcomeRatingSemantics(
              localDigits('${review.rating}', lang),
            ),
            excludeSemantics: true,
            child: Row(
              children: <Widget>[
                for (int s = 0; s < 5; s++)
                  Icon(
                    s < review.rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
              ],
            ),
          ),
          const SizedBox(height: Brand.spaceSm + 2),
          Expanded(
            child: Text(
              '“${review.quote}”',
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
          ),
          const SizedBox(height: Brand.spaceSm),
          Text(
            review.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
