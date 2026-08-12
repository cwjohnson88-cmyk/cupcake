// Renders both candidate marks at the sizes the app actually uses, so the
// choice is made by looking rather than by imagining.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tastebook/brand.dart';
import 'package:tastebook/ui/marks.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(Future.value(ByteData.view(File(f).readAsBytesSync().buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Marcellus', ['fonts/Marcellus-Regular.ttf']);
    await _loadFont('Spectral', [
      'fonts/Spectral-Regular.ttf',
      'fonts/Spectral-Medium.ttf',
    ]);
  });

  testWidgets('oven vs measuring cup, at the sizes the app uses', (t) async {
    // The thumbnail draws the mark at 0.42 of the tile, so these are the real
    // icon sizes for a 120 / 54 / 48 / 40 / 38 px tile.
    const tiles = [120.0, 54.0, 48.0, 40.0, 38.0];

    Widget row(KitchenMark m, String label) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontFamily: Brand.textFace,
                    fontSize: 15,
                    color: Brand.muted)),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final tile in tiles) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: tile,
                      height: tile,
                      color: Brand.wash,
                      child: Center(
                          child: KitchenIcon(m,
                              size: tile * 0.42, color: Brand.muted)),
                    ),
                  ),
                  const SizedBox(width: 18),
                ],
              ],
            ),
            const SizedBox(height: 26),
          ],
        );

    t.view.physicalSize = const Size(760 * 3, 520 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(MaterialApp(
      theme: Brand.themeFor(false),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Brand.paper,
        body: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Recipe placeholder — which one?',
                  style: TextStyle(
                      fontFamily: Brand.displayFace,
                      fontSize: 26,
                      color: Brand.ink)),
              const SizedBox(height: 6),
              Text('120px is the home screen. The rest are list rows.',
                  style: TextStyle(
                      fontFamily: Brand.textFace,
                      fontSize: 14,
                      color: Brand.muted)),
              const SizedBox(height: 22),
              row(KitchenMark.oven, 'Oven'),
              row(KitchenMark.measuringCup, 'Measuring cup'),
            ],
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/marks_choice.png'));
  });
}
