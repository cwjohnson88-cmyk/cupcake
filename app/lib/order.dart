// A bakery order — a custom cake, a wholesale run, a tray of cookies for a
// party. Cupcake's Pro core: who it's for, when it's due, what's in it, what's
// been paid. Kept deliberately simpler than a catering event — a baker takes
// orders, they do not stage banquets.

enum OrderStatus { ordered, baking, ready, completed }

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
        OrderStatus.ordered => 'Ordered',
        OrderStatus.baking => 'Baking',
        OrderStatus.ready => 'Ready',
        OrderStatus.completed => 'Completed',
      };
}

enum Fulfillment { pickup, delivery }

/// One line on an order: a thing, how many, the price each, and any decoration
/// or flavour notes.
class OrderItem {
  String description;
  int quantity;
  double unitPrice;
  String notes;

  OrderItem({
    this.description = '',
    this.quantity = 1,
    this.unitPrice = 0,
    this.notes = '',
  });

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
        'description': description,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'notes': notes,
      };

  factory OrderItem.fromJson(Map j) => OrderItem(
        description: j['description'] as String? ?? '',
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        unitPrice: (j['unitPrice'] as num?)?.toDouble() ?? 0,
        notes: j['notes'] as String? ?? '',
      );
}

class Order {
  final String id;
  String customer;
  String contact; // phone or email
  String due; // yyyy-mm-dd, '' if unscheduled
  String dueTime; // 'HH:mm' or ''
  Fulfillment fulfillment;
  String address; // for delivery
  List<OrderItem> items;
  double deposit; // paid so far
  OrderStatus status;
  String notes;
  final String created; // yyyy-mm-dd

  Order({
    required this.id,
    this.customer = '',
    this.contact = '',
    this.due = '',
    this.dueTime = '',
    this.fulfillment = Fulfillment.pickup,
    this.address = '',
    List<OrderItem>? items,
    this.deposit = 0,
    this.status = OrderStatus.ordered,
    this.notes = '',
    required this.created,
  }) : items = items ?? [];

  double get total => items.fold(0.0, (s, i) => s + i.lineTotal);
  double get balance => total - deposit;
  int get itemCount => items.fold(0, (s, i) => s + i.quantity);

  Map<String, dynamic> toJson() => {
        'id': id,
        'customer': customer,
        'contact': contact,
        'due': due,
        'dueTime': dueTime,
        'fulfillment': fulfillment.name,
        'address': address,
        'items': items.map((i) => i.toJson()).toList(),
        'deposit': deposit,
        'status': status.name,
        'notes': notes,
        'created': created,
      };

  factory Order.fromJson(Map j) => Order(
        id: j['id'] as String,
        customer: j['customer'] as String? ?? '',
        contact: j['contact'] as String? ?? '',
        due: j['due'] as String? ?? '',
        dueTime: j['dueTime'] as String? ?? '',
        fulfillment: Fulfillment.values.firstWhere(
            (f) => f.name == j['fulfillment'],
            orElse: () => Fulfillment.pickup),
        address: j['address'] as String? ?? '',
        items: ((j['items'] as List?) ?? const [])
            .map((m) => OrderItem.fromJson(m as Map))
            .toList(),
        deposit: (j['deposit'] as num?)?.toDouble() ?? 0,
        status: OrderStatus.values.firstWhere((s) => s.name == j['status'],
            orElse: () => OrderStatus.ordered),
        notes: j['notes'] as String? ?? '',
        created: j['created'] as String? ?? '',
      );
}
