import 'dart:convert';
import 'package:flutter/material.dart';
import '../brand.dart';
import '../entitlement.dart';
import '../format.dart';
import '../order.dart';
import '../store.dart';
import 'pro_sheet.dart';

/// The Orders tab. Orders are Cupcake's Pro core, so a free baker sees the
/// upsell in its place; a Pro baker gets the real thing. Reacts to the store,
/// so it flips the instant Pro is granted.
class OrdersTab extends StatelessWidget {
  const OrdersTab({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (_, _) => locked(Feature.orders)
            ? const ProLockScreen(
                feature: Feature.orders,
                title: 'Orders',
                headline: 'Take and track your orders.',
                bullets: [
                  'Custom-cake and wholesale orders in one place',
                  'Due dates, deposits and the balance owed',
                  'Pickup or delivery, with the details that matter',
                  'From "ordered" to "picked up" at a glance',
                ],
              )
            : const OrdersScreen(),
      );
}

Color _statusColor(OrderStatus s) => switch (s) {
      OrderStatus.ordered => Brand.muted,
      OrderStatus.baking => Brand.brassText,
      OrderStatus.ready => Brand.leaf,
      OrderStatus.completed => Brand.faint,
    };

class _StatusChip extends StatelessWidget {
  final OrderStatus status;
  const _StatusChip(this.status);
  @override
  Widget build(BuildContext context) {
    final c = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(999)),
      child: Text(status.label,
          style: TextStyle(
              color: c, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Orders',
            style: TextStyle(fontFamily: Brand.displayFace, fontSize: 24)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Brand.leafFill,
        foregroundColor: Brand.onFill(Brand.leafFill),
        icon: const Icon(Icons.add),
        label: const Text('New order'),
        onPressed: () => _open(context, store.newOrder(), isNew: true),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.orders.isEmpty) return _empty();
          return ListView(
            padding: const EdgeInsets.only(bottom: 96, top: 4),
            children: [for (final o in store.ordersByDue) _tile(context, o)],
          );
        },
      ),
    );
  }

  void _open(BuildContext context, Order o, {bool isNew = false}) =>
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => OrderEditScreen(o, isNew: isNew)));

  Widget _tile(BuildContext context, Order o) {
    final sub = <String>[
      if (o.due.isNotEmpty)
        '${prettyDate(o.due)}${o.dueTime.isNotEmpty ? ' · ${o.dueTime}' : ''}',
      o.fulfillment == Fulfillment.delivery ? 'Delivery' : 'Pickup',
      '${o.itemCount} ${o.itemCount == 1 ? 'item' : 'items'}',
    ].join(' · ');
    return ListTile(
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: Brand.gold.withValues(alpha: 0.18),
        child: Icon(Icons.cake_outlined, color: Brand.wordGold),
      ),
      title: Text(o.customer.isEmpty ? 'New order' : o.customer,
          style: const TextStyle(fontFamily: Brand.displayFace, fontSize: 17)),
      subtitle: Text(sub, style: TextStyle(color: Brand.muted, fontSize: 12.5)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _StatusChip(o.status),
          const SizedBox(height: 4),
          if (o.balance > 0.005)
            Text('${money(o.balance)} due',
                style: TextStyle(color: Brand.muted, fontSize: 11.5)),
        ],
      ),
      onTap: () => _open(context, o),
    );
  }

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cake_outlined, size: 54, color: Brand.muted),
            const SizedBox(height: 14),
            Text('No orders yet',
                style: TextStyle(
                    fontFamily: Brand.displayFace,
                    fontSize: 20,
                    color: Brand.ink)),
            const SizedBox(height: 8),
            Text(
              'Take an order — a birthday cake, a wholesale run — and track it '
              'from the first deposit to pickup.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.muted, height: 1.5),
            ),
          ]),
        ),
      );
}

// --------------------------------------------------------------- order editor

class OrderEditScreen extends StatefulWidget {
  final Order order;
  final bool isNew;
  const OrderEditScreen(this.order, {super.key, this.isNew = false});
  @override
  State<OrderEditScreen> createState() => _OrderEditScreenState();
}

class _OrderEditScreenState extends State<OrderEditScreen> {
  late Order o;
  late final TextEditingController _customer;
  late final TextEditingController _contact;
  late final TextEditingController _address;
  late final TextEditingController _notes;
  late final TextEditingController _deposit;

