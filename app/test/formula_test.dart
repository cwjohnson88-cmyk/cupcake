// The baking maths, exercised against numbers worked out by hand.
//
// Yield, servings and cost are the three things a bakery cannot afford to have
// wrong, and all three fall out of pure functions — so they get tested here
// rather than by squinting at a screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:tastebook/bakers.dart';
import 'package:tastebook/costing.dart';
import 'package:tastebook/models.dart';

Recipe _sourdough() => Recipe(
      id: 't1',
      name: 'Country loaf',
      yieldCount: 2,
      yieldUnit: 'loaves',
      servesPerUnit: 14,
      groups: [
        IngredientGroup(items: [
          Ingredient('bread flour', const [], 800, true),
          Ingredient('whole wheat flour', const [], 200, true),
          Ingredient('water', const [], 750),
          Ingredient('salt', const [], 20),
          Ingredient('starter', const [], 200),
        ])
      ],
    );

void main() {
  group('yield vs servings', () {
    test('total servings is yield x servings-per-unit', () {
      expect(_sourdough().totalServings, 28); // 2 loaves x 14 slices
    });

    test('servings-per-unit defaults to one', () {
      final r = Recipe(id: 'x', yieldCount: 24, yieldUnit: 'cupcakes');
      expect(r.totalServings, 24);
      expect(r.yieldLabel, '24 cupcakes');
    });

    test('a recipe with no yield falls back to plain serves', () {
      final r = Recipe(id: 'x', serves: 8);
      expect(r.totalServings, 8);
      expect(r.yieldLabel, 'serves 8');
    });

    test('a recipe that says nothing says nothing', () {
      expect(Recipe(id: 'x').totalServings, isNull);
      expect(Recipe(id: 'x').yieldLabel, '');
    });

    test('yield wins over a stale serves', () {
      final r = Recipe(id: 'x', serves: 99, yieldCount: 1, servesPerUnit: 12);
      expect(r.totalServings, 12);
    });

    test('the label carries both axes when they differ', () {
      expect(_sourdough().yieldLabel, '2 loaves (28 servings)');
    });

    test('unit labels read as one of the thing', () {
      String u(String y) => Recipe(id: 'x', yieldUnit: y).unitLabel;
      expect(u('cupcakes'), 'cupcake');
      expect(u('loaves'), 'loaf');
      expect(u('pastries'), 'pastry');
      expect(u('batches'), 'batch');
      expect(u('cake'), 'cake');
      expect(u(''), 'unit');
    });
  });

  group("baker's percentages", () {
    final r = _sourdough();

    test('flour is the 100%', () {
      expect(flourWeight(r), 1000); // 800 + 200
      expect(totalWeight(r), 1970); // + 750 + 20 + 200
    });

    test('each ingredient is a percentage of the flour', () {
      final f = {for (final l in formula(r)) l.ingredient.text: l.pct};
      expect(f['bread flour'], closeTo(80, 1e-9));
      expect(f['whole wheat flour'], closeTo(20, 1e-9));
      expect(f['water'], closeTo(75, 1e-9));
      expect(f['salt'], closeTo(2, 1e-9));
      expect(f['starter'], closeTo(20, 1e-9));
    });

    test('flours sort first', () {
      final lines = formula(r);
      expect(lines[0].ingredient.text, 'bread flour');
      expect(lines[1].ingredient.text, 'whole wheat flour');
    });

    test('hydration counts water and the starter', () {
      // (750 + 200) / 1000
      expect(hydration(r), closeTo(95, 1e-9));
    });

    test('no flour flagged means no percentages, not a divide by zero', () {
      final cake = Recipe(id: 'c', groups: [
        IngredientGroup(items: [Ingredient('sugar', const [], 200)])
      ]);
      expect(flourWeight(cake), 0);
      expect(hydration(cake), isNull);
      expect(hasFormula(cake), isFalse);
      expect(formula(cake).single.pct, isNull);
    });

    test('an unweighed ingredient blocks the formula and is named', () {
      final r2 = _sourdough()
        ..groups.first.items.add(Ingredient('sesame seeds'));
      expect(hasFormula(r2), isFalse);
      expect(unweighed(r2).single.text, 'sesame seeds');
      expect(totalWeight(r2), 1970); // unweighed adds nothing
    });
  });

  group('scaling', () {
    test('scaling by a factor scales weights and the yield', () {
      final x3 = scaleByFactor(_sourdough(), 3, newId: 'n');
      expect(flourWeight(x3), 3000);
      expect(x3.yieldCount, 6);
      expect(x3.totalServings, 84);
    });

    test('the original is untouched', () {
      final r = _sourdough();
      scaleByFactor(r, 3, newId: 'n');
      expect(flourWeight(r), 1000);
      expect(r.yieldCount, 2);
    });

    test('scale to a sack of flour', () {
      final r = scaleToFlour(_sourdough(), 5000, newId: 'n')!;
      expect(flourWeight(r), 5000);
      expect(r.yieldCount, 10); // 5x
      // percentages are scale-invariant — that is the whole point
      final f = {for (final l in formula(r)) l.ingredient.text: l.pct};
      expect(f['water'], closeTo(75, 1e-9));
    });

    test('scale to a number of units', () {
      final r = scaleToYield(_sourdough(), 10, newId: 'n')!;
      expect(r.yieldCount, 10);
      expect(flourWeight(r), 5000);
    });

    test('scaling needs something to scale from', () {
      expect(scaleToFlour(Recipe(id: 'x'), 1000, newId: 'n'), isNull);
      expect(scaleToYield(Recipe(id: 'x'), 10, newId: 'n'), isNull);
      expect(batchesFor(Recipe(id: 'x'), 10), isNull);
    });

    test('whole batches, with the spares counted', () {
      final cookies = Recipe(id: 'c', yieldCount: 24, yieldUnit: 'cookies');
      final p = batchesFor(cookies, 300)!;
      expect(p.batches, 13); // 12 batches = 288, not enough
      expect(p.made, 312);
      expect(p.spare, 12);
    });

    test('an exact fit leaves no spares', () {
      final p = batchesFor(Recipe(id: 'c', yieldCount: 24), 48)!;
      expect(p.batches, 2);
      expect(p.spare, 0);
    });

    test('one short still costs a whole batch', () {
      final p = batchesFor(Recipe(id: 'c', yieldCount: 24), 25)!;
      expect(p.batches, 2);
      expect(p.spare, 23);
    });
  });

  group('cost, three ways', () {
    // A price book with round numbers so the arithmetic is checkable by eye.
    final book = [
      PriceItem(id: 'p1', name: 'flour', unit: 'kg', price: 2),
      PriceItem(id: 'p2', name: 'butter', unit: 'kg', price: 10),
      PriceItem(id: 'p3', name: 'sugar', unit: 'kg', price: 4),
    ];

    Recipe cake() => Recipe(
          id: 'k',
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
        );

    test('the batch is the sum of the lines', () {
      final rc = costRecipe(cake(), book);
      // 0.5kg x 2 + 0.25kg x 10 + 0.25kg x 4 = 1 + 2.5 + 1
      expect(rc.perBatch, closeTo(4.5, 1e-9));
      expect(rc.costed, 3);
      expect(rc.needsAttention, 0);
    });

    test('per unit is the batch divided by the yield', () {
      expect(costRecipe(cake(), book).perUnit, closeTo(2.25, 1e-9)); // 2 cakes
    });

    test('per serving is the batch divided by every portion', () {
      // 24 slices, not 2 cakes
      expect(costRecipe(cake(), book).perServing, closeTo(0.1875, 1e-9));
    });

    test('per unit and per serving agree when a unit IS a serving', () {
      final cupcakes = cake()
        ..yieldCount = 24
        ..yieldUnit = 'cupcakes'
        ..servesPerUnit = null;
      final rc = costRecipe(cupcakes, book);
      expect(rc.perUnit, closeTo(0.1875, 1e-9));
      expect(rc.perServing, closeTo(0.1875, 1e-9));
    });

    test('an unstated yield gives no per-unit figure rather than a wrong one', () {
      final rc = costRecipe(cake()..yieldCount = null, book);
      expect(rc.perBatch, closeTo(4.5, 1e-9));
      expect(rc.perUnit, isNull);
      expect(rc.perServing, isNull);
    });

    test('a plain serves count still gives a per-serving cost', () {
      final rc = costRecipe(
          cake()
            ..yieldCount = null
            ..serves = 9,
          book);
      expect(rc.perUnit, isNull);
      expect(rc.perServing, closeTo(0.5, 1e-9));
    });

    test('an unpriced ingredient is left out of the total and flagged', () {
      final r = cake()
        ..groups.first.items.add(Ingredient('2 g saffron'));
      final rc = costRecipe(r, book);
      expect(rc.perBatch, closeTo(4.5, 1e-9)); // unchanged
      expect(rc.needsAttention, 1);
    });
  });

  group('formatting', () {
    test('weights read the way a baker writes them', () {
      expect(fmtGrams(1000), '1,000');
      expect(fmtGrams(20000), '20,000'); // scaled up, still readable
      expect(fmtGrams(999), '999');
      expect(fmtGrams(2.5), '2.5');
      expect(fmtGrams(20), '20');
      expect(fmtGrams(99.94), '99.9');
      expect(fmtGrams(100.4), '100');
    });

    test('percentages keep one decimal, without a trailing zero', () {
      expect(fmtPct(75), '75%');
      expect(fmtPct(1.75), '1.8%');
      expect(fmtPct(66.666), '66.7%');
    });
  });

  test('json round-trips the new fields', () {
    final r = Recipe.fromJson(_sourdough().toJson());
    expect(r.yieldCount, 2);
    expect(r.yieldUnit, 'loaves');
    expect(r.servesPerUnit, 14);
    expect(r.totalServings, 28);
    final flour = r.groups.first.items.first;
    expect(flour.grams, 800);
    expect(flour.isFlour, isTrue);
  });

  test('a recipe saved before servesPerUnit existed still loads', () {
    final old = {
      'id': 'legacy',
      'name': 'Old cake',
      'serves': 8,
      'groups': [
        {
          'items': [
            {'t': '2 cups flour'}
          ]
        }
      ],
    };
    final r = Recipe.fromJson(old);
    expect(r.servesPerUnit, isNull);
    expect(r.yieldCount, isNull);
    expect(r.totalServings, 8);
    expect(r.groups.first.items.first.grams, isNull);
  });
}
