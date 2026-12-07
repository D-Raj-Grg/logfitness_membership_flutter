import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/app/router.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/data/visit/visit_repository.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/visit_day_label.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key visitBookedCallKey = Key('visit-booked-call');
const Key visitBookedWhatsAppKey = Key('visit-booked-whatsapp');
const Key visitBookedDoneKey = Key('visit-booked-done');

/// `/welcome/booked?day=YYYY-MM-DD`: "We'll see you on {day}", with Call and
/// WhatsApp for questions. Without a usable `day` it falls back to the
/// remembered booking, then to "We'll see you soon".
class VisitBookedScreen extends ConsumerWidget {
  const VisitBookedScreen({this.day, super.key});

  /// The booked day (a plain date), from the route.
  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String lang = Localizations.localeOf(context).languageCode;
    final DateTime? day = this.day ?? ref.watch(bookedVisitProvider).value;
    final MarketingGym? gym = ref.watch(marketingContentProvider).value?.gym;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.welcomeVisitBooked)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Brand.gutter,
            Brand.spaceXl,
            Brand.gutter,
            Brand.spaceXl,
          ),
          children: <Widget>[
            Icon(
              Icons.event_available_outlined,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: Brand.spaceLg),
            Text(
              day == null
                  ? l10n.welcomeBookedSoon
                  : l10n.welcomeBookedOn(formatVisitDate(l10n, lang, day)),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            if (gym != null) ...<Widget>[
              const SizedBox(height: Brand.spaceXl),
              Text(
                l10n.welcomeBookedQuestions,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      key: visitBookedCallKey,
                      onPressed: () =>
                          openExternal(context, ref, 'tel:${gym.phoneE164}'),
                      icon: const Icon(Icons.call_outlined),
                      label: Text(l10n.welcomeCall),
                    ),
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: visitBookedWhatsAppKey,
                      onPressed: () =>
                          openExternal(context, ref, gym.whatsappHref),
                      icon: const Icon(Icons.chat_outlined),
                      label: Text(l10n.welcomeWhatsApp),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: Brand.spaceLg),
            SizedBox(
              height: Brand.buttonHeight,
              child: FilledButton(
                key: visitBookedDoneKey,
                onPressed: () => context.go(AppRoutes.welcome),
                child: Text(l10n.welcomeBookedDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
