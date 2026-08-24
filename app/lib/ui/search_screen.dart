import 'package:flutter/material.dart';
import '../brand.dart';
import '../models.dart';
import '../repo.dart';
import '../store.dart';
import 'widgets.dart';

/// Search-as-you-type across recipes, grouped
/// into sections. A tag-filter row narrows recipes.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  List<Recipe> _results = const [];
  String? _tag; // active tag filter (recipes only)

  void _onChanged(String q) => setState(() => _results = Repo.I.search(q));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// Recipes to show: text results (tag-filtered) if typing, else the tag list.
  List<Recipe> get _recipes {
    if (_ctrl.text.trim().isNotEmpty) {
      return _tag == null
          ? _results
          : _results
              .where((r) =>
                  r.tags.any((t) => t.toLowerCase() == _tag!.toLowerCase()))
              .toList();
    }
    if (_tag != null) return store.recipesWithTag(_tag!);
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: TextField(
          controller: _ctrl,
          autofocus: false,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search recipes…',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _ctrl.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _ctrl.clear();
                      _onChanged('');
                    },
                  ),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none),
            filled: true,
            fillColor: Brand.wash,
            contentPadding: const EdgeInsets.symmetric(vertical: 0),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final tags = store.allTags;
          final q = _ctrl.text.trim();
          final recipes = _recipes;
          final idle = q.isEmpty && _tag == null;
          return Column(children: [
            if (tags.isNotEmpty) _tagBar(tags),
            Expanded(
              child: idle
                  ? const _Hint()
                  : recipes.isEmpty
                      ? Center(
                          child: Text('No matches',
                              style: TextStyle(color: Brand.muted)))
                      : ListView(
                          children: [
                            if (recipes.isNotEmpty) ...[
                              _sectionLabel('RECIPES · ${recipes.length}'),
                              for (var i = 0; i < recipes.length; i++)
                                RecipeTile(recipes, i),
                            ],
                            const SizedBox(height: 12),
                          ],
                        ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
                color: Brand.leaf)),
      );

  Widget _tagBar(List<String> tags) => SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          children: [
            for (final t in tags)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(t),
                  selected: _tag == t,
                  showCheckmark: false,
                  backgroundColor: Brand.wash,
                  selectedColor: Brand.leaf,
                  side: BorderSide(color: Brand.rule),
                  labelStyle: TextStyle(
                      color: _tag == t ? Colors.white : Brand.ink, fontSize: 13),
                  onSelected: (_) => setState(() => _tag = _tag == t ? null : t),
                ),
              ),
          ],
        ),
      );
}

class _Hint extends StatelessWidget {
  const _Hint();
  @override
  Widget build(BuildContext context) {
    final n = Repo.I.recipes.length;
    final line = n == 0
        ? 'Nothing to search yet — add a recipe first.'
        : 'Start typing to search across your $n '
            '${n == 1 ? 'recipe' : 'recipes'}\n'
            'by name or ingredient.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          line,
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted, height: 1.5),
        ),
      ),
    );
  }
}
