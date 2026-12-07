import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The clock the guest home and the book-a-visit form read ("open now",
/// which days are bookable). Tests override it.
final welcomeClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