  @override
  void initState() {
    super.initState();
    // Work on a clone so cancelling never mutates the stored order.
    o = Order.fromJson(
        Map<String, dynamic>.from(jsonDecode(jsonEncode(widget.order.toJson()))));
    _customer = TextEditingController(text: o.customer);
    _contact = TextEditingController(text: o.contact);
    _address = TextEditingController(text: o.address);
    _notes = TextEditingController(text: o.notes);
    _deposit =
        TextEditingController(text: o.deposit == 0 ? '' : _num(o.deposit));
  }

  @override
  void dispose() {
    for (final c in [_customer, _contact, _address, _notes, _deposit]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  void _save() {
    o
      ..customer = _customer.text.trim()
      ..contact = _contact.text.trim()
      ..address = _address.text.trim()
      ..notes = _notes.text.trim()
      ..deposit =
          ((double.tryParse(_deposit.text.trim()) ?? 0).clamp(0, 1e9)).toDouble();
    store.saveOrder(o);
    Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final init = o.due.isEmpty ? now : (DateTime.tryParse(o.due) ?? now);
    final d = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (d != null) {
      setState(() => o.due = d.toIso8601String().split('T').first);
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.now());
    if (t != null) {
      setState(() => o.dueTime =
          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _editItem([OrderItem? existing]) async {
    final item = await showModalBottomSheet<OrderItem>(
      context: context,
      backgroundColor: Brand.paper,
      isScrollControlled: true,
      builder: (_) => _ItemSheet(existing),
    );
    if (item == null) return;
    setState(() {
      if (existing != null) {
        final i = o.items.indexOf(existing);
        if (i >= 0) o.items[i] = item;
      } else {
        o.items.add(item);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'New order' : 'Edit order',
            style: const TextStyle(fontFamily: Brand.displayFace, fontSize: 20)),
        actions: [
          if (!widget.isNew)
            IconButton(
                icon: Icon(Icons.delete_outline, color: Brand.chili),
                onPressed: _confirmDelete),
          TextButton(
              onPressed: _save,
              child: Text('Save',
                  style: TextStyle(
                      color: Brand.gold, fontWeight: FontWeight.w600))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          _field(_customer, 'Customer'),
          _field(_contact, 'Phone or email'),
          const SizedBox(height: 8),
          _label('WHEN'),
          Row(children: [
            Expanded(
              child: _pillButton(
                  o.due.isEmpty ? 'Pick a date' : prettyDate(o.due), _pickDate),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _pillButton(
                  o.dueTime.isEmpty ? 'Time (optional)' : o.dueTime, _pickTime),
            ),
          ]),
          const SizedBox(height: 18),
          _label('FULFILMENT'),
          SegmentedButton<Fulfillment>(
            segments: const [
              ButtonSegment(value: Fulfillment.pickup, label: Text('Pickup')),
              ButtonSegment(
                  value: Fulfillment.delivery, label: Text('Delivery')),
            ],
            selected: {o.fulfillment},
            onSelectionChanged: (s) => setState(() => o.fulfillment = s.first),
          ),
          if (o.fulfillment == Fulfillment.delivery) ...[
            const SizedBox(height: 10),
            _field(_address, 'Delivery address'),
          ],
          const SizedBox(height: 18),
          _label('STATUS'),
          Wrap(spacing: 8, children: [
            for (final s in OrderStatus.values)
              ChoiceChip(
                label: Text(s.label),
                selected: o.status == s,
                showCheckmark: false,
                backgroundColor: Brand.wash,
                selectedColor: _statusColor(s).withValues(alpha: 0.22),
                labelStyle: TextStyle(
                    color: o.status == s ? _statusColor(s) : Brand.ink,
                    fontSize: 13),
                onSelected: (_) => setState(() => o.status = s),
              ),
          ]),
          const SizedBox(height: 22),
          _label('ITEMS'),
          for (final it in o.items) _itemTile(it),
          TextButton.icon(
            onPressed: () => _editItem(),
            icon: Icon(Icons.add, color: Brand.leaf),
            label: Text('Add item', style: TextStyle(color: Brand.leaf)),
          ),
          const SizedBox(height: 8),
          _totals(),
          const SizedBox(height: 18),
          _field(_notes, 'Notes', lines: 3),
        ],
      ),
    );
  }

  Widget _itemTile(OrderItem it) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
            color: Brand.wash, borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          title: Text(it.description.isEmpty ? 'Item' : it.description,
              style: const TextStyle(
                  fontFamily: Brand.displayFace, fontSize: 15.5)),
          subtitle: Text(
              '${it.quantity} × ${money(it.unitPrice)}'
              '${it.notes.isEmpty ? '' : ' · ${it.notes}'}',
              style: TextStyle(color: Brand.muted, fontSize: 12.5)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(money(it.lineTotal),
                style: TextStyle(color: Brand.ink, fontSize: 14)),
            IconButton(
              icon: Icon(Icons.close, size: 18, color: Brand.muted),
              onPressed: () => setState(() => o.items.remove(it)),
            ),
          ]),
          onTap: () => _editItem(it),
        ),
      );

  Widget _totals() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Brand.wash, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          _totalRow('Total', money(o.total)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
                child: Text('Deposit paid',
                    style: TextStyle(color: Brand.inkSoft))),
            SizedBox(
              width: 110,
              child: TextField(
                controller: _deposit,
                textAlign: TextAlign.right,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    isDense: true, prefixText: '\$ ', border: InputBorder.none),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ]),
          Divider(color: Brand.rule),
          _totalRow('Balance due',
              money((o.total - (double.tryParse(_deposit.text.trim()) ?? 0))),
              bold: true),
        ]),
      );

  Widget _totalRow(String label, String value, {bool bold = false}) => Row(
        children: [
          Expanded(
              child: Text(label,
                  style: TextStyle(
                      color: bold ? Brand.ink : Brand.inkSoft,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w400))),
          Text(value,
              style: TextStyle(
                  color: Brand.ink,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        ],
      );

  Widget _field(TextEditingController c, String hint, {int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          minLines: lines,
          maxLines: lines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Brand.wash,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
          ),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 2),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
                color: Brand.leaf)),
      );

  Widget _pillButton(String text, VoidCallback onTap) => Material(
        color: Brand.wash,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
            child: Text(text,
                style: TextStyle(color: Brand.ink), overflow: TextOverflow.ellipsis),
          ),
        ),
      );

  Future<void> _confirmDelete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Brand.paper,
        title: const Text('Delete this order?'),
        content: Text(o.customer.isEmpty
            ? 'This order will be permanently deleted.'
            : '${o.customer}\'s order will be permanently deleted.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Delete', style: TextStyle(color: Brand.chili))),
        ],
      ),
    );
    if (yes == true) {
      store.deleteOrder(o.id);
      if (mounted) Navigator.of(context).pop();
    }
  }
}

