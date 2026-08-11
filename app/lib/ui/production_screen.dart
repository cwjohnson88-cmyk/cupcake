import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../brand.dart';
import '../format.dart';
import '../models.dart';
import '../production.dart';
import '../store.dart';
import 'equipment_screen.dart';
import 'recipe_picker.dart';
import 'widgets.dart';

/// Bake days. Each one answers the question the whole app is built around:
/// I need this much of these things by this time — what do I do, and when do
/// I have to start?
class ProductionScreen extends StatelessWidget {
  /// True when shown as a tab inside the Planner, which already has an app
  /// bar — a second one stacked under it just eats the screen.
  final bool embedded;
  const ProductionScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
              centerTitle: false,
              title: const Text('Bake days',
                  style:
                      TextStyle(fontFamily: Brand.displayFace, fontSize: 22)),
              actions: [_kitchenButton(context)],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Brand.leafFill,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New bake day'),
        onPressed: () {
          final p = store.newProductionPlan();
          store.saveProductionPlan(p);
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ProductionDetailScreen(p.id)));
        },
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final plans = store.productionByDate;
          if (plans.isEmpty) return _empty();
          return ListView(
            padding: const EdgeInsets.only(bottom: 96, top: 6),
            children: [
              if (embedded)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const EquipmentScreen())),
                    icon: const Icon(Icons.local_fire_department_outlined,
                        size: 18),
                    label: const Text('Your kitchen'),
                    style: TextButton.styleFrom(foregroundColor: Brand.leaf),
                  ),
                ),
              for (final p in plans) _tile(context, p),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, ProductionPlan p) {
    final day = planDay(p, store.byId,
        mixer: store.equipmentById(p.mixerId),
        oven: store.equipmentById(p.ovenId));
    final n = p.items.length;
    return ListTile(
      title: Text(p.name.isEmpty ? 'Bake day' : p.name,
          style: TextStyle(
              fontFamily: Brand.displayFace, fontSize: 17, color: Brand.ink)),
      subtitle: Text(
        '${prettyDate(p.date)}  ·  $n ${n == 1 ? "thing" : "things"} to bake'
        '${day.totalMinutes > 0 ? "  ·  start ${startTime(p, day)}" : ""}',
        style: TextStyle(color: Brand.muted, fontSize: 12.5),
      ),
      trailing: Icon(Icons.chevron_right, color: Brand.muted),
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProductionDetailScreen(p.id))),
    );
  }

  Widget _kitchenButton(BuildContext context) => IconButton(
        tooltip: 'Your kitchen',
        icon: Icon(Icons.local_fire_department_outlined, color: Brand.leaf),
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const EquipmentScreen())),
      );

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.schedule, size: 52, color: Brand.muted),
            const SizedBox(height: 14),
            Text('No bake days yet',
                style: TextStyle(
                    fontFamily: Brand.displayFace,
                    fontSize: 20,
                    color: Brand.ink)),
            const SizedBox(height: 8),
            Text(
              'Say what you need and when it has to be ready, and Cupcake '
              'works backwards: batches to mix, loads to bake, what it costs, '
              'and what time to start.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.muted, height: 1.5),
            ),
          ]),
        ),
      );
}

