// Menus sliced four ways: type, region, holiday, season.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cupcake/models.dart';
import 'package:cupcake/store.dart';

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
}
