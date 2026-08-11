// The bake-day screen: does the chain that the engine computes actually reach
// the baker's eyes, and does the day survive a narrow phone.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tastebook/models.dart';
import 'package:tastebook/store.dart';
import 'package:tastebook/ui/production_screen.dart';

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(360 * 3, 800 * 3);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

Future<void> _seed() async {
  SharedPreferences.setMockInitialValues({});
  await store.load();
  store.saveEquipment(Equipment(
      id: 'm1', name: '7-qt mixer', kind: 'mixer', batchCapacityGrams: 1000));
  store.saveEquipment(Equipment(
      id: 'o1', name: 'Deck oven', kind: 'oven', unitsPerShelf: 16));
  store.saveRecipe(Recipe(
    id: 'ck',
    name: 'Chocolate chip cookies',
    yieldCount: 24,
    yieldUnit: 'cookies',
    perShelf: 16,
    prep: 20,
    cook: 12,
    groups: [
      IngredientGroup(items: [
        Ingredient('1 kg flour', const [], 1000, true),
        Ingredient('600 g butter', const [], 600),
        Ingredient('500 g sugar', const [], 500),
      ])
    ],
  ));
  store.saveRecipe(Recipe(
    id: 'ca',
    name: 'Layer cake',
    yieldCount: 1,
    yieldUnit: 'cake',
    servesPerUnit: 12,
    perShelf: 2,
    prep: 30,
    cook: 60,
  ));
}

void main() {
  setUp(_seed);

  testWidgets('the whole chain reaches the screen', (t) async {
    _phone(t);
    store.saveProductionPlan(ProductionPlan(
      id: 'pp1',
      name: 'Saturday market',
      date: '2026-08-08',
      readyBy: '07:00',
      mixerId: 'm1',
      ovenId: 'o1',
      items: [ProductionItem(recipeId: 'ck', needed: 96)],
    ));
    await t.pumpWidget(
        const MaterialApp(home: ProductionDetailScreen('pp1')));
    await t.pumpAndSettle();

    expect(find.text('READY BY 07:00'), findsOneWidget);
    // 4 batches x 3 mixes x 20 min prep = 240; 6 loads x 12 = 72. 312 before
    // 07:00 is 01:48.
    expect(find.text('01:48'), findsOneWidget);
    expect(find.text('96 cookies needed'), findsOneWidget);
    expect(find.text('4 batches'), findsOneWidget);
    expect(find.text('12 mixes'), findsOneWidget);
    expect(find.text('6 loads'), findsOneWidget);
    // And it explains why 4 batches is 6 loads.
    expect(find.textContaining('6 oven loads for 4 batches'), findsOneWidget);
    expect(find.textContaining('3 mixes per batch'), findsOneWidget);
  });

  testWidgets('servings are converted to units on screen', (t) async {
    _phone(t);
    store.saveProductionPlan(ProductionPlan(
      id: 'pp2',
      name: 'Wedding',
      readyBy: '14:00',
      ovenId: 'o1',
      items: [ProductionItem(recipeId: 'ca', needed: 60, byServing: true)],
    ));
    await t.pumpWidget(
        const MaterialApp(home: ProductionDetailScreen('pp2')));
    await t.pumpAndSettle();

    expect(find.text('60 servings → 5 cakes'), findsOneWidget);
    expect(find.text('5 batches'), findsOneWidget);
  });

  testWidgets('a day with nothing in it says what to do', (t) async {
    _phone(t);
    store.saveProductionPlan(ProductionPlan(id: 'pp3', name: 'Empty'));
    await t.pumpWidget(
        const MaterialApp(home: ProductionDetailScreen('pp3')));
    await t.pumpAndSettle();

    expect(find.textContaining('Add what you need to bake'), findsOneWidget);
    // No start time invented, and no bare dash left standing in for one.
    expect(find.text('Nothing to schedule yet'), findsOneWidget);
    expect(find.text('—'), findsNothing);
  });

  testWidgets('an impossible day is flagged, not just scheduled', (t) async {
    _phone(t);
    store.saveProductionPlan(ProductionPlan(
      id: 'pp4',
      name: 'Too much',
      readyBy: '07:00',
      mixerId: 'm1',
      ovenId: 'o1',
      items: [ProductionItem(recipeId: 'ck', needed: 960)],
    ));
    await t.pumpWidget(
        const MaterialApp(home: ProductionDetailScreen('pp4')));
    await t.pumpAndSettle();

    expect(find.textContaining('of work for one person'), findsOneWidget);
    // 25 h 20 min before 07:00 lands two days back, and says so rather than
    // showing a bare "05:40" that reads as this morning.
    expect(find.textContaining('2 days before'), findsOneWidget);
  });

  testWidgets('deleting a machine leaves plans intact, without its ceiling',
      (t) async {
    _phone(t);
    store.saveProductionPlan(ProductionPlan(
      id: 'pp5',
      name: 'Market',
      readyBy: '07:00',
      mixerId: 'm1',
      ovenId: 'o1',
      items: [ProductionItem(recipeId: 'ck', needed: 96)],
    ));
    store.deleteEquipment('m1');

    expect(store.productionById('pp5')!.mixerId, '');
    await t.pumpWidget(
        const MaterialApp(home: ProductionDetailScreen('pp5')));
    await t.pumpAndSettle();

    // Still plans; just no longer splits batches into mixes.
    expect(find.text('4 batches'), findsOneWidget);
    expect(find.text('12 mixes'), findsNothing);
    expect(find.textContaining('Planned against Deck oven'), findsOneWidget);
  });

  testWidgets('the list shows the start time for each day', (t) async {
    _phone(t);
    store.saveProductionPlan(ProductionPlan(
      id: 'pp6',
      name: 'Saturday market',
      date: '2026-08-08',
      readyBy: '07:00',
      ovenId: 'o1',
      items: [ProductionItem(recipeId: 'ck', needed: 96)],
    ));
    await t.pumpWidget(const MaterialApp(home: ProductionScreen()));
    await t.pumpAndSettle();

    expect(find.text('Saturday market'), findsOneWidget);
    expect(find.textContaining('1 thing to bake'), findsOneWidget);
    expect(find.textContaining('start '), findsOneWidget);
  });
}
