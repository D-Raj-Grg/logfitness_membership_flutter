import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:logfitness_membership_flutter/app/theme.dart';
import 'package:logfitness_membership_flutter/data/member/current_member.dart';
import 'package:logfitness_membership_flutter/data/member/member_photo_repository.dart';
import 'package:logfitness_membership_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_membership_flutter/features/profile/photo_crop.dart';
import 'package:logfitness_membership_flutter/features/profile/photo_picker.dart';
import 'package:logfitness_membership_flutter/features/profile/profile_avatar.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const CurrentMember _me = CurrentMember(
  memberId: 'm1',
  orgId: 'o1',
  orgName: 'Lord of Gyms Fitness',
  currency: 'NPR',
  timezone: 'Asia/Kathmandu',
  homeBranchId: 'b1',
  homeBranchName: 'Hetauda',
  memberCode: 'M-001',
  fullName: 'Sita Sharma',
  phone: '9841000000',
  status: MemberStatus.active,
);

class _FakeStore implements MemberPhotoStore {
  final List<String> uploaded = <String>[];
  final List<String> removed = <String>[];
  String? previous = 'o1/m1/old.jpg';
  bool rpcFails = false;
  bool removeFails = false;

  @override
  Future<String?> photoPath(String memberId) async => null;

  @override
  Future<String> signedUrl(String path) async => 'https://example.test/$path';

  @override
  Future<void> upload(String path, Uint8List jpeg) async => uploaded.add(path);

  @override
  Future<void> remove(String path) async {
    removed.add(path);
    if (removeFails) {
      throw Exception('remove');
    }
  }

  @override
  Future<String?> setMyPhoto(String path) async {
    if (rpcFails) {
      throw Exception('rpc');
    }
    return previous;
  }
}

class _FakeRepo implements MemberPhotoRepository {
  int uploads = 0;
  Completer<void> done = Completer<void>();

  @override
  Future<String?> photoUrl(CurrentMember me) async => null;

  @override
  Future<void> setPhoto(CurrentMember me, Uint8List picked) {
    uploads++;
    return done.future;
  }
}

class _FakePicker implements PhotoPicker {
  PlatformException? error;
  int settingsOpened = 0;

  @override
  Future<Uint8List?> pick(ImageSource source) async {
    if (error != null) {
      throw error!;
    }
    return Uint8List.fromList(<int>[1]);
  }

  @override
  Future<Uint8List?> lost() async => null;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

Future<void> _pump(
  WidgetTester tester,
  _FakeRepo repo,
  _FakePicker picker, {
  bool backOutOfCrop = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        memberPhotoRepositoryProvider.overrideWithValue(repo),
        memberPhotoUrlProvider.overrideWith((ref) async => null),
        photoPickerProvider.overrideWithValue(picker),
        photoCropperProvider.overrideWithValue(
          (BuildContext _, Uint8List picked) async =>
              backOutOfCrop ? null : picked,
        ),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Center(
            child: ProfileAvatar(member: _me, initials: 'SS'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, Key option) async {
  await tester.tap(find.byKey(profileAvatarKey));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(option));
  // Not pumpAndSettle: the progress spinner never settles.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('upload order', () {
    final Uint8List png = img.encodePng(img.Image(width: 8, height: 8));

    test('uploads under the member folder, then removes the old one', () async {
      final _FakeStore store = _FakeStore()..removeFails = true;
      await MemberPhotoRepository(store).setPhoto(_me, png);
      expect(store.uploaded.single, matches(r'^o1/m1/\d+\.jpg$'));
      expect(store.removed, <String>['o1/m1/old.jpg']);
    });

    test('removes the new object when the rpc fails', () async {
      final _FakeStore store = _FakeStore()..rpcFails = true;
      await expectLater(
        MemberPhotoRepository(store).setPhoto(_me, png),
        throwsA(anything),
      );
      expect(store.removed, store.uploaded);
    });
  });

  test('toUploadJpeg gives a small JPEG without EXIF', () {
    final img.Image source = img.Image(width: 2000, height: 1000);
    source.exif.imageIfd['Make'] = 'Phone';
    final Uint8List out = toUploadJpeg(img.encodeJpg(source));
    expect(out.sublist(0, 2), <int>[0xff, 0xd8]);
    final img.Image decoded = img.decodeJpg(out)!;
    expect(decoded.width, 1024);
    expect(decoded.exif.imageIfd.containsKey(0x010f), isFalse);
  });

  testWidgets('shows progress and ignores a second tap', (tester) async {
    final _FakeRepo repo = _FakeRepo();
    await _pump(tester, repo, _FakePicker());
    expect(find.text('SS'), findsOneWidget);

    await _choose(tester, profilePhotoLibraryKey);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byKey(profileAvatarKey));
    await tester.pump();
    expect(find.byKey(profilePhotoLibraryKey), findsNothing);
    expect(repo.uploads, 1);

    repo.done.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Photo updated'), findsOneWidget);
  });

  testWidgets('a failed upload says so', (tester) async {
    final _FakeRepo repo = _FakeRepo();
    await _pump(tester, repo, _FakePicker());
    await _choose(tester, profilePhotoCameraKey);
    repo.done.completeError(Exception('no'));
    await tester.pumpAndSettle();
    expect(
      find.text('Your photo was not saved. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('closing the crop screen uploads nothing', (tester) async {
    final _FakeRepo repo = _FakeRepo();
    await _pump(tester, repo, _FakePicker(), backOutOfCrop: true);
    await _choose(tester, profilePhotoLibraryKey);
    await tester.pumpAndSettle();
    expect(repo.uploads, 0);
    expect(find.text('Photo updated'), findsNothing);
  });

  testWidgets('denied camera offers Settings', (tester) async {
    final _FakeRepo repo = _FakeRepo();
    final _FakePicker picker = _FakePicker()
      ..error = PlatformException(code: 'camera_access_denied');
    await _pump(tester, repo, picker);
    await _choose(tester, profilePhotoCameraKey);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(picker.settingsOpened, 1);
    expect(repo.uploads, 0);
  });
}
