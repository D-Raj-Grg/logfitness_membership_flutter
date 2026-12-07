import 'package:flutter/material.dart';

import 'package:logfitness_membership_flutter/features/common/placeholder_screen.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// Placeholder for `/welcome/book`. Task 8 of the guest-marketing-home plan
/// replaces this file wholesale with the real booking form.
class BookVisitScreen extends StatelessWidget {
  const BookVisitScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      PlaceholderScreen(title: AppLocalizations.of(context).welcomeBookVisit);
}
