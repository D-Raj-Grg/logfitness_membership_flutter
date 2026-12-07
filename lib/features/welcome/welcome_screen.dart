import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/app/router.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key welcomeLogInKey = Key('welcome-log-in');
const Key welcomeBookVisitKey = Key('welcome-book-visit');

/// Placeholder for the guest home (`/welcome`), the app's front door while no
/// member is signed in. Task 7 of the guest-marketing-home plan replaces this
/// file wholesale; until then it only proves the routing: a visible "Log in"
/// control and a way into the booking flow.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: <Widget>[
          TextButton(
            key: welcomeLogInKey,
            onPressed: () => context.go(AppRoutes.login),
            child: Text(l10n.welcomeLogIn),
          ),
          const SizedBox(width: Brand.spaceSm),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(Brand.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.comingSoon,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceLg),
              FilledButton(
                key: welcomeBookVisitKey,
                // Nested under /welcome: `go` builds [welcome, book], so the
                // app bar gets a back button.
                onPressed: () => context.go(AppRoutes.bookVisit),
                child: Text(l10n.welcomeBookVisit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
