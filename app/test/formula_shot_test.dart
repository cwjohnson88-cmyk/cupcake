// Renders the new screens to PNGs so they can be looked at, not just asserted
// against. Compiling and passing finders is not the same as seeing the page.
//
//   flutter test test/formula_shot_test.dart --update-goldens
//
// The app's real fonts are loaded first — without them everything renders as
// Ahem boxes and the picture tells you nothing about spacing or line breaks.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tastebook/brand.dart';
import 'package:tastebook/models.dart';
import 'package:tastebook/store.dart';
import 'package:tastebook/ui/costing_screen.dart';
import 'package:tastebook/ui/create_recipe_screen.dart';
import 'package:tastebook/ui/recipe_screen.dart';
import 'package:tastebook/ui/swaps_screen.dart';
import 'package:tastebook/ui/variant_screen.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Marcellus', ['fonts/Marcellus-Regular.ttf']);
    // All four weights: the meta row and other emphasis text ask for w500/600,
    // and an unloaded weight renders as placeholder boxes.
    await _loadFont('Spectral', [
      'fonts/Spectral-Regular.ttf',
      'fonts/Spectral-Italic.ttf',
      'fonts/Spectral-Medium.ttf',
      'fonts/Spectral-SemiBold.ttf',
    ]);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
  });

  Future<void> shoot(WidgetTester t, Widget w, String name,
      {double h = 1000}) async {
    t.view.physicalSize = Size(390 * 3, h * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    // The app's own theme, so body text renders in Spectral rather than in
    // the test framework's placeholder font.
    await t.pumpWidget(MaterialApp(theme: Brand.themeFor(false), home: w));
    await t.pumpAndSettle();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('recipe with formula', (t) async {
    final r = Recipe(
      id: 's1',
      name: 'Country loaf',
      subtitle: 'Naturally leavened',
      createdDate: '2026-08-04',
      yieldCount: 2,
      yieldUnit: 'loaves',
      servesPerUnit: 14,
      prep: 30,
      cook: 45,
      groups: [
        IngredientGroup(items: [
          Ingredient('Bread flour', const [], 800, true),
          Ingredient('Whole wheat flour', const [], 200, true),
          Ingredient('Water', const [], 750),
          Ingredient('Salt', const [], 20),
          Ingredient('Sourdough starter', const [], 200),
        ])
      ],
      method: [MethodStep('Mix and rest for one hour.')],
    );
    store.saveRecipe(r);
    await shoot(t, RecipeScreen([r], 0), 'recipe_formula', h: 1200);
  });

  testWidgets('costing three ways', (t) async {
    store.priceBook.addAll([
      PriceItem(id: 'p1', name: 'flour', unit: 'kg', price: 2),
      PriceItem(id: 'p2', name: 'butter', unit: 'kg', price: 10),
      PriceItem(id: 'p3', name: 'sugar', unit: 'kg', price: 4),
    ]);
    final cake = Recipe(
      id: 'k1',
      name: 'Victoria sponge',
      yieldCount: 2,
      yieldUnit: 'cakes',
      servesPerUnit: 12,
      groups: [
        IngredientGroup(items: [
          Ingredient('500 g flour'),
          Ingredient('250 g butter'),
          Ingredient('250 g sugar'),
          Ingredient('4 eggs'),
        ])
      ],
    );
    store.saveRecipe(cake);
    await shoot(t, CostingScreen(cake), 'costing_three_ways', h: 700);
  });

  testWidgets('editor with weights', (t) async {
    final r = Recipe(
      id: 's2',
      name: 'Country loaf',
      yieldCount: 2,
      yieldUnit: 'loaves',
      servesPerUnit: 14,
      groups: [
        IngredientGroup(items: [
          Ingredient('Bread flour', const [], 800, true),
          Ingredient('Water', const [], 750),
          Ingredient('Salt', const [], 20),
        ])
      ],
    );
    await shoot(t, CreateRecipeScreen(edit: r), 'editor_weights', h: 1100);
  });

  testWidgets('variant review', (t) async {
    final r = Recipe(
      id: 'v0',
      name: 'Victoria sponge',
      yieldCount: 1,
      yieldUnit: 'cake',
      servesPerUnit: 12,
      groups: [
        IngredientGroup(items: [
          Ingredient('2 cups all-purpose flour, sifted', const [], 250),
          Ingredient('225 g butter, softened', const [], 225),
          Ingredient('1 cup whole milk'),
          Ingredient('1 cup granulated sugar', const [], 200),
        ])
      ],
    );
    store.saveRecipe(r);
    await shoot(t, VariantScreen(r, 'Vegan'), 'variant_review', h: 900);
  });

  testWidgets('substitution library', (t) async {
    await shoot(t, const SwapsScreen(), 'swap_library', h: 1100);
  });
}
