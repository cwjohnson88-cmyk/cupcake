// Working a bake day backwards.
//
//   servings needed → units → batches to mix → mixes (the mixer's ceiling)
//   → oven loads (the oven's ceiling) → ingredients → cost → what time to start
//
// The two ceilings are separate and do not move together. A formula that
// scales to 12kg does not fit a 7-quart bowl, so it becomes several mixes no
// matter what the arithmetic says. And it is the OVEN, not the mixer, that
// decides what time you get up: four batches can honestly mean four mixes and
// six oven loads.
//
// Everything here is pure arithmetic over the models, so the numbers can be
// checked without a widget tree.
import 'bakers.dart';
import 'costing.dart';
import 'models.dart';
import 'quantity.dart';

/// One recipe's share of a bake day, fully worked out.
class ItemPlan {
  final Recipe recipe;

  /// What was asked for, in units of whatever the recipe yields.
  final int unitsNeeded;

  /// Whole batches to mix, and what they actually produce.
  final int batches;
  final int made;
  final int spare;

  /// Mixes per batch, forced by the mixer's capacity — 1 unless the batch is
  /// too heavy for the bowl.
  final int mixesPerBatch;

  /// Dough or batter weight of one batch, in grams (0 when unweighed).
  final double doughPerBatch;

  /// Oven loads for everything this recipe makes, and the minutes they take
  /// including turnaround between loads.
  final int ovenLoads;
  final int ovenMinutes;

  /// Hands-on time: prep is per batch, because you do it once per mix-up.
  final int prepMinutes;

  /// Why a number came out the way it did — shown rather than hidden, because
  /// "6 loads for 4 batches" looks like a bug until you know the oven only
  /// holds 12.
  final List<String> notes;

  const ItemPlan({
    required this.recipe,
    required this.unitsNeeded,
    required this.batches,
    required this.made,
    required this.spare,
    required this.mixesPerBatch,
    required this.doughPerBatch,
    required this.ovenLoads,
    required this.ovenMinutes,
    required this.prepMinutes,
    this.notes = const [],
  });

  int get totalMixes => batches * mixesPerBatch;
  int get totalMinutes => ovenMinutes + prepMinutes;
}

/// The whole day.
class DayPlan {
  final List<ItemPlan> items;

  /// Oven time is SEQUENTIAL — one oven, one load at a time — so it adds up.
  /// Prep adds too: this assumes one baker working through the list rather
  /// than a brigade, which is the conservative answer and the honest one for
  /// the person this is written for.
  final int ovenMinutes;
  final int prepMinutes;

  const DayPlan(this.items, this.ovenMinutes, this.prepMinutes);

  int get totalMinutes => ovenMinutes + prepMinutes;
  int get totalBatches => items.fold(0, (n, i) => n + i.batches);
  int get totalMixes => items.fold(0, (n, i) => n + i.totalMixes);
  int get totalLoads => items.fold(0, (n, i) => n + i.ovenLoads);
}

/// How many units are needed to cover [item] — converting from servings when
/// that's how the order was placed.
///
/// 60 servings of a cake that cuts into 12 is 5 cakes; a part-cake is no use
/// to anybody, so it rounds up.
int unitsNeededFor(ProductionItem item, Recipe r) {
  if (!item.byServing) return item.needed;
  final per = (r.servesPerUnit ?? 1) < 1 ? 1 : (r.servesPerUnit ?? 1);
  return (item.needed / per).ceil();
}

/// Plan one recipe: batches, mixes, loads and minutes.
ItemPlan planItem(Recipe r, int unitsNeeded, {Equipment? mixer, Equipment? oven}) {
  final notes = <String>[];

  // Batches. Without a yield we can't divide, so one batch is the honest
  // answer and the plan says why.
  final yieldPer = r.yieldCount ?? 0;
  int batches, made, spare;
  if (yieldPer > 0 && unitsNeeded > 0) {
    final b = batchesFor(r, unitsNeeded)!;
    batches = b.batches;
    made = b.made;
    spare = b.spare;
    if (spare > 0) {
      notes.add('$batches × $yieldPer makes $made — $spare spare');
    }
  } else {
    batches = unitsNeeded > 0 ? 1 : 0;
    made = 0;
    spare = 0;
    if (unitsNeeded > 0) {
      notes.add("This recipe doesn't say what one batch makes, so it's "
          'counted as a single batch');
    }
  }

  // The mixer's ceiling. A batch heavier than the bowl becomes several mixes;
  // the ingredients don't change, the number of times you stand at the machine
  // does.
  final dough = totalWeight(r);
  var mixesPerBatch = 1;
  if (mixer != null && mixer.batchCapacityGrams > 0 && dough > 0) {
    mixesPerBatch = (dough / mixer.batchCapacityGrams).ceil();
    if (mixesPerBatch > 1) {
      notes.add('One batch is ${fmtGrams(dough)} g and the '
          '${mixer.name.isEmpty ? "mixer" : mixer.name} takes '
          '${fmtGrams(mixer.batchCapacityGrams)} g — '
          '$mixesPerBatch mixes per batch');
    }
  }

  // The oven's ceiling. This is what sets the alarm clock.
  //
  // Capacity is a shared fact: the oven brings the shelves, the recipe brings
  // how many of ITS units fit on one. Sixteen cookies and two cakes occupy the
  // same shelf, so an oven that "holds 16" holds 16 cookies and 2 cakes.
  final totalUnits = made > 0 ? made : unitsNeeded;
  var loads = totalUnits > 0 ? 1 : 0;
  final shelves = (oven == null || oven.shelves < 1) ? 1 : oven.shelves;
  final onShelf = r.perShelf ?? oven?.unitsPerShelf ?? 0;
  final perLoad = onShelf > 0 ? onShelf * shelves : 0;
  if (perLoad > 0 && totalUnits > 0) {
    loads = (totalUnits / perLoad).ceil();
    if (loads > batches && batches > 0) {
      notes.add('$totalUnits ${totalUnits == 1 ? "unit" : "units"} at '
          '$perLoad per load — $loads oven loads for $batches '
          '${batches == 1 ? "batch" : "batches"}');
    }
  }
  final bake = r.cook ?? 0;
  final turnaround = oven?.turnaroundMinutes ?? 0;
  final ovenMinutes = loads * (bake + turnaround);
  if (bake == 0 && loads > 0) {
    notes.add('No bake time on this recipe, so the oven schedule is a guess');
  }

  return ItemPlan(
    recipe: r,
    unitsNeeded: unitsNeeded,
    batches: batches,
    made: made,
    spare: spare,
    mixesPerBatch: mixesPerBatch,
    doughPerBatch: dough,
    ovenLoads: loads,
    ovenMinutes: ovenMinutes,
    prepMinutes: (r.prep ?? 0) * batches * mixesPerBatch,
    notes: notes,
  );
}

