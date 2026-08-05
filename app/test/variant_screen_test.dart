// The variant flow end to end through the widgets: propose, untick, save, and
// find the two recipes linked to each other afterwards.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tastebook/models.dart';
import 'package:tastebook/store.dart';
import 'package:tastebook/ui/recipe_screen.dart';
import 'package:tastebook/ui/swaps_screen.dart';
import 'package:tastebook/ui/variant_screen.dart';

Recipe _cake() => Recipe(
      id: 'c1',
      name: 'Victoria sponge',
      createdDate: '2026-08-04',
      yieldCount: 1,
      yieldUnit: 'cake',
      servesPerUnit: 12,
      groups: [
        IngredientGroup(items: [
          Ingredient('2 cups all-purpose flour, sifted', const [], 250),
          Ingredient('225 g butter, softened', const [], 225),
          Ingredient('1 cup granulated sugar', const [], 200),
        ])
      ],
      method: [MethodStep('Cream the butter and sugar.')],
    );

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(360 * 3, 800 * 3);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await store.load(); // seeds the starter library
  });

  testWidgets('a fresh install comes with a usable library', (t) async {
    expect(store.swaps, isNotEmpty);
    expect(store.swapDiets, contains('Gluten-free'));
    _phone(t);
    await t.pumpWidget(const MaterialApp(home: SwapsScreen()));
    await t.pumpAndSettle();
    expect(find.text('GLUTEN-FREE'), findsOneWidget);
    expect(find.text('1:1 gluten-free baking blend'), findsOneWidget);
  });

  testWidgets('the review screen shows before and after', (t) async {
    _phone(t);
    final r = _cake();
    store.saveRecipe(r);
    await t.pumpWidget(MaterialApp(home: VariantScreen(r, 'Gluten-free')));
    await t.pumpAndSettle();

    expect(find.text('2 cups all-purpose flour, sifted'), findsOneWidget);
    expect(find.text('2 cups 1:1 gluten-free baking blend, sifted'),
        findsOneWidget);
    expect(find.textContaining('xanthan gum'), findsOneWidget);
    expect(find.text('1 of 1 change will be applied'), findsOneWidget);
  });

  testWidgets('unticking a change drops it from the count', (t) async {
    _phone(t);
    final r = _cake();
    r.groups.first.items.add(Ingredient('1 cup milk'));
    store.saveRecipe(r);
    await t.pumpWidget(MaterialApp(home: VariantScreen(r, 'Vegan')));
    await t.pumpAndSettle();

    // Vegan hits the butter and the milk; the sugar and flour are untouched.
    expect(find.text('2 of 2 changes will be applied'), findsOneWidget);
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    expect(find.text('1 of 2 changes will be applied'), findsOneWidget);
  });

  testWidgets('saving creates a linked variant', (t) async {
    _phone(t);
    final r = _cake();
    store.saveRecipe(r);
    await t.pumpWidget(MaterialApp(home: VariantScreen(r, 'Gluten-free')));
    await t.pumpAndSettle();

    await t.tap(find.text('Save variant'));
    await t.pumpAndSettle();

    final v = store.recipes.firstWhere((x) => x.variantOf == 'c1');
    expect(v.name, 'Victoria sponge — Gluten-free');
    expect(v.groups.first.items.first.text,
        '2 cups 1:1 gluten-free baking blend, sifted');
    expect(v.createdDate, isNotEmpty); // dated like any other recipe
    // The original is untouched.
    expect(store.byId('c1')!.groups.first.items.first.text,
        '2 cups all-purpose flour, sifted');
    // And it opened the new one.
    expect(find.text('Victoria sponge — Gluten-free'), findsWidgets);
  });

  testWidgets('each recipe links to the other', (t) async {
    _phone(t);
    final r = _cake();
    store.saveRecipe(r);
    final v = r.copy()
      ..id = 'v1'
      ..name = 'Victoria sponge — Vegan'
      ..variantOf = 'c1'
      ..variantName = 'Vegan';
    store.saveRecipe(v);

    await t.pumpWidget(MaterialApp(home: RecipeScreen([r], 0)));
    await t.pumpAndSettle();
    expect(find.text('VARIANTS'), findsOneWidget);
    expect(find.text('Vegan'), findsOneWidget);

    await t.pumpWidget(MaterialApp(home: RecipeScreen([v], 0)));
    await t.pumpAndSettle();
    expect(find.text('VERSIONS'), findsOneWidget);
    expect(find.text('Victoria sponge'), findsOneWidget); // back to the parent
  });

  testWidgets('the picker offers only diets it can act on', (t) async {
    _phone(t);
    final r = _cake();
    store.saveRecipe(r);
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: TextButton(
            onPressed: () => showMakeVariantSheet(ctx, r),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    // Flour and butter are in the recipe; nothing here is a nut or an egg.
    expect(find.text('Gluten-free'), findsOneWidget);
    expect(find.text('Dairy-free'), findsOneWidget);
    expect(find.text('Vegan'), findsOneWidget);
    expect(find.text('Nut-free'), findsNothing);
    expect(find.text('Egg-free'), findsNothing);
    // And there's always a way through for anything else.
    expect(find.text('Something else…'), findsOneWidget);
  });

  testWidgets('a recipe with no matching swap says so plainly', (t) async {
    _phone(t);
    final plain = Recipe(
      id: 'p1',
      name: 'Meringue',
      groups: [
        IngredientGroup(items: [Ingredient('200 g caster sugar')])
      ],
    );
    store.saveRecipe(plain);
    await t.pumpWidget(MaterialApp(home: VariantScreen(plain, 'Gluten-free')));
    await t.pumpAndSettle();

    expect(find.text('No swap fits this one yet'), findsOneWidget);
    expect(find.text('Saves an untouched copy to edit yourself'), findsOneWidget);
  });
}