/// One bake day, worked out.
class ProductionDetailScreen extends StatelessWidget {
  final String planId;
  const ProductionDetailScreen(this.planId, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = store.productionById(planId);
        if (p == null) return const Scaffold(body: SizedBox.shrink());
        final mixer = store.equipmentById(p.mixerId);
        final oven = store.equipmentById(p.ovenId);
        final day = planDay(p, store.byId, mixer: mixer, oven: oven);
        return Scaffold(
          appBar: AppBar(
            centerTitle: false,
            title: Text(p.name.isEmpty ? 'Bake day' : p.name,
                style: const TextStyle(
                    fontFamily: Brand.displayFace, fontSize: 20)),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'edit') {
                    await editPlanSheet(context, p.copy());
                  } else if (v == 'shop') {
                    _addToShopping(context, day);
                  } else if (v == 'delete') {
                    store.deleteProductionPlan(p.id);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit the day')),
                  PopupMenuItem(
                      value: 'shop', child: Text('Add to shopping list')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: Brand.leafFill,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add something'),
            onPressed: () => _addItem(context, p),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
            children: [
              _schedule(context, p, day),
              const SizedBox(height: 20),
              if (p.items.isEmpty)
                _nothingYet()
              else ...[
                const SectionLabel('What to make'),
                for (var i = 0; i < day.items.length; i++)
                  _itemCard(context, p, i, day.items[i]),
              ],
              const SizedBox(height: 18),
              _kitchenLine(context, p, mixer, oven),
            ],
          ),
        );
      },
    );
  }

  /// The headline: what time to start, and what the day is made of.
  Widget _schedule(BuildContext context, ProductionPlan p, DayPlan day) {
    final cost = costFor(day, store.priceBook);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: Brand.wash, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('READY BY ${p.readyBy}', style: Brand.eyebrow),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            // An empty day has no start time, and a lone em-dash set at 34pt
            // reads as a stray rule rather than as "nothing yet".
            child: day.totalMinutes > 0
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(startParts(p, day).time,
                          style: TextStyle(
                              fontFamily: Brand.displayFace,
                              fontSize: 34,
                              fontWeight: FontWeight.w600,
                              color: Brand.ink)),
                      Text(
                          startParts(p, day).note.isNotEmpty
                              ? 'start baking — ${startParts(p, day).note}'
                              : 'start baking',
                          style: TextStyle(color: Brand.muted, fontSize: 12)),
                    ])
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('Nothing to schedule yet',
                        style: TextStyle(
                            fontFamily: Brand.displayFace,
                            fontSize: 18,
                            color: Brand.muted)),
                  ),
          ),
          if (cost != null)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(money(cost, cents: true),
                  style: TextStyle(
                      fontFamily: Brand.displayFace,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Brand.ink)),
              Text('ingredients',
                  style: TextStyle(color: Brand.muted, fontSize: 12)),
            ]),
        ]),
        if (day.totalMinutes > 0) ...[
          const SizedBox(height: 12),
          Divider(color: Brand.rule, height: 1),
          const SizedBox(height: 10),
          Wrap(spacing: 18, runSpacing: 8, children: [
            _stat('${day.totalBatches}',
                day.totalBatches == 1 ? 'batch' : 'batches'),
            if (day.totalMixes != day.totalBatches)
              _stat('${day.totalMixes}',
                  day.totalMixes == 1 ? 'mix' : 'mixes'),
            _stat('${day.totalLoads}',
                day.totalLoads == 1 ? 'oven load' : 'oven loads'),
            _stat(formatDuration(day.ovenMinutes), 'in the oven'),
            _stat(formatDuration(day.prepMinutes), 'hands on'),
          ]),
          const SizedBox(height: 10),
          Text(
            'Counted as one baker working through the list with one oven — '
            'so it’s the safe end of the estimate.',
            style: TextStyle(color: Brand.muted, fontSize: 11.5, height: 1.4),
          ),
          if (overloadWarning(day) != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: Brand.chili),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(overloadWarning(day)!,
                      style: TextStyle(
                          color: Brand.chili, fontSize: 12, height: 1.4)),
                ),
              ]),
            ),
        ],
      ]),
    );
  }

  Widget _stat(String value, String label) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: TextStyle(
                  fontFamily: Brand.displayFace,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Brand.ink)),
          Text(label, style: TextStyle(color: Brand.muted, fontSize: 11)),
        ],
      );

  Widget _itemCard(
      BuildContext context, ProductionPlan p, int index, ItemPlan plan) {
    final item = p.items[index];
    final r = plan.recipe;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _editItem(context, p, index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(r.name.isEmpty ? 'Untitled' : r.name,
                    style: TextStyle(
                        fontFamily: Brand.displayFace,
                        fontSize: 17,
                        color: Brand.ink)),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close, size: 18, color: Brand.muted),
                onPressed: () {
                  p.items.removeAt(index);
                  store.saveProductionPlan(p);
                },
              ),
            ]),
            Text(
              item.byServing
                  ? '${item.needed} servings → ${plan.unitsNeeded} '
                      '${r.unitWord(plan.unitsNeeded)}'
                  : '${plan.unitsNeeded} ${r.unitWord(plan.unitsNeeded)} needed',
              style: TextStyle(color: Brand.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 8),
            // The chain, left to right, in the order a baker does it.
            Wrap(spacing: 8, runSpacing: 6, children: [
              _chip('${plan.batches} ${plan.batches == 1 ? "batch" : "batches"}'),
              if (plan.totalMixes != plan.batches)
                _chip('${plan.totalMixes} mixes'),
              _chip('${plan.ovenLoads} ${plan.ovenLoads == 1 ? "load" : "loads"}'),
              _chip(formatDuration(plan.totalMinutes)),
            ]),
            for (final n in plan.notes)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(n,
                    style: TextStyle(
                        color: Brand.gold, fontSize: 12, height: 1.4)),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: Brand.wash, borderRadius: BorderRadius.circular(20)),
        child: Text(label,
            style: TextStyle(color: Brand.ink, fontSize: 12.5)),
      );

  Widget _nothingYet() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: Brand.wash, borderRadius: BorderRadius.circular(14)),
        child: Text(
          'Add what you need to bake and how much of it. You can say it in '
          'units — 300 cookies — or in servings, if what you know is how many '
          'people you’re feeding.',
          style: TextStyle(color: Brand.muted, height: 1.5, fontSize: 13),
        ),
      );

  Widget _kitchenLine(BuildContext context, ProductionPlan p, Equipment? mixer,
      Equipment? oven) {
    final bits = <String>[];
    if (mixer != null) bits.add(mixer.name.isEmpty ? 'your mixer' : mixer.name);
    if (oven != null) bits.add(oven.name.isEmpty ? 'your oven' : oven.name);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => editPlanSheet(context, p.copy()),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Icon(Icons.tune, size: 16, color: Brand.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              bits.isEmpty
                  ? 'No mixer or oven picked — tap to choose, or add them in '
                      'Your kitchen'
                  : 'Planned against ${bits.join(' and ')}',
              style: TextStyle(color: Brand.muted, fontSize: 12.5, height: 1.4),
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _addItem(BuildContext context, ProductionPlan p) async {
    final r = await RecipePicker.show(context, title: 'What are you baking?');
    if (r == null || !context.mounted) return;
    final item = ProductionItem(recipeId: r.id, needed: r.yieldCount ?? 1);
    p.items.add(item);
    store.saveProductionPlan(p);
    if (!context.mounted) return;
    await _editItem(context, p, p.items.length - 1);
  }

  Future<void> _editItem(
      BuildContext context, ProductionPlan p, int index) async {
    final r = store.byId(p.items[index].recipeId);
    if (r == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Brand.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _ItemSheet(p, index, r),
    );
  }

  void _addToShopping(BuildContext context, DayPlan day) {
    final byAisle = shoppingFor(day, store.aisleFor);
    var n = 0;
    for (final entry in byAisle.entries) {
      for (final line in entry.value) {
        n += store.addShopping([line.text], from: line.from);
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(n > 0
            ? 'Added $n ${n == 1 ? "item" : "items"} to the shopping list'
            : 'Everything is already on your shopping list')));
  }
}

/// How much of one thing is needed — in units, or in servings.
class _ItemSheet extends StatefulWidget {
  final ProductionPlan plan;
  final int index;
  final Recipe recipe;
  const _ItemSheet(this.plan, this.index, this.recipe);
  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late final _needed =
      TextEditingController(text: widget.plan.items[widget.index].needed.toString());
  late bool _byServing = widget.plan.items[widget.index].byServing;

  @override
  void dispose() {
    _needed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final unit = r.yieldUnit.trim().isEmpty ? 'units' : r.yieldUnit.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(r.name.isEmpty ? 'How many?' : r.name,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: Brand.displayFace, fontSize: 20, color: Brand.ink)),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text('In $unit')),
            const ButtonSegment(value: true, label: Text('In servings')),
          ],
          selected: {_byServing},
          onSelectionChanged: (s) => setState(() => _byServing = s.first),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _needed,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: _byServing ? 'Servings needed' : 'How many $unit',
            isDense: true,
            filled: true,
            fillColor: Brand.wash,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none),
          ),
        ),
        if (_byServing && (r.servesPerUnit ?? 1) > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'One ${r.unitLabel} gives ${r.servesPerUnit} servings.',
              style: TextStyle(color: Brand.muted, fontSize: 12.5),
            ),
          ),
        const SizedBox(height: 18),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Brand.leafFill,
              minimumSize: const Size.fromHeight(48)),
          onPressed: () {
            widget.plan.items[widget.index]
              ..needed = int.tryParse(_needed.text.trim()) ?? 0
              ..byServing = _byServing;
            store.saveProductionPlan(widget.plan);
            Navigator.pop(context);
          },
          child: const Text('Done'),
        ),
      ]),
    );
  }
}

