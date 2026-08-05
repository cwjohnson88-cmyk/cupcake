// The backwards chain: servings → units → batches → mixes → oven loads →
// ingredients → cost → what time to start.
//
// The case that matters most is the one where the two ceilings disagree: four
// batches that need six oven loads. Every number below was worked out by hand
// first.
import 'package:flutter_test/flutter_test.dart';
import 'package:tastebook/models.dart';
import 'package:tastebook/production.dart';

/// 24 cookies a batch, 12 minutes in the oven, 20 minutes to make up.
/// One batch of dough weighs 2400 g.
Recipe _cookies() => Recipe(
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
          Ingredient('300 g chocolate', const [], 300),
        ])
      ],
    );

/// One cake, 12 slices, an hour in the oven. Two fit on a shelf.
Recipe _cake() => Recipe(
      id: 'ca',
      name: 'Layer cake',
      yieldCount: 1,
      yieldUnit: 'cake',
      servesPerUnit: 12,
      perShelf: 2,
      prep: 30,
      cook: 60,
      groups: [
        IngredientGroup(items: [
          Ingredient('500 g flour', const [], 500, true),
          Ingredient('400 g sugar', const [], 400),
        ])
      ],
    );

Equipment _mixer(double capacity) => Equipment(
    id: 'm1', name: '7-qt mixer', kind: 'mixer', batchCapacityGrams: capacity);

Equipment _oven(int perShelf, {int shelves = 1, int turnaround = 0}) =>
    Equipment(
        id: 'o1',
        name: 'Deck oven',
        kind: 'oven',
        unitsPerShelf: perShelf,
        shelves: shelves,
        turnaroundMinutes: turnaround);

