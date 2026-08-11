// Renders the two screens that gained baking fields, at phone width.
//
// The maths is covered by formula_test.dart; this is here for the failure the
// maths can't catch — a row that overflows, or a figure that never reaches the
// screen. A widget test fails on a RenderFlex overflow, which is exactly the
// risk in a row holding a name, a weight box and two icon buttons.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tastebook/models.dart';
import 'package:tastebook/store.dart';
import 'package:tastebook/ui/costing_screen.dart';
import 'package:tastebook/ui/create_recipe_screen.dart';
import 'package:tastebook/ui/recipe_screen.dart';

Recipe _sourdough() => Recipe(
      id: 't1',
      name: 'Country loaf',
      createdDate: '2026-08-04',
      yieldCount: 2,
      yieldUnit: 'loaves',
      servesPerUnit: 14,
      prep: 30,
      cook: 45,
      groups: [
        IngredientGroup(items: [
          Ingredient('bread flour', const [], 800, true),
          Ingredient('whole wheat flour', const [], 200, true),
          Ingredient('water', const [], 750),
          Ingredient('salt', const [], 20),
          Ingredient('starter', const [], 200),
        ])
      ],
      method: [MethodStep('Mix, then bulk ferment for 4 hours.')],
    );

/// The recipe screen renders the LIVE recipe out of the store (so edits show
/// up immediately), so a test recipe has to be saved before it can be seen.
Recipe _saved(Recipe r) {
  store.saveRecipe(r);
  return r;
}

/// A small phone — the tightest layout the app has to survive.
void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(360 * 3, 800 * 3);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
  });

  testWidgets('the recipe screen shows the formula and what it makes',
      (t) async {
    _phone(t);
    final r = _saved(_sourdough());
    await t.pumpWidget(MaterialApp(home: RecipeScreen([r], 0)));
    await t.pumpAndSettle();

    // Both axes of the yield, in the meta row.
    expect(find.text('2 loaves (28 servings)'), findsOneWidget);

    // The formula's headline figures.
    expect(find.text('1,970 g'), findsOneWidget); // total dough weight
    expect(find.text('1,000 g'), findsOneWidget); // flour, the 100%
    expect(find.text('95%'), findsOneWidget); // hydration: (750+200)/1000

    // And the percentage table.
    expect(find.text('80%'), findsOneWidget); // bread flour
    expect(find.text('75%'), findsOneWidget); // water
    expect(find.text('2%'), findsOneWidget); // salt

    // Scaling is offered in batches, because the recipe says what it yields.
    expect(find.text('1 batch · 2 loaves'), findsOneWidget);
  });

  testWidgets('scaling by the batch scales the weights on screen', (t) async {
    _phone(t);
    await t.pumpWidget(MaterialApp(home: RecipeScreen([_saved(_sourdough())], 0)));
    await t.pumpAndSettle();

    await t.tap(find.byIcon(Icons.add).first);
    await t.pumpAndSettle();

    expect(find.text('2 batches · 4 loaves'), findsOneWidget);
    expect(find.textContaining('1,600 g'), findsWidgets); // bread flour doubled
    expect(find.text('3,940 g'), findsOneWidget); // total weight doubled
    expect(find.text('75%'), findsOneWidget); // percentages don't move
  });

  testWidgets('a cups-only recipe shows no formula at all', (t) async {
    _phone(t);
    final r = Recipe(
      id: 'c1',
      name: 'Nan\'s shortbread',
      serves: 8,
      groups: [
        IngredientGroup(items: [Ingredient('2 cups plain flour')])
      ],
    );
    _saved(r);
    await t.pumpWidget(MaterialApp(home: RecipeScreen([r], 0)));
    await t.pumpAndSettle();

    expect(find.text("Baker's formula"), findsNothing);
    // Says what it makes in the meta row, and offers the portion scaler.
    expect(find.text('serves 8'), findsNWidgets(2));
    expect(find.textContaining('batch'), findsNothing);
  });

  testWidgets('the costing screen shows all three cost figures', (t) async {
    _phone(t);
    store.priceBook.addAll([
      PriceItem(id: 'p1', name: 'flour', unit: 'kg', price: 2),
      PriceItem(id: 'p2', name: 'butter', unit: 'kg', price: 10),
      PriceItem(id: 'p3', name: 'sugar', unit: 'kg', price: 4),
    ]);
    final cake = _saved(Recipe(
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
        ])
      ],
    ));
    await t.pumpWidget(MaterialApp(home: CostingScreen(cake)));
    await t.pumpAndSettle();

    expect(find.text('\$4.50'), findsOneWidget); // the batch
    expect(find.text('per batch'), findsOneWidget);
    expect(find.text('\$2.25'), findsOneWidget); // one cake
    expect(find.text('per cake (÷ 2)'), findsOneWidget);
    expect(find.text('\$0.19'), findsOneWidget); // one slice
    expect(find.text('per serving (÷ 24)'), findsOneWidget);
  });

  testWidgets('costing asks for the yield instead of guessing it', (t) async {
    _phone(t);
    store.priceBook.add(PriceItem(id: 'p1', name: 'flour', unit: 'kg', price: 2));
    final r = _saved(Recipe(
      id: 'k2',
      name: 'Mystery bake',
      groups: [
        IngredientGroup(items: [Ingredient('500 g flour')])
      ],
    ));
    await t.pumpWidget(MaterialApp(home: CostingScreen(r)));
    await t.pumpAndSettle();

    // Still costed — the headline figure and the one priced line.
    expect(find.text('\$1.00'), findsNWidgets(2));
    expect(find.textContaining('per serving'), findsNothing); // but not faked
    expect(find.text('Set yield'), findsOneWidget);
  });

  testWidgets('the editor holds weights, flour flags and the yield fields',
      (t) async {
    _phone(t);
    await t.pumpWidget(
        MaterialApp(home: CreateRecipeScreen(edit: _sourdough())));
    await t.pumpAndSettle();

    expect(find.text('WHAT ONE BATCH MAKES'), findsOneWidget); // section labels are caps
    expect(find.widgetWithText(TextField, '2'), findsOneWidget); // makes
    expect(find.widgetWithText(TextField, 'loaves'), findsOneWidget);
    expect(find.widgetWithText(TextField, '14'), findsOneWidget); // per unit

    // Scroll down to the ingredients — the form is long, and a lazily-built
    // list only lays a row out once it comes into view. This is also what
    // forces those rows through layout on a 360dp phone.
    // (.first is the form itself — the other ListView is the photo strip.)
    await t.drag(find.byType(ListView).first, const Offset(0, -700));
    await t.pumpAndSettle();

    // Weights sit beside their ingredient, and the flours are flagged.
    expect(find.widgetWithText(TextField, '800'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'bread flour'), findsOneWidget);
    expect(find.byIcon(Icons.grain), findsNWidgets(2)); // both flours, flagged
    expect(find.byIcon(Icons.grain_outlined), findsNWidgets(3)); // and the rest
  });
}
