import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../bakers.dart';
import '../brand.dart';
import '../models.dart';
import '../store.dart';
import 'widgets.dart';

/// Your mixers and ovens. Two ceilings that don't move together: the mixer
/// caps how much dough you can make at once, the oven caps how much you can
/// bake at once — and it's the oven that decides what time you get up.
class EquipmentScreen extends StatelessWidget {
  const EquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Your kitchen',
            style: TextStyle(fontFamily: Brand.displayFace, fontSize: 22)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Brand.leafFill,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
        onPressed: () => _addSheet(context),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.equipment.isEmpty) return _empty();
          return ListView(
            padding: const EdgeInsets.only(bottom: 96, top: 4),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Text(
                  'Bake days are planned against these. Without them Cupcake '
                  'still counts your batches, it just can’t tell you how many '
                  'mixes or oven loads that really is.',
                  style: TextStyle(color: Brand.muted, height: 1.5, fontSize: 13),
                ),
              ),
              if (store.mixers.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: SectionLabel('Mixers'),
                ),
                for (final m in store.mixers) _tile(context, m),
              ],
              if (store.ovens.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: SectionLabel('Ovens'),
                ),
                for (final o in store.ovens) _tile(context, o),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, Equipment e) => ListTile(
        leading: Icon(e.isMixer ? Icons.blender_outlined : Icons.local_fire_department_outlined,
            color: Brand.leaf),
        title: Text(e.name.isEmpty ? (e.isMixer ? 'Mixer' : 'Oven') : e.name,
            style: TextStyle(color: Brand.ink)),
        subtitle: Text(_describe(e),
            style: TextStyle(color: Brand.muted, fontSize: 12.5)),
        onTap: () => editEquipmentSheet(context, e.copy()),
      );

  String _describe(Equipment e) {
    if (e.isMixer) {
      return e.batchCapacityGrams > 0
          ? 'Takes ${fmtGrams(e.batchCapacityGrams)} g of dough at a time'
          : 'No capacity set — no mixing ceiling';
    }
    if (e.unitsPerLoad <= 0) return 'No capacity set — no oven ceiling';
    final shelves = e.shelves > 1 ? ' across ${e.shelves} shelves' : '';
    final turn = e.turnaroundMinutes > 0
        ? ', ${e.turnaroundMinutes} min between loads'
        : '';
    return '${e.unitsPerLoad} at a time$shelves$turn';
  }

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.local_fire_department_outlined,
                size: 52, color: Brand.muted),
            const SizedBox(height: 14),
            Text('Tell Cupcake what you bake with',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: Brand.displayFace,
                    fontSize: 20,
                    color: Brand.ink)),
            const SizedBox(height: 8),
            Text(
              'A formula that scales to 12 kg still won’t fit a 7-quart bowl, '
              'and your oven — not your mixer — is what decides what time you '
              'start. Add yours and bake days get honest.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.muted, height: 1.5),
            ),
          ]),
        ),
      );

  Future<void> _addSheet(BuildContext context) async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Brand.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          ListTile(
            leading: Icon(Icons.blender_outlined, color: Brand.leaf),
            title: Text('A mixer', style: TextStyle(color: Brand.ink)),
            subtitle: Text('Caps how much dough you can make at once',
                style: TextStyle(color: Brand.muted, fontSize: 12)),
            onTap: () => Navigator.pop(ctx, 'mixer'),
          ),
          ListTile(
            leading:
                Icon(Icons.local_fire_department_outlined, color: Brand.leaf),
            title: Text('An oven', style: TextStyle(color: Brand.ink)),
            subtitle: Text('Caps how much you can bake at once',
                style: TextStyle(color: Brand.muted, fontSize: 12)),
            onTap: () => Navigator.pop(ctx, 'oven'),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (kind == null || !context.mounted) return;
    await editEquipmentSheet(context, store.newEquipment(kind), isNew: true);
  }
}

Future<void> editEquipmentSheet(BuildContext context, Equipment e,
        {bool isNew = false}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Brand.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _EquipmentSheet(e, isNew: isNew),
    );

class _EquipmentSheet extends StatefulWidget {
  final Equipment equipment;
  final bool isNew;
  const _EquipmentSheet(this.equipment, {required this.isNew});
  @override
  State<_EquipmentSheet> createState() => _EquipmentSheetState();
}

class _EquipmentSheetState extends State<_EquipmentSheet> {
  late final _name = TextEditingController(text: widget.equipment.name);
  late final _cap = TextEditingController(
      text: widget.equipment.batchCapacityGrams > 0
          ? fmtGrams(widget.equipment.batchCapacityGrams)
          : '');
  late final _perShelf = TextEditingController(
      text: widget.equipment.unitsPerShelf > 0
          ? widget.equipment.unitsPerShelf.toString()
          : '');
  late final _shelves =
      TextEditingController(text: widget.equipment.shelves.toString());
  late final _turnaround = TextEditingController(
      text: widget.equipment.turnaroundMinutes > 0
          ? widget.equipment.turnaroundMinutes.toString()
          : '');

  @override
  void dispose() {
    for (final c in [_name, _cap, _perShelf, _shelves, _turnaround]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(TextEditingController c, String label,
          {String? hint, bool number = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: number ? TextInputType.number : null,
          inputFormatters:
              number ? [FilteringTextInputFormatter.digitsOnly] : null,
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
    final mixer = widget.equipment.isMixer;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(mixer ? 'Mixer' : 'Oven',
              style: TextStyle(
                  fontFamily: Brand.displayFace, fontSize: 20, color: Brand.ink)),
          const SizedBox(height: 16),
          _field(_name, 'What you call it',
              hint: mixer ? 'Hobart 20 qt' : 'Deck oven'),
          if (mixer) ...[
            _field(_cap, 'Dough it takes in one go (g)',
                hint: '7000', number: true),
            Text(
              'Weigh a batch it handles comfortably. Anything heavier than '
              'this becomes two mixes on a bake day.',
              style: TextStyle(color: Brand.muted, fontSize: 12, height: 1.4),
            ),
          ] else ...[
            _field(_perShelf, 'Fits on one shelf', hint: '12', number: true),
            _field(_shelves, 'Shelves that bake at once',
                hint: '1', number: true),
            _field(_turnaround, 'Minutes between loads',
                hint: 'loading, unloading, back up to temperature',
                number: true),
            Text(
              'A recipe can say how many of ITS units fit a shelf — sixteen '
              'cookies or two cakes. This is the fallback for the ones that '
              'don’t.',
              style: TextStyle(color: Brand.muted, fontSize: 12, height: 1.4),
            ),
          ],
          const SizedBox(height: 18),
          Row(children: [
            if (!widget.isNew)
              TextButton(
                onPressed: () {
                  store.deleteEquipment(widget.equipment.id);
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
              onPressed: () {
                final e = widget.equipment
                  ..name = _name.text.trim()
                  ..batchCapacityGrams =
                      double.tryParse(_cap.text.trim()) ?? 0
                  ..unitsPerShelf = int.tryParse(_perShelf.text.trim()) ?? 0
                  ..shelves = (int.tryParse(_shelves.text.trim()) ?? 1)
                      .clamp(1, 99)
                  ..turnaroundMinutes =
                      int.tryParse(_turnaround.text.trim()) ?? 0;
                store.saveEquipment(e);
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ]),
        ]),
      ),
    );
  }
}
