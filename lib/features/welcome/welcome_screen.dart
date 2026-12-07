import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/app/router.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/data/visit/visit_repository.dart';
import 'package:logfitness_membership_flutter/features/common/log_mark.dart';
import 'package:logfitness_membership_flutter/features/common/skeleton_box.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/language_toggle.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/hero_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/plans_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/programs_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/reviews_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/shop_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/visit_us_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/visit_day_label.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key welcomeLogInKey = Key('welcome-log-in');
const Key welcomeBookVisitKey = Key('welcome-book-visit');
const Key welcomeCallKey = Key('welcome-call');
const Key welcomeWhatsAppKey = Key('welcome-whatsapp');
const Key welcomeBookedBannerKey = Key('welcome-booked-banner');

/// The guest home (`/welcome`): the app's front door while no member is
/// signed in. One scroll -- hero, plans & prices, what you can train, the
/// supplement bar, reviews, visit us -- under an app bar with the LOG mark,
/// the EN | ने switch and **Sign in**, over a sticky bar with **Book a visit**,
/// Call and WhatsApp.
///
/// Content is the website feed ([marketingContentProvider]): the cached or
/// bundled copy arrives after a local read, so the only non-data state is a
/// brief skeleton. There is no error state on purpose -- the bundled
/// snapshot always exists, and a guest must never see a broken front door.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MarketingContent? content = ref.watch(marketingContentProvider).value;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: Brand.gutter,
        title: Semantics(
          label: l10n.appName,
          child: LogMark(size: 64, color: scheme.onSurface),
        ),
        actions: <Widget>[
          // A 56-pt bar cannot grow with the text; like iOS navigation bars,
          // its labels stop scaling at 1.3x so the toggle and Sign in still
          // fit a 320-pt phone. The body scales fully.
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const LanguageToggle(),
                // The toggle's invisible tap area already adds 8 pt; 4 more
                // gives a 12-pt visible gap.
                const SizedBox(width: Brand.spaceXs),
                // A real button, not a text link: same fill and outline as
                // the language pill beside it, a little taller, so members
                // find their way in at a glance in either theme.
                FilledButton.tonalIcon(
                  key: welcomeLogInKey,
                  onPressed: () => context.go(AppRoutes.login),
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: Text(l10n.welcomeLogIn, maxLines: 1),
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.secondaryContainer,
                    foregroundColor: scheme.onSecondaryContainer,
                    side: BorderSide(color: scheme.outline),
                    shape: const StadiumBorder(),
                    minimumSize: const Size(0, kWelcomeBarControlHeight),
                    maximumSize: const Size(
                      double.infinity,
                      kWelcomeBarControlHeight,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: Brand.spaceMd - 2,
                    ),
                    // Drawn 36 tall, hit-tested over 48.
                    tapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.standard,
                    textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: Brand.spaceMd - 4),
              ],
            ),
          ),
        ],
      ),
      body: content == null
          ? const _WelcomeSkeleton()
          : _WelcomeBody(content: content),
      bottomNavigationBar: _BottomBar(gym: content?.gym),
    );
  }
}

class _WelcomeBody extends StatelessWidget {
  const _WelcomeBody({required this.content});

  final MarketingContent content;

  @override
  Widget build(BuildContext context) {
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Brand.gutter),
      child: child,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: Brand.spaceSm, bottom: Brand.spaceXl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _BookedBanner(),
          padded(HeroSection(content: content)),
          const SizedBox(height: Brand.spaceMd),
          padded(PlansSection(pricing: content.pricing)),
          if (content.programs.isNotEmpty) ...<Widget>[
            const SizedBox(height: Brand.spaceMd),
            padded(ProgramsSection(programs: content.programs)),
          ],
          if (content.shop.isNotEmpty) ...<Widget>[
            const SizedBox(height: Brand.spaceMd),
            padded(ShopSection(items: content.shop)),
          ],
          if (content.reviews.isNotEmpty) ...<Widget>[
            const SizedBox(height: Brand.spaceMd),
            ReviewsSection(
              reviews: content.reviews,
              reviewsHref: content.gym.reviewsHref,
            ),
          ],
          const SizedBox(height: Brand.spaceMd),
          padded(VisitUsSection(gym: content.gym)),
        ],
      ),
    );
  }
}