/// Add or edit one order line.
class _ItemSheet extends StatefulWidget {
  final OrderItem? existing;
  const _ItemSheet(this.existing);
  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late final TextEditingController _desc;
  late final TextEditingController _qty;
  late final TextEditingController _price;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _desc = TextEditingController(text: e?.description ?? '');
    _qty = TextEditingController(text: (e?.quantity ?? 1).toString());
    _price = TextEditingController(
        text: e == null || e.unitPrice == 0 ? '' : e.unitPrice.toString());
    _notes = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    for (final c in [_desc, _qty, _price, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(widget.existing == null ? 'Add item' : 'Edit item',
              style:
                  const TextStyle(fontFamily: Brand.displayFace, fontSize: 18)),
          const SizedBox(height: 14),
          _box(_desc, 'What is it? (e.g. 8-inch vanilla cake)'),
          Row(children: [
            Expanded(
                child: _box(_qty, 'Qty',
                    keyboard: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(
                child: _box(_price, 'Price each',
                    keyboard:
                        const TextInputType.numberWithOptions(decimal: true))),
          ]),
          _box(_notes, 'Flavour / decoration notes'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Brand.leafFill,
                  foregroundColor: Brand.onFill(Brand.leafFill),
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () => Navigator.pop(
                context,
                OrderItem(
                  description: _desc.text.trim(),
                  // Never let a stray 0/negative make a negative line total.
                  quantity: (int.tryParse(_qty.text.trim()) ?? 1).clamp(1, 100000),
                  unitPrice: ((double.tryParse(_price.text.trim()) ?? 0)
                          .clamp(0, 1e9))
                      .toDouble(),
                  notes: _notes.text.trim(),
                ),
              ),
              child: const Text('Done'),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _box(TextEditingController c, String hint, {TextInputType? keyboard}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Brand.wash,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
          ),
        ),
      );
}
