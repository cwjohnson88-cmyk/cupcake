// Matching a recipe against the substitution library, and rewriting the lines
// it would change.
//
// Nothing here touches a saved recipe. It produces PROPOSALS — this line, that
// swap, here's what it would say afterwards — and the baker decides. Baking is
// chemistry: a swap that's fine in a muffin can ruin a laminated dough, and an
// app that quietly rewrote someone's formula would deserve to be uninstalled.
import 'costing.dart' show ingredientName;
import 'models.dart';
import 'quantity.dart';

/// One proposed change: this ingredient, this swap, this is the line you'd get.
class Proposal {
  final Ingredient ingredient;
  final Swap swap;

  /// The rewritten line, amount already adjusted by the swap's ratio.
  final String newText;

  /// The rewritten weight, or null if the ingredient had none.
  final double? newGrams;

  /// Ticked by default; the review screen lets the baker drop any of them.
  bool accepted;

  Proposal(this.ingredient, this.swap, this.newText, this.newGrams,
      {this.accepted = true});
}

Set<String> _words(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'\([^)]*\)'), ' ')
    .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .toSet();

/// Does [swap] apply to this ingredient line?
///
/// Every word of the swap's "from" has to appear in the line, which is why
/// "2 cups all-purpose flour, sifted" matches "all purpose flour" but plain
/// "bread flour" doesn't. Word sets rather than substrings, so hyphens,
/// ordering and trailing descriptors don't decide the answer.
bool swapMatches(Swap swap, String line) {
  final from = _words(swap.from);
  if (from.isEmpty) return false;
  final words = _words(line);
  if (!from.every(words.contains)) return false;
  // "butter" is in "peanut butter", and proposing a vegan block for it would
  // be nonsense. Each swap says what it must stay away from.
  for (final e in swap.except) {
    final ex = _words(e);
    if (ex.isNotEmpty && ex.every(words.contains)) return false;
  }
  return true;
}

/// The line as it would read after the swap: the amount scaled by the ratio,
/// and the ingredient's name replaced.
///
/// The leading quantity is kept — a swap changes what you use, not how the
/// baker writes it — and only the name is rewritten.
String rewriteLine(String line, Swap swap) {
  final scaled = swap.ratio == 1 ? line : scaleIngredient(line, swap.ratio);
  final to = swap.to.trim();
  if (to.isEmpty) return scaled;

  final name = ingredientName(scaled);
  if (name.isEmpty) return scaled;
  final nameAt = scaled.toLowerCase().indexOf(name.toLowerCase());
  if (nameAt < 0) return scaled;

  // Everything from the start of the ingredient's name up to the last word the
  // swap matched is what gets replaced. Two things fall out of that, both of
  // them what a baker would do by hand:
  //
  //   "1 cup whole milk"                -> "1 cup unsweetened oat milk"
  //     "whole" described the MILK, so it goes with it. Leaving it behind
  //     produced "whole unsweetened oat milk".
  //   "2 cups all-purpose flour, sifted" -> "2 cups <blend>, sifted"
  //     "sifted" is an instruction about what YOU do, so it stays.
  var end = -1;
  for (final w in _words(swap.from)) {
    for (final m
        in RegExp('\\b${RegExp.escape(w)}\\b', caseSensitive: false)
            .allMatches(name)) {
      if (m.end > end) end = m.end;
    }
  }
  if (end < 0) return scaled; // matched on words the name doesn't hold

  final tail = name.substring(end);
  return scaled.substring(0, nameAt) + to + tail;
}

/// Every change the library would make to [recipe] for [diet].
///
/// One swap per ingredient — the first that matches wins, so a library with
/// both "butter → oil" and "butter → vegan block" doesn't apply them in
/// sequence and end up somewhere neither swap intended.
List<Proposal> proposalsFor(
    Recipe recipe, String diet, List<Swap> library) {
  final relevant = library
      .where((s) => s.diets.any((d) => d.toLowerCase() == diet.toLowerCase()))
      .toList();
  final out = <Proposal>[];
  for (final g in recipe.groups) {
    for (final i in g.items) {
      if (i.text.trim().isEmpty) continue;
      for (final s in relevant) {
        if (!swapMatches(s, i.text)) continue;
        out.add(Proposal(
          i,
          s,
          rewriteLine(i.text, s),
          i.grams == null ? null : i.grams! * s.ratio,
        ));
        break;
      }
    }
  }
  return out;
}

/// Which diets the library could actually do something about for this recipe —
/// so the app offers "Gluten-free" only when it has a swap that would fire.
List<String> availableDiets(Recipe recipe, List<Swap> library) {
  final diets = <String>{};
  for (final s in library) {
    for (final d in s.diets) {
      if (diets.contains(d)) continue;
      if (recipe.groups
          .expand((g) => g.items)
          .any((i) => swapMatches(s, i.text))) {
        diets.add(d);
      }
    }
  }
  final out = diets.toList();
  // Known diets first, in the order the app lists them; anything the user
  // invented follows, alphabetically.
  out.sort((a, b) {
    final ia = Swap.knownDiets.indexOf(a), ib = Swap.knownDiets.indexOf(b);
    if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
    if (ia >= 0) return -1;
    if (ib >= 0) return 1;
    return a.compareTo(b);
  });
  return out;
}