/// Plan the whole day. [lookup] resolves a recipe id; items whose recipe has
/// been deleted are skipped rather than crashing the plan.
DayPlan planDay(ProductionPlan plan, Recipe? Function(String) lookup,
    {Equipment? mixer, Equipment? oven}) {
  final items = <ItemPlan>[];
  for (final it in plan.items) {
    final r = lookup(it.recipeId);
    if (r == null) continue;
    items.add(planItem(r, unitsNeededFor(it, r), mixer: mixer, oven: oven));
  }
  return DayPlan(
    items,
    items.fold(0, (n, i) => n + i.ovenMinutes),
    items.fold(0, (n, i) => n + i.prepMinutes),
  );
}

/// Minutes since midnight for "HH:mm", or null if it isn't a time.
int? parseClock(String hhmm) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hhmm.trim());
  if (m == null) return null;
  final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
  if (h > 23 || min > 59) return null;
  return h * 60 + min;
}

/// "05:30", and "22:15 the day before" when the work starts before midnight —
/// which for a bakery it very often does, and a bare "22:15" would be read as
/// tonight.
String formatClock(int minutes) {
  var m = minutes;
  var dayShift = 0;
  while (m < 0) {
    m += 24 * 60;
    dayShift--;
  }
  while (m >= 24 * 60) {
    m -= 24 * 60;
    dayShift++;
  }
  final s = '${(m ~/ 60).toString().padLeft(2, '0')}:'
      '${(m % 60).toString().padLeft(2, '0')}';
  if (dayShift == 0) return s;
  if (dayShift == -1) return '$s the day before';
  if (dayShift < -1) return '$s, ${-dayShift} days before';
  return '$s the next day';
}

/// What time to start, given when it all has to be ready.
String startTime(ProductionPlan plan, DayPlan day) {
  final ready = parseClock(plan.readyBy);
  if (ready == null) return '—';
  return formatClock(ready - day.totalMinutes);
}

/// The same answer split in two, so a screen can show "05:30" large and
/// "the day before" quietly underneath instead of wrapping one long phrase.
({String time, String note}) startParts(ProductionPlan plan, DayPlan day) {
  final full = startTime(plan, day);
  final at = full.indexOf(' ');
  if (at < 0) return (time: full, note: '');
  return (time: full.substring(0, at), note: full.substring(at + 1));
}

/// A day this long doesn't fit in a day. Said out loud, because the schedule
/// above it will otherwise look like a plan rather than a warning.
///
/// 14 hours is the line: a long but real bakery shift. Past that, the honest
/// advice is to split the work or get help.
String? overloadWarning(DayPlan day) {
  if (day.totalMinutes <= 14 * 60) return null;
  return "That's ${formatDuration(day.totalMinutes)} of work for one person. "
      'Split it across two days, start something the night before, or put '
      'someone else on the mixer.';
}

/// "3 h 20 min", the way a schedule reads.
String formatDuration(int minutes) {
  if (minutes <= 0) return '0 min';
  final h = minutes ~/ 60, m = minutes % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '$h h';
  return '$h h $m min';
}

/// Everything the day needs, scaled by the batches actually being mixed and
/// grouped the way you walk a store.
///
/// This is the end of the chain: a number of servings at one end, a shopping
/// list at the other.
Map<String, List<({String text, String from})>> shoppingFor(
    DayPlan day, String Function(String) aisleFor) {
  final map = <String, List<({String text, String from})>>{};
  for (final item in day.items) {
    if (item.batches <= 0) continue;
    for (final i in item.recipe.groups.expand((g) => g.items)) {
      if (i.text.trim().isEmpty) continue;
      map.putIfAbsent(aisleFor(i.text), () => []).add((
        text: scaleIngredient(i.text, item.batches.toDouble()),
        from: item.recipe.name.isEmpty ? 'A recipe' : item.recipe.name,
      ));
    }
  }
  return map;
}

/// What the day's ingredients cost, using the price book. Null when nothing
/// could be priced — better than a confident zero.
double? costFor(DayPlan day, List<PriceItem> book) {
  var total = 0.0;
  var any = false;
  for (final item in day.items) {
    if (item.batches <= 0) continue;
    final rc = costRecipe(item.recipe, book);
    if (rc.costed == 0) continue;
    any = true;
    total += rc.perBatch * item.batches;
  }
  return any ? total : null;
}
