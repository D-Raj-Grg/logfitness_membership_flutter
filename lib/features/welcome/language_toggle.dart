import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/app/locale_controller.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// Key of the toggle's segment for [languageCode] (`'en'` / `'ne'`).
Key languageToggleKey(String languageCode) =>
    ValueKey<String>('language-toggle-$languageCode');

/// Visual height of the guest home's **Sign in** button. Its hit area is
/// padded to 48.
const double kWelcomeBarControlHeight = 36;

/// Visual height of the [LanguageToggle] pill: small and neat, sitting just
/// under [kWelcomeBarControlHeight] so Sign in stays the stronger control.
const double kLanguageToggleHeight = 30;

/// The guest home's **EN | ने** switch: a small segmented pill, two
/// equal-width segments, the current language filled. Writes the same
/// [localeProvider] the profile screen uses, so the choice persists and
/// carries into the member app after login.
///
/// Only the pill is visible ([kLanguageToggleHeight] tall, 72 wide). Each
/// segment's tap area is an invisible 44 x 44 box around its half of the
/// pill: it extends above, below and outward, never visibly.
class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  /// Side of one segment's invisible tap area.
  static const double _hit = 44;

  /// Visible width of one segment.
  static const double _pillWidth = 34;

  /// Gap between the track's edge and the selected fill.
  static const double _inset = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String current = Localizations.localeOf(context).languageCode;
    final TextStyle? base = Theme.of(context).textTheme.labelMedium;
    const double trackY = (_hit - kLanguageToggleHeight) / 2;
    const double trackX = _hit - _pillWidth - _inset;

    Widget segment(String code, String label, String semantics) {
      final bool selected = current == code;
      return Semantics(
        button: true,
        selected: selected,
        label: semantics,
        excludeSemantics: true,
        child: GestureDetector(
          key: languageToggleKey(code),
          behavior: HitTestBehavior.opaque,
          onTap: selected
              ? null
              : () => ref.read(localeProvider.notifier).set(Locale(code)),
          child: SizedBox.square(
            dimension: _hit,
            // The visible half sits against the pill's centre line; the rest
            // of the 44 x 44 box is transparent tap area.
            child: Align(
              alignment: code == 'en'
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: Brand.motionFast,
                curve: Brand.motionCurve,
                width: _pillWidth,
                height: kLanguageToggleHeight - 2 * _inset,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: Brand.spaceXs),
                decoration: BoxDecoration(
                  color: selected ? scheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(Brand.radiusPill),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: base?.copyWith(
                      // Unselected stays full-contrast ink on the track
                      // (>= 7:1 in both themes); the fill marks selection.
                      color: selected
                          ? scheme.onPrimary
                          : scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: <Widget>[
        // The only visible part: a 30-pt track, same fill and outline as
        // Sign in.
        Positioned.fill(
          left: trackX,
          right: trackX,
          top: trackY,
          bottom: trackY,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: scheme.secondaryContainer,
              shape: StadiumBorder(side: BorderSide(color: scheme.outline)),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            segment(
              'en',
              l10n.welcomeLanguageEnglish,
              l10n.welcomeLanguageToEnglish,
            ),
            segment(
              'ne',
              l10n.welcomeLanguageNepali,
              l10n.welcomeLanguageToNepali,
            ),
          ],
        ),
      ],
    );
  }
}
