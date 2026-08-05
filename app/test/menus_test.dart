// Menus sliced four ways: type, region, holiday, season.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tastebook/models.dart';
import 'package:tastebook/store.dart';
import 'package:tastebook/ui/menus_screen.dart';

Menu _buche() => Menu(
      id: 'm1',
      name: 'Bûche & friends',
      kind: 'Cakes',
      region: 'French',
      holiday: 'Christmas',
      season: 'Winter',
    );

Menu _sourdough() => Menu(
      id: 'm2',
      name: 'Everyday loaves',
      kind: 'Breads',
      region: 'French',
    );

Menu _easter() => Menu(
      id: 'm3',
      name: 'Easter bakes',
      kind: 'Cakes',
      region: 'British',
      holiday: 'Easter',
      season: 'Spring',
    );

void main() {
  group('the four axes', () {
    test('a menu reports and sets its value on each axis', () {
      final m = _buche();
      expect(m.valueOn('Type'), 'Cakes');
      expect(m.valueOn('Region'), 'French');
      expect(m.valueOn('Holiday'), 'Christmas');
      expect(m.valueOn('Season'), 'Winter');
      m.setOn('Region', 'Nordic');
      expect(m.region, 'Nordic');
      expect(m.valueOn('nonsense'), '');
    });

    test('labels list only what has been said', () {
      expect(_buche().labels, ['Cakes', 'French', 'Christmas', 'Winter']);
      expect(_sourdough().labels, ['Breads', 'French']);
      expect(Menu(id: 'x').labels, isEmpty);
    });

    test('filters are ANDed, not ORed', () {
      final b = _buche();
      expect(b.matches({'Region': 'French'}), isTrue);
      expect(b.matches({'Region': 'French', 'Holiday': 'Christmas'}), isTrue);
      // French AND Easter is nothing, not "French or Easter".
      expect(b.matches({'Region': 'French', 'Holiday': 'Easter'}), isFalse);
    });

    test('an empty filter value means any', () {
      expect(_sourdough().matches({'Holiday': ''}), isTrue);
      expect(_sourdough().matches({}), isTrue);
      // But asking for a holiday excludes the menu that has none.
      expect(_sourdough().matches({'Holiday': 'Christmas'}), isFalse);
    });

    test('the axes round-trip through json', () {
      final m = Menu.fromJson(_buche().toJson());
      expect(m.kind, 'Cakes');
      expect(m.region, 'French');
      expect(m.holiday, 'Christmas');
      expect(m.season, 'Winter');
    });

    test('a menu saved before the axes existed still loads', () {
      final old = {'id': 'legacy', 'name': 'Spring tasting', 'season': 'Spring'};
      final m = Menu.fromJson(old);
      expect(m.season, 'Spring');
      expect(m.kind, '');
      expect(m.labels, ['Spring']);
    });
  });

  group('what the filter offers', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await store.load();
      for (final m in [_buche(), _sourdough(), _easter()]) {
        store.saveMenu(m);
      }
    });

    test('only values that will actually find something', () {
      expect(store.menuValues('Holiday'), ['Christmas', 'Easter']);
      expect(store.menuValues('Region'), ['French', 'British']); // suggested order
      expect(store.menuValues('Type'), ['Cakes', 'Breads']);
    });

    test('a baker’s own word is offered alongside the suggestions', () {
      store.saveMenu(Menu(id: 'm4', name: 'Songkran', holiday: 'Songkran'));
      expect(store.menuValues('Holiday'), ['Christmas', 'Easter', 'Songkran']);
    });

    test('an axis nobody has used offers nothing', () {
      SharedPreferences.setMockInitialValues({});
      store.menus.clear();
      store.saveMenu(Menu(id: 'm9', name: 'Plain'));
      expect(store.menuValues('Region'), isEmpty);
    });
  });

  group('the menus screen', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await store.load();
      for (final m in [_buche(), _sourdough(), _easter()]) {
        store.saveMenu(m);
      }
    });

    testWidgets('filters down to one menu, then clears', (t) async {
      t.view.physicalSize = const Size(360 * 3, 800 * 3);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      await t.pumpWidget(const MaterialApp(home: MenusScreen()));
      await t.pumpAndSettle();
      expect(find.text('Bûche & friends'), findsOneWidget);
      expect(find.text('Everyday loaves'), findsOneWidget);
      expect(find.text('Easter bakes'), findsOneWidget);

      // Filter to Christmas.
      await t.tap(find.text('Holiday'));
      await t.pumpAndSettle();
      await t.tap(find.text('Christmas').last);
      await t.pumpAndSettle();

      expect(find.text('Bûche & friends'), findsOneWidget);
      expect(find.text('Everyday loaves'), findsNothing);
      expect(find.text('Easter bakes'), findsNothing);

      await t.tap(find.byIcon(Icons.filter_alt_off_outlined));
      await t.pumpAndSettle();
      expect(find.text('Everyday loaves'), findsOneWidget);
    });

    testWidgets('the editor writes all four axes, and a word of its own',
        (t) async {
      t.view.physicalSize = const Size(360 * 3, 900 * 3);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final m = Menu(id: 'new1', name: 'Winter box');
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => showMenuEdit(ctx, m),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();

      expect(find.text('TYPE'), findsOneWidget);
      expect(find.text('REGION'), findsOneWidget);
      expect(find.text('HOLIDAY'), findsOneWidget);
      expect(find.text('SEASON'), findsOneWidget);

      await t.tap(find.widgetWithText(ChoiceChip, 'Pastries'));
      await t.pumpAndSettle();

      // A holiday the suggestions don't know about.
      await t.scrollUntilVisible(
          find.byKey(const ValueKey('own-Holiday')), 200,
          scrollable: find.byType(Scrollable).last);
      await t.tap(find.byKey(const ValueKey('own-Holiday')));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'Songkran');
      await t.tap(find.text('Use it'));
      await t.pumpAndSettle();

      // Four axes make a tall sheet — Save is below the fold.
      await t.scrollUntilVisible(find.text('Save'), 200,
          scrollable: find.byType(Scrollable).last);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();

      expect(m.kind, 'Pastries');
      expect(m.holiday, 'Songkran');
      expect(store.menuById('new1')!.labels, ['Pastries', 'Songkran']);
    });

    testWidgets('two filters that can’t both be true say so', (t) async {
      t.view.physicalSize = const Size(360 * 3, 800 * 3);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      await t.pumpWidget(const MaterialApp(home: MenusScreen()));
      await t.pumpAndSettle();

      await t.tap(find.text('Holiday'));
      await t.pumpAndSettle();
      await t.tap(find.text('Easter').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Region'));
      await t.pumpAndSettle();
      await t.tap(find.text('French').last);
      await t.pumpAndSettle();

      expect(find.textContaining('No menus match'), findsOneWidget);
    });
  });
}