/// The day itself: what it's called, when it is, when it has to be ready, and
/// which machines it's planned against.
Future<void> editPlanSheet(BuildContext context, ProductionPlan draft) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Brand.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _PlanSheet(draft),
    );

class _PlanSheet extends StatefulWidget {
  final ProductionPlan draft;
  const _PlanSheet(this.draft);
  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<_PlanSheet> {
  late final _name = TextEditingController(text: widget.draft.name);
  late String _date = widget.draft.date;
  late String _readyBy = widget.draft.readyBy;
  late String _mixerId = widget.draft.mixerId;
  late String _ovenId = widget.draft.ovenId;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('The bake day',
              style: TextStyle(
                  fontFamily: Brand.displayFace, fontSize: 20, color: Brand.ink)),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: 'What it’s for',
              hintText: 'Saturday market',
              isDense: true,
              filled: true,
              fillColor: Brand.wash,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.event, color: Brand.leaf),
            title: Text(_date.isEmpty ? 'Pick a date' : prettyDate(_date),
                style: TextStyle(color: Brand.ink)),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.tryParse(_date) ?? now,
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 3),
              );
              if (picked != null) {
                setState(() => _date = '${picked.year}-'
                    '${picked.month.toString().padLeft(2, '0')}-'
                    '${picked.day.toString().padLeft(2, '0')}');
              }
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.schedule, color: Brand.leaf),
            title: Text('Ready by $_readyBy',
                style: TextStyle(color: Brand.ink)),
            subtitle: Text('Everything is worked backwards from this',
                style: TextStyle(color: Brand.muted, fontSize: 12)),
            onTap: () async {
              final parsed = parseClock(_readyBy) ?? 420;
              final picked = await showTimePicker(
                context: context,
                initialTime:
                    TimeOfDay(hour: parsed ~/ 60, minute: parsed % 60),
              );
              if (picked != null) {
                setState(() => _readyBy =
                    '${picked.hour.toString().padLeft(2, '0')}:'
                    '${picked.minute.toString().padLeft(2, '0')}');
              }
            },
          ),
          const SizedBox(height: 8),
          _picker('Mixer', store.mixers, _mixerId,
              (id) => setState(() => _mixerId = id)),
          const SizedBox(height: 10),
          _picker('Oven', store.ovens, _ovenId,
              (id) => setState(() => _ovenId = id)),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Brand.leafFill,
                minimumSize: const Size.fromHeight(48)),
            onPressed: () {
              final p = widget.draft
                ..name = _name.text.trim()
                ..date = _date
                ..readyBy = _readyBy
                ..mixerId = _mixerId
                ..ovenId = _ovenId;
              store.saveProductionPlan(p);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ]),
      ),
    );
  }

  Widget _picker(String label, List<Equipment> options, String selected,
      void Function(String) onPick) {
    if (options.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text('No $label yet — add one in Your kitchen',
            style: TextStyle(color: Brand.muted, fontSize: 12.5)),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label.toUpperCase(), style: Brand.eyebrow),
      const SizedBox(height: 4),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final e in options)
          ChoiceChip(
            label: Text(e.name.isEmpty ? label : e.name),
            selected: selected == e.id,
            selectedColor: Brand.wash,
            labelStyle: TextStyle(color: Brand.ink, fontSize: 12.5),
            onSelected: (on) => onPick(on ? e.id : ''),
          ),
      ]),
    ]);
  }
}