/// "You're booked for {day}" after a visit booking on this phone, until that
/// day has passed in Kathmandu. Nothing when there is no booking.
class _BookedBanner extends ConsumerWidget {
  const _BookedBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime? day = ref.watch(bookedVisitProvider).value;
    final DateTime now = ref.watch(welcomeClockProvider)();
    if (day == null || !isBookedVisitUpcoming(day, now)) {
      return const SizedBox.shrink();
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String lang = Localizations.localeOf(context).languageCode;

    return Padding(
      key: welcomeBookedBannerKey,
      padding: const EdgeInsets.fromLTRB(
        Brand.gutter,
        0,
        Brand.gutter,
        Brand.spaceSm + 4,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline),
          borderRadius: BorderRadius.circular(Brand.radiusMedium),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceMd,
            vertical: Brand.spaceSm + 4,
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.event_available_outlined,
                size: 22,
                color: theme.colorScheme.onSurface,
              ),
              const SizedBox(width: Brand.spaceSm + 4),
              Expanded(
                child: Text(
                  l10n.welcomeBookedBanner(formatVisitDate(l10n, lang, day)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stand-in shapes for the hero and the first plan cards while the local copy
/// is read (a few milliseconds).
class _WelcomeSkeleton extends StatelessWidget {
  const _WelcomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        Brand.gutter,
        Brand.spaceSm,
        Brand.gutter,
        Brand.spaceXl,
      ),
      children: const <Widget>[
        SkeletonBox(height: 340, radius: Brand.radiusCard),
        SizedBox(height: Brand.spaceLg),
        SkeletonBox(width: 140, height: 14),
        SizedBox(height: Brand.spaceMd),
        SkeletonBox(height: 220, radius: Brand.radiusCard),
        SizedBox(height: Brand.spaceMd - 4),
        SkeletonBox(height: 220, radius: Brand.radiusCard),
      ],
    );
  }
}

/// Sticky actions: Book a visit (primary), Call, WhatsApp. Call and WhatsApp
/// wait for the feed's numbers; Book a visit never waits.
class _BottomBar extends ConsumerWidget {
  const _BottomBar({required this.gym});

  final MarketingGym? gym;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MarketingGym? gym = this.gym;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Brand.gutter,
            Brand.spaceSm + 4,
            Brand.gutter,
            Brand.spaceSm + 4,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  key: welcomeBookVisitKey,
                  // Nested under /welcome: `go` builds [welcome, book], so
                  // the booking screen gets a back button.
                  onPressed: () => context.go(AppRoutes.bookVisit),
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(
                    l10n.welcomeBookVisit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: Brand.spaceSm + 2),
              IconButton.outlined(
                key: welcomeCallKey,
                tooltip: l10n.welcomeCall,
                iconSize: 22,
                constraints: const BoxConstraints.tightFor(
                  width: Brand.buttonHeight,
                  height: Brand.buttonHeight,
                ),
                onPressed: gym == null
                    ? null
                    : () => openExternal(context, ref, 'tel:${gym.phoneE164}'),
                icon: const Icon(Icons.call_outlined),
              ),
              const SizedBox(width: Brand.spaceSm),
              IconButton.outlined(
                key: welcomeWhatsAppKey,
                tooltip: l10n.welcomeWhatsApp,
                iconSize: 22,
                constraints: const BoxConstraints.tightFor(
                  width: Brand.buttonHeight,
                  height: Brand.buttonHeight,
                ),
                onPressed: gym == null
                    ? null
                    : () => openExternal(context, ref, gym.whatsappHref),
                icon: const Icon(Icons.chat_outlined),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
