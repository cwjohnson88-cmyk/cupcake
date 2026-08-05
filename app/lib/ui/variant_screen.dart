import 'package:flutter/material.dart';
import '../brand.dart';
import '../models.dart';
import '../store.dart';
import '../substitutions.dart';
import 'recipe_screen.dart';
import 'widgets.dart';

/// Make a variant of a recipe: pick who it's for, review every change the
/// substitution library proposes, then save it as its own recipe.
///
/// The review step is the point. The library knows that oat milk replaces milk;
/// it does not know that this particular dough is laminated, or that the
/// customer hates coconut. The baker does.
class VariantScreen extends StatefulWidget {
  final Recipe recipe;
  final String diet;
  const VariantScreen(this.recipe, this.diet, {super.key});

  @override
  State<VariantScreen> createState() => _VariantScreenState();
}

class _VariantScreenState extends State<VariantScreen> {
  late final List<Proposal> _proposals =
      proposalsFor(widget.recipe, widget.diet, store.swaps);
  late final TextEditingController _name =
      TextEditingController(text: widget.diet);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  int get _accepted => _proposals.where((p) => p.accepted).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Make a variant',
            style: TextStyle(fontFamily: Brand.displayFace, fontSize: 22)),
      ),
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text(widget.recipe.name,
                  style: TextStyle(
                      fontFamily: Brand.displayFace,
                      fontSize: 24,
                      color: Brand.ink)),
              const SizedBox(height: 4),
              Text(
                _proposals.isEmpty
                    ? 'Nothing in your substitution library matches this '
                        'recipe for ${widget.diet.toLowerCase()}.'
                    : '${_proposals.length} '
                        '${_proposals.length == 1 ? "change" : "changes"} '
                        'suggested for ${widget.diet.toLowerCase()}. Untick '
                        "anything you don't want.",
                style: TextStyle(color: Brand.muted, height: 1.5),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: 'Call this variant',
                  isDense: true,
                  filled: true,
                  fillColor: Brand.wash,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              if (_proposals.isNotEmpty) ...[
                const SectionLabel('Changes'),
                for (var i = 0; i < _proposals.length; i++) _tile(i),
              ] else
                _nothingToDo(),
            ],
          ),
        ),
        _saveBar(context),
      ]),
    );
  }

  Widget _tile(int i) {
    final p = _proposals[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => p.accepted = !p.accepted),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Checkbox(
              value: p.accepted,
              activeColor: Brand.leafFill,
              visualDensity: VisualDensity.compact,
              onChanged: (v) => setState(() => p.accepted = v ?? false),
            ),
            const SizedBox(width: 6),
            Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // What it says now, struck through, then what it would say.
                Text(p.ingredient.text,
                    style: TextStyle(
                        color: Brand.muted,
                        fontSize: 13.5,
                        decoration: TextDecoration.lineThrough)),
                const SizedBox(height: 2),
                Text(p.newText,
                    style: TextStyle(
                        color: Brand.ink, fontSize: 14.5, height: 1.35)),
                if (p.newGrams != null && p.newGrams != p.ingredient.grams)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                        '${p.ingredient.grams?.round()} g → '
                        '${p.newGrams!.round()} g',
                        style: TextStyle(color: Brand.leaf, fontSize: 12.5)),
                  ),
                if (p.swap.note.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(p.swap.note,
                        style: TextStyle(
                            color: Brand.gold, fontSize: 12.5, height: 1.4)),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _nothingToDo() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: Brand.wash, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('No swap fits this one yet',
              style: TextStyle(
                  fontFamily: Brand.displayFace, fontSize: 18, color: Brand.ink)),
          const SizedBox(height: 6),
          Text(
            'You can still save a copy and change it by hand, or add a swap to '
            'your library (More → Substitution library) and come back.',
            style: TextStyle(color: Brand.muted, height: 1.5, fontSize: 13),
          ),
        ]),
      );

  Widget _saveBar(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(
            16, 10, 16, 10 + MediaQuery.of(context).padding.bottom),
        decoration: BoxDecoration(
            color: Brand.paper,
            border: Border(top: BorderSide(color: Brand.rule))),
        child: Row(children: [
          Expanded(
            child: Text(
              _proposals.isEmpty
                  ? 'Saves an untouched copy to edit yourself'
                  : '$_accepted of ${_proposals.length} '
                      '${_proposals.length == 1 ? "change" : "changes"} '
                      'will be applied',
              style: TextStyle(color: Brand.muted, fontSize: 12.5),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Brand.leafFill,
                minimumSize: const Size(0, 46),
                padding: const EdgeInsets.symmetric(horizontal: 20)),
            onPressed: _save,
            child: const Text('Save variant'),
          ),
        ]),
      );

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Give the variant a name first')));
      return;
    }
    final draft = store.newDraft(); // for a fresh id and today's date
    final v = buildVariant(widget.recipe, name, _proposals, newId: draft.id)
      ..createdDate = draft.createdDate;
    store.saveRecipe(v);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    nav.pop();
    nav.push(MaterialPageRoute(builder: (_) => RecipeScreen.single(v)));
    messenger.showSnackBar(SnackBar(content: Text('Saved “${v.name}”')));
  }
}

/// Ask which variant to make, then open the review screen. Offers only the
/// diets the library could actually do something about, plus a free-text
/// option for anything else the baker has in mind.
Future<void> showMakeVariantSheet(BuildContext context, Recipe r) async {
  final diets = availableDiets(r, store.swaps);
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Brand.paper,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 14),
        Text('Who is this one for?',
            style: TextStyle(
                fontFamily: Brand.displayFace, fontSize: 20, color: Brand.ink)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            diets.isEmpty
                ? 'Your library has no swap that fits this recipe yet — you '
                    'can still start from a copy.'
                : 'Cupcake will suggest the swaps and you decide.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Brand.muted, fontSize: 13, height: 1.4),
          ),
        ),
        const SizedBox(height: 12),
        for (final d in diets)
          ListTile(
            leading: Icon(Icons.swap_horiz, color: Brand.leaf),
            title: Text(d, style: TextStyle(color: Brand.ink)),
            onTap: () => Navigator.pop(ctx, d),
          ),
        ListTile(
          leading: Icon(Icons.edit_outlined, color: Brand.muted),
          title: Text('Something else…', style: TextStyle(color: Brand.ink)),
          subtitle: Text('Start from a copy and change it yourself',
              style: TextStyle(color: Brand.muted, fontSize: 12)),
          onTap: () => Navigator.pop(ctx, ''),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (choice == null || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => VariantScreen(r, choice.isEmpty ? 'My version' : choice)));
}