void main() {
  group('what is actually needed', () {
    test('units asked for are units needed', () {
      expect(unitsNeededFor(ProductionItem(recipeId: 'ck', needed: 300),
              _cookies()),
          300);
    });

    test('servings convert to units, rounding up', () {
      // 60 people, 12 slices a cake — five cakes. A part-cake is no use.
      expect(
          unitsNeededFor(
              ProductionItem(recipeId: 'ca', needed: 60, byServing: true),
              _cake()),
          5);
      expect(
          unitsNeededFor(
              ProductionItem(recipeId: 'ca', needed: 61, byServing: true),
              _cake()),
          6);
    });

    test('a recipe with no servings-per-unit treats one unit as one serving',
        () {
      final cupcakes = Recipe(id: 'cu', yieldCount: 24, yieldUnit: 'cupcakes');
      expect(
          unitsNeededFor(
              ProductionItem(recipeId: 'cu', needed: 50, byServing: true),
              cupcakes),
          50);
    });
  });

  group('batches and the mixer', () {
    test('whole batches, with the spares said out loud', () {
      final p = planItem(_cookies(), 300);
      expect(p.batches, 13); // 12 x 24 = 288, one short
      expect(p.made, 312);
      expect(p.spare, 12);
      expect(p.notes.join(), contains('12 spare'));
    });

    test('a bowl that fits the batch means one mix', () {
      final p = planItem(_cookies(), 24, mixer: _mixer(3000));
      expect(p.doughPerBatch, 2400);
      expect(p.mixesPerBatch, 1);
      expect(p.totalMixes, 1);
    });

    test('a batch too heavy for the bowl becomes several mixes', () {
      // 2400 g of dough, a bowl that takes 1000 g.
      final p = planItem(_cookies(), 48, mixer: _mixer(1000));
      expect(p.mixesPerBatch, 3);
      expect(p.batches, 2);
      expect(p.totalMixes, 6);
      expect(p.notes.join(), contains('3 mixes per batch'));
    });

    test('no mixer set means no mixer ceiling', () {
      expect(planItem(_cookies(), 300).mixesPerBatch, 1);
    });

    test('an unweighed recipe cannot hit a weight ceiling', () {
      final vague = Recipe(id: 'v', yieldCount: 12, groups: [
        IngredientGroup(items: [Ingredient('2 cups flour')])
      ]);
      expect(planItem(vague, 12, mixer: _mixer(100)).mixesPerBatch, 1);
    });
  });

  group('the oven is what sets the alarm', () {
    test('loads follow the oven, not the batches', () {
      // 4 batches = 96 cookies; an oven that takes 16 at a time = 6 loads.
      final p = planItem(_cookies(), 96, oven: _oven(16));
      expect(p.batches, 4);
      expect(p.ovenLoads, 6);
      expect(p.ovenMinutes, 72); // 6 x 12
      expect(p.notes.join(), contains('6 oven loads for 4 batches'));
    });

    test('the recipe decides how many fit on a shelf, not the oven', () {
      // The same oven: 16 cookies to a shelf, but only 2 cakes.
      final oven = _oven(16);
      expect(planItem(_cookies(), 96, oven: oven).ovenLoads, 6);
      expect(planItem(_cake(), 6, oven: oven).ovenLoads, 3); // 2 per shelf
    });

    test('a recipe that has not said falls back to the oven figure', () {
      final quiet = _cookies()..perShelf = null;
      expect(planItem(quiet, 96, oven: _oven(16)).ovenLoads, 6);
    });

    test('shelves multiply what one load holds', () {
      final p = planItem(_cookies(), 96, oven: _oven(16, shelves: 3));
      expect(p.ovenLoads, 2); // 48 per load
      expect(p.ovenMinutes, 24);
    });

    test('turnaround between loads is counted', () {
      final p = planItem(_cookies(), 96, oven: _oven(16, turnaround: 3));
      expect(p.ovenMinutes, 90); // 6 x (12 + 3)
    });

    test('prep is per mix, not per unit', () {
      final p = planItem(_cookies(), 48, mixer: _mixer(1000), oven: _oven(48));
      expect(p.totalMixes, 6); // 2 batches x 3 mixes
      expect(p.prepMinutes, 120); // 6 x 20
    });

    test('a recipe with no bake time says the schedule is a guess', () {
      final noBake = _cookies()..cook = null;
      final p = planItem(noBake, 24, oven: _oven(24));
      expect(p.ovenMinutes, 0);
      expect(p.notes.join(), contains('guess'));
    });

    test('a recipe with no yield is one batch, and says so', () {
      final vague = Recipe(id: 'v', name: 'Mystery', cook: 30);
      final p = planItem(vague, 10);
      expect(p.batches, 1);
      expect(p.notes.join(), contains("doesn't say what one batch makes"));
    });
  });

  group('the whole day', () {
    ProductionPlan plan() => ProductionPlan(
          id: 'p1',
          name: 'Saturday market',
          date: '2026-08-08',
          readyBy: '07:00',
          items: [
            ProductionItem(recipeId: 'ck', needed: 96),
            ProductionItem(recipeId: 'ca', needed: 24, byServing: true),
          ],
        );

    Recipe? lookup(String id) =>
        id == 'ck' ? _cookies() : (id == 'ca' ? _cake() : null);

    test('adds up oven and prep across everything', () {
      final d = planDay(plan(), lookup, oven: _oven(16));
      // cookies: 4 batches, 96 at 16 a load = 6 loads x 12 = 72 oven,
      //          4 x 20 = 80 prep
      // cake: 24 servings / 12 = 2 cakes = 2 batches; 2 fit a shelf so
      //       1 load x 60 = 60 oven, 2 x 30 = 60 prep
      expect(d.ovenMinutes, 132);
      expect(d.prepMinutes, 140);
      expect(d.totalMinutes, 272);
      expect(d.totalBatches, 6);
      expect(d.totalLoads, 7);
    });

    test('a deleted recipe is skipped, not fatal', () {
      final p = plan()..items.add(ProductionItem(recipeId: 'gone', needed: 5));
      expect(planDay(p, lookup).items.length, 2);
    });

    test('works backwards to a start time', () {
      final d = planDay(plan(), lookup, oven: _oven(16));
      // 272 minutes before 07:00 is 02:28 the same morning.
      expect(startTime(plan(), d), '02:28');
    });

    test('a long day starts the night before, and says which night', () {
      final p = plan()
        ..readyBy = '06:00'
        ..items = [ProductionItem(recipeId: 'ck', needed: 480)];
      // 20 batches: 480 cookies at 16 a load = 30 loads x 12 = 360 min oven,
      // plus 20 x 20 = 400 prep. 760 min before 06:00 is 17:20 yesterday.
      final d = planDay(p, lookup, oven: _oven(16));
      expect(d.totalMinutes, 760);
      expect(startTime(p, d), '17:20 the day before');
    });

    test('a broken ready-by time is admitted, not guessed at', () {
      final p = plan()..readyBy = 'whenever';
      expect(startTime(p, planDay(p, lookup)), '—');
    });
  });

  group('saying it plainly', () {
    Recipe? lookup(String id) => id == 'ck' ? _cookies() : null;

    test('the start time splits into a clock and a note', () {
      final p = ProductionPlan(
          id: 'p1',
          readyBy: '06:00',
          items: [ProductionItem(recipeId: 'ck', needed: 480)]);
      final parts = startParts(p, planDay(p, lookup, oven: _oven(16)));
      expect(parts.time, '17:20');
      expect(parts.note, 'the day before');
    });

    test('a same-day start has no note to make', () {
      final p = ProductionPlan(
          id: 'p1',
          readyBy: '12:00',
          items: [ProductionItem(recipeId: 'ck', needed: 24)]);
      final parts = startParts(p, planDay(p, lookup, oven: _oven(16)));
      expect(parts.note, '');
    });

    test('a day that will not fit in a day says so', () {
      // 480 cookies is 12 h 40 min — a long day, but a real one.
      final ok = ProductionPlan(
          id: 'p1', items: [ProductionItem(recipeId: 'ck', needed: 480)]);
      expect(planDay(ok, lookup, oven: _oven(16)).totalMinutes, 760);
      expect(overloadWarning(planDay(ok, lookup, oven: _oven(16))), isNull);

      // 960 is 25 h 20 min, which is not a day at all.
      final huge = ProductionPlan(
          id: 'p2', items: [ProductionItem(recipeId: 'ck', needed: 960)]);
      final warning =
          overloadWarning(planDay(huge, lookup, oven: _oven(16)));
      expect(warning, isNotNull);
      expect(warning, contains('25 h 20 min'));
    });

    test('units read as units: 1 cake, 5 cakes, 2 loaves', () {
      final cake = Recipe(id: 'x', yieldUnit: 'cake');
      expect(cake.unitWord(1), 'cake');
      expect(cake.unitWord(5), 'cakes');
      final loaves = Recipe(id: 'x', yieldUnit: 'loaves');
      expect(loaves.unitWord(1), 'loaf');
      expect(loaves.unitWord(2), 'loaves');
      final batch = Recipe(id: 'x', yieldUnit: 'batch');
      expect(batch.unitWord(3), 'batches');
      final pastry = Recipe(id: 'x', yieldUnit: 'pastry');
      expect(pastry.unitWord(6), 'pastries');
      final none = Recipe(id: 'x');
      expect(none.unitWord(4), 'units');
    });
  });

  group('reading the clock', () {
    test('parses and rejects', () {
      expect(parseClock('07:00'), 420);
      expect(parseClock('23:59'), 1439);
      expect(parseClock('7:05'), 425);
      expect(parseClock('24:00'), isNull);
      expect(parseClock('07:60'), isNull);
      expect(parseClock('seven'), isNull);
    });

    test('formats across midnight in both directions', () {
      expect(formatClock(420), '07:00');
      expect(formatClock(-40), '23:20 the day before');
      expect(formatClock(-24 * 60 - 40), '23:20, 2 days before');
      expect(formatClock(25 * 60), '01:00 the next day');
    });

    test('durations read like a schedule', () {
      expect(formatDuration(45), '45 min');
      expect(formatDuration(60), '1 h');
      expect(formatDuration(200), '3 h 20 min');
      expect(formatDuration(0), '0 min');
    });
  });

  group('the end of the chain', () {
    Recipe? lookup(String id) => id == 'ck' ? _cookies() : null;

    test('ingredients are scaled by the batches actually mixed', () {
      final p = ProductionPlan(
          id: 'p1', items: [ProductionItem(recipeId: 'ck', needed: 96)]);
      final day = planDay(p, lookup);
      final list = shoppingFor(day, (_) => 'Pantry');
      final texts = list['Pantry']!.map((e) => e.text).toList();
      expect(texts, contains('4 kg flour')); // 4 batches
      expect(texts, contains('2400 g butter'));
      expect(list['Pantry']!.first.from, 'Chocolate chip cookies');
    });

    test('cost is the batch cost times the batches', () {
      final book = [
        PriceItem(id: 'p1', name: 'flour', unit: 'kg', price: 2),
        PriceItem(id: 'p2', name: 'butter', unit: 'kg', price: 10),
        PriceItem(id: 'p3', name: 'sugar', unit: 'kg', price: 4),
        PriceItem(id: 'p4', name: 'chocolate', unit: 'kg', price: 12),
      ];
      final p = ProductionPlan(
          id: 'p1', items: [ProductionItem(recipeId: 'ck', needed: 96)]);
      final day = planDay(p, lookup);
      // one batch: 2 + 6 + 2 + 3.6 = 13.60; four batches = 54.40
      expect(costFor(day, book), closeTo(54.40, 1e-9));
    });

    test('nothing priced gives null rather than a confident zero', () {
      final p = ProductionPlan(
          id: 'p1', items: [ProductionItem(recipeId: 'ck', needed: 24)]);
      expect(costFor(planDay(p, lookup), const []), isNull);
    });
  });

  test('a plan round-trips through json', () {
    final p = ProductionPlan(
      id: 'p1',
      name: 'Saturday market',
      date: '2026-08-08',
      readyBy: '06:30',
      mixerId: 'm1',
      ovenId: 'o1',
      items: [
        ProductionItem(recipeId: 'ck', needed: 300),
        ProductionItem(recipeId: 'ca', needed: 60, byServing: true),
      ],
    );
    final back = ProductionPlan.fromJson(p.toJson());
    expect(back.readyBy, '06:30');
    expect(back.mixerId, 'm1');
    expect(back.items.length, 2);
    expect(back.items[1].byServing, isTrue);
    expect(back.items[1].needed, 60);
  });

  test('equipment round-trips, and an oven load is shelves x per shelf', () {
    final o = Equipment.fromJson(_oven(16, shelves: 3, turnaround: 5).toJson());
    expect(o.isOven, isTrue);
    expect(o.unitsPerLoad, 48);
    expect(o.turnaroundMinutes, 5);
    final m = Equipment.fromJson(_mixer(7000).toJson());
    expect(m.isMixer, isTrue);
    expect(m.batchCapacityGrams, 7000);
    // A mixer with no shelves set still reports a sane load of zero.
    expect(m.unitsPerLoad, 0);
  });
}