/// Build the variant: a full copy of [recipe] with the accepted swaps applied,
/// linked back to what it came from.
///
/// The copy is a recipe in its own right so it can be baked, costed, scaled
/// and sold like any other — it just remembers its parent. Costing figures are
/// deliberately NOT carried over: a gluten-free blend doesn't cost what
/// all-purpose flour costs, and an inherited number would be a lie.
Recipe buildVariant(Recipe recipe, String variantName,
    List<Proposal> proposals, {required String newId}) {
  final v = recipe.copy()
    ..id = newId
    ..variantOf = recipe.variantOf.isEmpty ? recipe.id : recipe.variantOf
    ..variantName = variantName
    ..costPerServing = 0
    ..nutrition = {}
    ..photos = []
    ..menuPhotos = [];

  // Proposals hold ingredients from the ORIGINAL, so match up by position.
  final originals = recipe.groups.expand((g) => g.items).toList();
  final copies = v.groups.expand((g) => g.items).toList();
  for (final p in proposals.where((p) => p.accepted)) {
    final at = originals.indexOf(p.ingredient);
    if (at < 0 || at >= copies.length) continue;
    copies[at]
      ..text = p.newText
      ..grams = p.newGrams;
  }

  // The note is the part people forget — xanthan gum, an extra egg, a longer
  // bake — so it goes where they'll read it rather than into a tooltip.
  final notes = <String>[];
  for (final p in proposals.where((p) => p.accepted)) {
    if (p.swap.note.trim().isEmpty) continue;
    final line = '${p.swap.to.trim()}: ${p.swap.note.trim()}';
    if (!notes.contains(line)) notes.add(line);
  }
  if (notes.isNotEmpty) {
    v.notes = [if (v.notes.trim().isNotEmpty) v.notes.trim(), ...notes]
        .join('\n');
  }

  if (variantName.trim().isNotEmpty) {
    v.name = '${recipe.name} — ${variantName.trim()}';
  }
  if (!v.tags.any((t) => t.toLowerCase() == variantName.trim().toLowerCase()) &&
      variantName.trim().isNotEmpty) {
    v.tags = [...v.tags, variantName.trim()];
  }
  return v;
}

/// The library Cupcake ships with — the swaps a bakery reaches for most, with
/// the ratios and the warnings that make them work.
List<Swap> starterLibrary(String Function() nextId) => [
      Swap(
        id: nextId(),
        from: 'all-purpose flour',
        to: '1:1 gluten-free baking blend',
        diets: ['Gluten-free'],
        note: 'Add ¼ tsp xanthan gum per cup if the blend has none. Rest the '
            'batter 20 minutes so the starches hydrate.',
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'butter',
        to: 'vegan baking block',
        diets: ['Dairy-free', 'Vegan'],
        note: 'Use a firm block, not a soft spread — spreads carry more water '
            'and will slacken a dough.',
        except: [
          'peanut butter',
          'almond butter',
          'cashew butter',
          'cocoa butter',
          'apple butter',
          'shea butter',
        ],
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'milk',
        to: 'unsweetened oat milk',
        diets: ['Dairy-free', 'Vegan'],
        note: 'Oat browns well. Soy sets custards more firmly if you need it.',
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'buttermilk',
        to: 'oat milk with 1 tbsp lemon juice per cup',
        diets: ['Dairy-free', 'Vegan'],
        note: 'Let it sit 10 minutes to thicken before using.',
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'heavy cream',
        to: 'full-fat coconut cream',
        diets: ['Dairy-free', 'Vegan'],
        note: 'Chill overnight and use the solid part for whipping.',
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'egg',
        to: 'flax egg (1 tbsp ground flaxseed + 3 tbsp water)',
        diets: ['Vegan', 'Egg-free'],
        note: 'Binds, but does not lift. Above two eggs, add ¼ tsp baking '
            'powder per egg replaced.',
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'honey',
        to: 'maple syrup',
        diets: ['Vegan'],
        note: 'Slightly thinner — hold back a splash of the other liquid.',
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'almond flour',
        to: 'sunflower seed flour',
        diets: ['Nut-free'],
        note: 'Can turn green next to baking soda. Harmless, but add a '
            'teaspoon of lemon juice if the colour matters.',
        builtIn: true,
      ),
      Swap(
        id: nextId(),
        from: 'granulated sugar',
        to: 'granulated sugar',
        ratio: 0.75,
        diets: ['Lower sugar'],
        note: 'A quarter less is usually safe. Sugar is structure and moisture '
            'as well as sweetness, so expect a firmer, paler crumb.',
        builtIn: true,
      ),
    ];
