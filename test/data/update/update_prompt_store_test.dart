import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/update/update_prompt_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('at most once per day per version', () async {
    final DateTime morning = DateTime(2026, 12, 11, 8);
    final DateTime night = DateTime(2026, 12, 11, 23);
    final DateTime tomorrow = DateTime(2026, 12, 12, 8);

    expect(await claimUpdatePrompt('1.4', morning), isTrue);
    expect(await claimUpdatePrompt('1.4', night), isFalse);
    expect(await claimUpdatePrompt('1.5', night), isTrue);
    expect(await claimUpdatePrompt('1.5', tomorrow), isTrue);
    expect(await claimUpdatePrompt('1.5', tomorrow), isFalse);
  });
}
