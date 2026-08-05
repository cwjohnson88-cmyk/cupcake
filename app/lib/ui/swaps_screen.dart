import 'package:flutter/material.dart';
import '../brand.dart';
import '../models.dart';
import '../store.dart';

/// The substitution library: what replaces what, in what proportion, and the
/// warning that comes with it.
///
/// Cupcake ships a starter set, but a baker's own ratios beat ours — every
/// shipped swap is editable and deletable.
class SwapsScreen extends StatelessWidget {
  const SwapsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Substitutions',
            style: TextStyle(fontFamily: Brand.displayFace, fontSize: 22)),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'restore') {
                store.restoreStarterSwaps();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Put back any missing starter swaps')));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'restore', child: Text('Restore starter swaps')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Brand.leafFill,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add a swap'),
        onPressed: () => editSwapSheet(context, store.newSwap(), isNew: true),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.swaps.isEmpty) return _empty(context);
          final diets = store.swapDiets;
          return ListView(
            padding: const EdgeInsets.only(bottom: 96, top: 4),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  'Cupcake suggests these when you make a variant of a recipe. '
                  'It never changes a recipe on its own.',
                  style: TextStyle(color: Brand.muted, height: 1.5, fontSize: 13),
                ),
              ),
              for (final d in diets) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: Text(d.toUpperCase(), style: Brand.eyebrow),
                ),
                for (final s in store.swaps.where((s) => s.diets.contains(d)))
                  _tile(context, s),
              ],
              // A swap with no diet would never be suggested — surface it so it
              // can be fixed rather than sitting there doing nothing.
              if (store.swaps.any((s) => s.diets.isEmpty)) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Text('NOT ASSIGNED TO A DIET', style: Brand.eyebrow),
                ),
                for (final s in store.swaps.where((s) => s.diets.isEmpty))
                  _tile(context, s),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, Swap s) {
    final ratio = s.ratio == 1
        ? ''
        : '  ·  ${(s.ratio * 100).round()}% of the amount';
    return ListTile(
      onTap: () => editSwapSheet(context, s.copy()),
      title: Row(children: [
        Flexible(
          flex: 3,
          child: Text(s.from,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Brand.muted, fontSize: 14.5)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(Icons.arrow_forward, size: 14, color: Brand.leaf),
        ),
        Flexible(
          flex: 4,
          // Two lines: what you'd use instead is the half of the row that
          // matters, and "oat milk with 1 tbsp lemon juice per cup" is not a
          // sentence worth truncating.
          child: Text(s.to,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Brand.ink, fontSize: 14.5)),
        ),
      ]),
      subtitle: (s.note.isNotEmpty || ratio.isNotEmpty)
          ? Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                  '${s.note}${s.note.isNotEmpty ? '' : ''}'
                  '${ratio.isNotEmpty && s.note.isNotEmpty ? '\n' : ''}'
                  '${ratio.trim()}',
                  style: TextStyle(
                      color: Brand.muted, fontSize: 12.5, height: 1.35)),
            )
          : null,
      isThreeLine: s.note.length > 60,
    );
  }

  Widget _empty(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.swap_horiz, size: 52, color: Brand.muted),
            const SizedBox(height: 14),
            Text('No substitutions yet',
                style: TextStyle(
                    fontFamily: Brand.displayFace,
                    fontSize: 20,
                    color: Brand.ink)),
            const SizedBox(height: 8),
            Text(
              'Add the swaps you actually use, and Cupcake will offer them '
              'whenever you make a gluten-free, dairy-free or vegan version '
              'of a recipe.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.muted, height: 1.5),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: store.restoreStarterSwaps,
              child: Text('Load the starter set',
                  style: TextStyle(color: Brand.leaf)),
            ),
          ]),
        ),
      );
}

/// Add or edit one swap. A StatefulWidget so it owns its controllers — a sheet
/// that disposes them after the await crashes on the way out.
Future<void> editSwapSheet(BuildContext context, Swap swap,
        {bool isNew = false}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Brand.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _SwapEditSheet(swap, isNew: isNew),
    );

class _SwapEditSheet extends StatefulWidget {
  final Swap swap;
  final bool isNew;
  const _SwapEditSheet(this.swap, {required this.isNew});
  @override
  State<_SwapEditSheet> createState() => _SwapEditSheetState();
}

class _SwapEditSheetState extends State<_SwapEditSheet> {
  late final _from = TextEditingController(text: widget.swap.from);
  late final _to = TextEditingController(text: widget.swap.to);
  late final _note = TextEditingController(text: widget.swap.note);
  late final _except =
      TextEditingController(text: widget.swap.except.join(', '));
  late final _ratio = TextEditingController(
      text: widget.swap.ratio == 1 ? '' : widget.swap.ratio.toString());
  late final List<String> _diets = [...widget.swap.diets];

  @override
  void dispose() {
    for (final c in [_from, _to, _note, _except, _ratio]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(TextEditingController c, String label,
          {String? hint, int lines = 1, TextInputType? keyboard}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          maxLines: lines,
          keyboardType: keyboard,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            isDense: true,
            filled: true,
            fillColor: Brand.wash,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final all = {...Swap.knownDiets, ..._diets, ...store.swapDiets}.toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(widget.isNew ? 'New substitution' : 'Edit substitution',
              style: TextStyle(
                  fontFamily: Brand.displayFace, fontSize: 20, color: Brand.ink)),
          const SizedBox(height: 16),
          _field(_from, 'Replace', hint: 'all-purpose flour'),
          _field(_to, 'With', hint: '1:1 gluten-free baking blend'),
          _field(_ratio, 'Amount to use',
              hint: 'blank = the same; 0.75 = three quarters as much',
              keyboard: const TextInputType.numberWithOptions(decimal: true)),
          _field(_note, 'What to watch for', lines: 3,
              hint: 'add ¼ tsp xanthan gum per cup'),
          _field(_except, 'Unless the line says',
              hint: 'peanut butter, cocoa butter'),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('SUITS', style: Brand.eyebrow),
            ),
          ),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final d in all)
              FilterChip(
                label: Text(d),
                selected: _diets.contains(d),
                selectedColor: Brand.wash,
                checkmarkColor: Brand.leaf,
                labelStyle: TextStyle(color: Brand.ink, fontSize: 12.5),
                onSelected: (on) => setState(() {
                  if (on) {
                    _diets.add(d);
                  } else {
                    _diets.remove(d);
                  }
                }),
              ),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            if (!widget.isNew)
              TextButton(
                onPressed: () {
                  store.deleteSwap(widget.swap.id);
                  Navigator.pop(context);
                },
                child: Text('Delete', style: TextStyle(color: Brand.chili)),
              ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Brand.leafFill,
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(horizontal: 24)),
              onPressed: _save,
              child: const Text('Save'),
            ),
          ]),
        ]),
      ),
    );
  }

  void _save() {
    final from = _from.text.trim(), to = _to.text.trim();
    if (from.isEmpty || to.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('A swap needs both what to replace and what with')));
      return;
    }
    // A ratio of 0 would zero out the ingredient; treat anything unusable as
    // "the same amount" rather than silently deleting it from the recipe.
    final r = double.tryParse(_ratio.text.trim().replaceAll(',', '.'));
    final s = widget.swap
      ..from = from
      ..to = to
      ..ratio = (r != null && r > 0) ? r : 1
      ..note = _note.text.trim()
      ..except = _except.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList()
      ..diets = _diets;
    store.saveSwap(s);
    Navigator.pop(context);
  }
}
