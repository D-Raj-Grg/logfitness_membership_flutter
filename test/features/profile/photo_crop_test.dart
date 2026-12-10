import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:logfitness_membership_flutter/features/profile/photo_crop.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

void main() {
  test('cuts what the frame shows', () {
    // 2000x1000 in a 400 frame: 2.5 photo pixels per display unit.
    expect(
      cropAreaFor(
        width: 2000,
        height: 1000,
        viewport: 400,
        topLeft: const Offset(200, 0),
        zoom: 1,
      ),
      (x: 500, y: 0, size: 1000),
    );
    expect(
      cropAreaFor(
        width: 2000,
        height: 1000,
        viewport: 400,
        topLeft: const Offset(100, 40),
        zoom: 2,
      ),
      (x: 250, y: 100, size: 500),
    );
  });

  test('never reaches past the photo', () {
    final CropArea area = cropAreaFor(
      width: 600,
      height: 900,
      viewport: 300,
      topLeft: const Offset(50, 900),
      zoom: 1,
    );
    expect(area, (x: 0, y: 300, size: 600));
  });

  test('cutSquare and rotateQuarter give the expected sizes', () {
    final CropSource source = prepareForCrop(
      img.encodeJpg(img.Image(width: 40, height: 20)),
    )!;
    expect((source.width, source.height), (40, 20));
    final CropSource turned = rotateQuarter(source);
    expect((turned.width, turned.height), (20, 40));
    final img.Image cut = img.decodeJpg(
      cutSquare((bytes: source.bytes, area: (x: 5, y: 0, size: 10))),
    )!;
    expect((cut.width, cut.height), (10, 10));
    expect(prepareForCrop(Uint8List.fromList(<int>[1, 2, 3])), isNull);
  });

  testWidgets('Use returns a square from the middle', (tester) async {
    Uint8List? result;
    final Uint8List wide = img.encodeJpg(img.Image(width: 80, height: 40));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<Uint8List>(
                MaterialPageRoute<Uint8List>(
                  builder: (_) => PhotoCropScreen(picked: wide),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    // compute() runs in a real isolate, so give it real time.
    Future<void> wait() async {
      for (int i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tap(find.text('open'));
    await wait();
    expect(find.byKey(photoCropUseKey), findsOneWidget);

    await tester.drag(find.byKey(photoCropZoomKey), const Offset(100, 0));
    await tester.pump();
    expect(
      tester.widget<Slider>(find.byKey(photoCropZoomKey)).value,
      greaterThan(1),
    );

    await tester.tap(find.byKey(photoCropUseKey));
    await wait();
    final img.Image cut = img.decodeJpg(result!)!;
    expect(cut.width, cut.height);
    expect(cut.width, lessThan(40));
  });
}
