// The substitution engine: what matches, what it rewrites to, and — just as
// important — what it leaves alone. A swap that fires on the wrong line is
// worse than one that never fires, because the baker has to catch it.
import 'package:flutter_test/flutter_test.dart';
import 'package:tastebook/models.dart';
import 'package:tastebook/substitutions.dart';

var _n = 0;
String _id() => 'sw${++_n}';

Swap _gf() => Swap(
      id: _id(),
      from: 'all-purpose flour',
      to: '1:1 gluten-free baking blend',
      diets: ['Gluten-free'],
      note: 'Add xanthan gum.',
    );

Swap _butter() => Swap(
      id: _id(),
      from: 'butter',
      to: 'vegan baking block',
      diets: ['Dairy-free', 'Vegan'],
    );

Recipe _cake() => Recipe(
      id: 'c1',
      name: 'Sponge',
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
    );

void main() {
  group('matching', () {
    test('matches through punctuation, order and trailing words', () {
      expect(swapMatches(_gf(), '2 cups all-purpose flour, sifted'), isTrue);
      expect(swapMatches(_gf(), '250g all purpose flour'), isTrue);
      expect(swapMatches(_gf(), 'Flour, all purpose — 250 g'), isTrue);
    });

    test('does not match a different flour', () {
      expect(swapMatches(_gf(), '500 g bread flour'), isFalse);
      expect(swapMatches(_gf(), '100 g almond flour'), isFalse);
    });

    test('a one-word swap still needs that word', () {
      expect(swapMatches(_butter(), '225 g butter, softened'), isTrue);
      expect(swapMatches(_butter(), '450 g unsalted butter'), isTrue);
      expect(swapMatches(_butter(), '2 tbsp buttermilk'), isFalse);
    });

    test('exceptions keep a swap off the compounds it would ruin', () {
      final b = _butter()..except = ['peanut butter', 'cocoa butter'];
      expect(swapMatches(b, '1 cup peanut butter'), isFalse);
      expect(swapMatches(b, '30 g cocoa butter, melted'), isFalse);
      expect(swapMatches(b, '225 g butter'), isTrue); // still fires normally
    });

    test('the shipped butter swap leaves nut butters alone', () {
      var n = 0;
      final butter = starterLibrary(() => 's${++n}')
          .firstWhere((s) => s.from == 'butter');
      expect(swapMatches(butter, '1 cup peanut butter'), isFalse);
      expect(swapMatches(butter, '100 g almond butter'), isFalse);
      expect(swapMatches(butter, '225 g butter, softened'), isTrue);
    });

    test('an empty swap matches nothing', () {
      expect(swapMatches(Swap(id: 'x'), 'anything at all'), isFalse);
    });
  });

  group('rewriting', () {
    test('keeps the amount and replaces the name', () {
      expect(rewriteLine('2 cups all-purpose flour, sifted', _gf()),
          '2 cups 1:1 gluten-free baking blend, sifted');
    });

    test('rewrites when the wording differs from the swap', () {
      // "all purpose" (no hyphen) matched by words, so the name is rebuilt.
      expect(rewriteLine('250 g all purpose flour', _gf()),
          '250 g 1:1 gluten-free baking blend');
    });

    test('a ratio scales the amount', () {
      final less = Swap(
          id: _id(),
          from: 'granulated sugar',
          to: 'granulated sugar',
          ratio: 0.75,
          diets: ['Lower sugar']);
      expect(rewriteLine('1 cup granulated sugar', less),
          '¾ cup granulated sugar');
      // The app's own mixed-number style, no space before the fraction.
      expect(rewriteLine('2 cups granulated sugar', less),
          '1½ cups granulated sugar');
    });

    test('a line with no amount is still rewritten', () {
      expect(rewriteLine('butter', _butter()), 'vegan baking block');
    });

    test('a word describing the OLD ingredient goes with it', () {
      final milk = Swap(
          id: _id(),
          from: 'milk',
          to: 'unsweetened oat milk',
          diets: ['Dairy-free']);
      // "whole" described the milk — keeping it gives "whole oat milk".
      expect(rewriteLine('1 cup whole milk', milk),
          '1 cup unsweetened oat milk');
      expect(rewriteLine('250 ml full-fat milk', milk),
          '250 ml unsweetened oat milk');
    });

    test('an instruction to the baker stays put', () {
      expect(rewriteLine('225 g butter, softened', _butter()),
          '225 g vegan baking block, softened');
      expect(rewriteLine('2 cups all-purpose flour, plus more for dusting',
              _gf()),
          '2 cups 1:1 gluten-free baking blend, plus more for dusting');
    });
  });

  group('proposals', () {
    test('one per matching ingredient, with weights adjusted', () {
      final p = proposalsFor(_cake(), 'Gluten-free', [_gf(), _butter()]);
      expect(p.length, 1);
      expect(p.single.newText, '2 cups 1:1 gluten-free baking blend, sifted');
      expect(p.single.newGrams, 250); // ratio 1
    });

    test('a ratio moves the weight too', () {
      final less = Swap(
          id: _id(),
          from: 'granulated sugar',
          to: 'granulated sugar',
          ratio: 0.75,
          diets: ['Lower sugar']);
      final p = proposalsFor(_cake(), 'Lower sugar', [less]);
      expect(p.single.newGrams, 150); // 200 x 0.75
    });

    test('only swaps for the diet asked for', () {
      expect(proposalsFor(_cake(), 'Vegan', [_gf(), _butter()]).length, 1);
      expect(proposalsFor(_cake(), 'Nut-free', [_gf(), _butter()]), isEmpty);
    });

    test('the diet name is not case-sensitive', () {
      expect(proposalsFor(_cake(), 'gluten-free', [_gf()]).length, 1);
    });

    test('one swap per ingredient, not a chain', () {
      final oil = Swap(
          id: _id(),
          from: 'butter',
          to: 'sunflower oil',
          ratio: 0.8,
          diets: ['Vegan']);
      final p = proposalsFor(_cake(), 'Vegan', [_butter(), oil]);
      expect(p.length, 1);
      expect(p.single.newText, contains('vegan baking block')); // first wins
    });

    test('offers only the diets it could actually do something about', () {
      final nut = Swap(
          id: _id(),
          from: 'almond flour',
          to: 'sunflower seed flour',
          diets: ['Nut-free']);
      expect(availableDiets(_cake(), [_gf(), _butter(), nut]),
          ['Gluten-free', 'Dairy-free', 'Vegan']);
    });
  });

  group('building the variant', () {
    test('applies the accepted swaps and leaves the original alone', () {
      final original = _cake();
      final p = proposalsFor(original, 'Gluten-free', [_gf()]);
      final v = buildVariant(original, 'Gluten-free', p, newId: 'v1');

      expect(v.groups.first.items.first.text,
          '2 cups 1:1 gluten-free baking blend, sifted');
      expect(original.groups.first.items.first.text,
          '2 cups all-purpose flour, sifted');
      expect(v.groups.first.items[1].text, '225 g butter, softened'); // untouched
    });

    test('a declined proposal is not applied', () {
      final original = _cake();
      final p = proposalsFor(original, 'Gluten-free', [_gf()]);
      p.single.accepted = false;
      final v = buildVariant(original, 'Gluten-free', p, newId: 'v1');
      expect(v.groups.first.items.first.text, '2 cups all-purpose flour, sifted');
    });

    test('the swap note lands in the variant notes', () {
      final original = _cake();
      final v = buildVariant(original, 'Gluten-free',
          proposalsFor(original, 'Gluten-free', [_gf()]),
          newId: 'v1');
      expect(v.notes, contains('Add xanthan gum.'));
    });

    test('it is linked, named and tagged', () {
      final original = _cake();
      final v = buildVariant(original, 'Gluten-free',
          proposalsFor(original, 'Gluten-free', [_gf()]),
          newId: 'v1');
      expect(v.id, 'v1');
      expect(v.variantOf, 'c1');
      expect(v.variantName, 'Gluten-free');
      expect(v.name, 'Sponge — Gluten-free');
      expect(v.tags, contains('Gluten-free'));
    });

    test('a variant of a variant belongs to the original', () {
      final original = _cake();
      final gf = buildVariant(original, 'Gluten-free',
          proposalsFor(original, 'Gluten-free', [_gf()]),
          newId: 'v1');
      final both = buildVariant(
          gf, 'Vegan', proposalsFor(gf, 'Vegan', [_butter()]),
          newId: 'v2');
      expect(both.variantOf, 'c1'); // not 'v1'
    });

    test('costing and nutrition do not carry over', () {
      final original = _cake()
        ..costPerServing = 1.25
        ..nutrition = {'calories': 300};
      final v = buildVariant(original, 'Gluten-free',
          proposalsFor(original, 'Gluten-free', [_gf()]),
          newId: 'v1');
      expect(v.costPerServing, 0); // GF flour costs what GF flour costs
      expect(v.nutrition, isEmpty);
    });

    test('the yield and the formula survive the copy', () {
      final original = _cake();
      final v = buildVariant(original, 'Gluten-free',
          proposalsFor(original, 'Gluten-free', [_gf()]),
          newId: 'v1');
      expect(v.yieldCount, 1);
      expect(v.servesPerUnit, 12);
      expect(v.totalServings, 12);
      expect(v.groups.first.items.first.grams, 250);
    });
  });

  test('the starter library covers the diets it advertises', () {
    var n = 0;
    final lib = starterLibrary(() => 's${++n}');
    expect(lib, isNotEmpty);
    for (final d in Swap.knownDiets) {
      expect(lib.any((s) => s.diets.contains(d)), isTrue, reason: 'no swap for $d');
    }
    expect(lib.every((s) => s.builtIn), isTrue);
    expect(lib.map((s) => s.id).toSet().length, lib.length); // ids are unique
  });
}
