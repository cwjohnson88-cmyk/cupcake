// Baker's percentages and batch scaling.
//
// A bakery formula is expressed against flour: the flour in a recipe is 100%,
// and every other ingredient is a percentage of that flour weight. Two loaves
// and two hundred loaves are the same formula at different scales, which is
// why bakers write it this way and why costing per unit falls out of it.
//
// Everything here is pure arithmetic on grams, so it is testable without a
// widget tree and safe to call from a build method.
import 'models.dart';

/// A weight the way a baker writes it: whole grams once you're past 100 (nobody
/// weighs 4523.7g of flour), one decimal below that for the yeast and salt.
///
/// Thousands are grouped, because scaling a formula up is exactly when the
/// numbers get long — "20,000 g" is read at a glance and "20000 g" is counted.
/// Grams throughout rather than switching to kilos, so the figures stay
/// comparable with the scale a baker is actually standing at.
String fmtGrams(double g) {
  if (!g.isFinite) return '—';
  if (g.abs() >= 100) return _group(g.round().toString());
  final s = g.toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// Thousands separators, right to left.
String _group(String whole) {
  final neg = whole.startsWith('-');
  final digits = neg ? whole.substring(1) : whole;
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
    b.write(digits[i]);
  }
  return '${neg ? '-' : ''}$b';
}

/// A baker's percentage as written on a formula sheet — one decimal, and no
/// trailing ".0" on the round numbers.
String fmtPct(double p) {
  if (!p.isFinite) return '—';
  final s = p.toStringAsFixed(1);
  return '${s.endsWith('.0') ? s.substring(0, s.length - 2) : s}%';
}

/// Total flour weight in a recipe, in grams. This is the 100%.
///
/// Returns 0 if nothing is flagged as flour or no weights are recorded — in
/// which case percentages are meaningless and callers should say so rather
/// than divide.
double flourWeight(Recipe r) {
  var total = 0.0;
  for (final g in r.groups) {
    for (final i in g.items) {
      if (i.isFlour && i.grams != null) total += i.grams!;
    }
  }
  return total;
}

/// Total weight of everything, in grams — the dough or batter weight.
double totalWeight(Recipe r) {
  var total = 0.0;
  for (final g in r.groups) {
    for (final i in g.items) {
      total += i.grams ?? 0;
    }
  }
  return total;
}

/// Can this recipe carry baker's percentages? It needs at least one flour
/// with a weight, and every ingredient weighed.
bool hasFormula(Recipe r) {
  if (flourWeight(r) <= 0) return false;
  return r.groups.every((g) => g.items.every((i) => i.grams != null));
}

/// Ingredients missing a weight — what the user has to fill in before the
/// formula works. Named so the UI can ask for exactly what it needs.
List<Ingredient> unweighed(Recipe r) => [
      for (final g in r.groups)
        for (final i in g.items)
          if (i.grams == null) i
    ];

/// This ingredient's baker's percentage, or null if it can't be computed.
double? bakersPct(Recipe r, Ingredient i) {
  final flour = flourWeight(r);
  if (flour <= 0 || i.grams == null) return null;
  return i.grams! / flour * 100;
}

/// Hydration: water and other liquids as a percentage of flour. The single
/// number a bread baker looks at first.
///
/// [liquidWords] decides what counts as liquid; it is deliberately a
/// parameter so a user's own ingredient names can be added without editing
/// this file.
double? hydration(Recipe r,
    {Set<String> liquidWords = const {
      'water', 'milk', 'buttermilk', 'cream', 'juice', 'beer', 'stout',
      'starter', 'levain', 'poolish', 'biga'
    }}) {
  final flour = flourWeight(r);
  if (flour <= 0) return null;
  var liquid = 0.0;
  for (final g in r.groups) {
    for (final i in g.items) {
      if (i.grams == null) continue;
      final t = i.text.toLowerCase();
      if (liquidWords.any(t.contains)) liquid += i.grams!;
    }
  }
  return liquid / flour * 100;
}

/// A recipe scaled by a plain multiplier — three batches, or half a batch.
///
/// Returns a copy; the original is untouched. Weights scale, the yield scales
/// with them, and the ingredient text is left alone because rewriting "2 cups
/// flour" from a gram figure would be a guess.
Recipe scaleByFactor(Recipe r, double factor, {required String newId}) {
  final out = r.copy()..id = newId;
  for (final g in out.groups) {
    for (final i in g.items) {
      if (i.grams != null) i.grams = i.grams! * factor;
    }
  }
  if (out.yieldCount != null) {
    out.yieldCount = (out.yieldCount! * factor).round();
  }
  return out;
}

/// Scale so the formula uses exactly [targetFlourGrams] of flour — the way a
/// baker actually works: "I have 5kg of flour, what does that make?"
///
/// Returns null when there is no flour weight to scale from.
Recipe? scaleToFlour(Recipe r, double targetFlourGrams,
    {required String newId}) {
  final flour = flourWeight(r);
  if (flour <= 0 || targetFlourGrams <= 0) return null;
  return scaleByFactor(r, targetFlourGrams / flour, newId: newId);
}

/// Scale to produce [targetUnits] of whatever the recipe yields — "I need 300
/// cookies". Returns null if the recipe has no yield recorded.
Recipe? scaleToYield(Recipe r, int targetUnits, {required String newId}) {
  final y = r.yieldCount;
  if (y == null || y <= 0 || targetUnits <= 0) return null;
  return scaleByFactor(r, targetUnits / y, newId: newId);
}

/// How many whole batches to cover [targetUnits], and how many spare units
/// that leaves. Bakeries mix in whole batches, so this is usually the honest
/// answer rather than a fractional scale.
({int batches, int made, int spare})? batchesFor(Recipe r, int targetUnits) {
  final y = r.yieldCount;
  if (y == null || y <= 0 || targetUnits <= 0) return null;
  final batches = (targetUnits / y).ceil();
  final made = batches * y;
  return (batches: batches, made: made, spare: made - targetUnits);
}

/// One line of a formula table, ready to render.
class FormulaLine {
  final Ingredient ingredient;
  final double? grams;
  final double? pct; // baker's percentage
  const FormulaLine(this.ingredient, this.grams, this.pct);
}

/// The recipe as a baker's formula: every ingredient with its weight and its
/// percentage of flour, flours first.
List<FormulaLine> formula(Recipe r) {
  final flour = flourWeight(r);
  final lines = <FormulaLine>[];
  for (final g in r.groups) {
    for (final i in g.items) {
      lines.add(FormulaLine(
        i,
        i.grams,
        (flour > 0 && i.grams != null) ? i.grams! / flour * 100 : null,
      ));
    }
  }
  lines.sort((a, b) {
    if (a.ingredient.isFlour != b.ingredient.isFlour) {
      return a.ingredient.isFlour ? -1 : 1;
    }
    return (b.pct ?? -1).compareTo(a.pct ?? -1);
  });
  return lines;
}
