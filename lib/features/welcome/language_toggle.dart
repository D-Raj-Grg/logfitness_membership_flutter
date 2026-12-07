import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/app/locale_controller.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// Key of the toggle's segment for [languageCode] (`'en'` / `'ne'`).
Key languageToggleKey(String languageCode) =>
    ValueKey<String>('language-toggle-$languageCode');

/// The guest home's **EN | ने** switch. Writes the same [localeProvider] the
/// profile screen uses, so the choice persists and carries into the member
/// app after login.
class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String current = Localizations.localeOf(context).languageCode;

    Widget segment(String code, String label, String semantics) {
      final bool selected = current == code;
      return Semantics(
        button: true,
        selected: selected,
        label: semantics,
        excludeSemantics: true,
        child: InkWell(
          key: languageToggleKey(code),
          borderRadius: BorderRadius.circular(Brand.radiusPill),
          onTap: selected
              ? null
              : () => ref.read(localeProvider.notifier).set(Locale(code)),
          child: AnimatedContainer(
            duration: Brand.motionFast,
            curve: Brand.motionCurve,
            // 44 x 44: the minimum comfortable touch target.
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: Brand.spaceSm + 2),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(Brand.radiusPill),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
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
    );
  }
}
