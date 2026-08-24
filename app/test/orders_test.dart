import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cupcake/entitlement.dart';
import 'package:cupcake/order.dart';
import 'package:cupcake/store.dart';
import 'package:cupcake/ui/orders_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
  });

  group('the Order model', () {
    test('totals, balance and item count add up', () {
      final o = Order(id: 'o1', created: '2026-08-24', deposit: 20, items: [
        OrderItem(description: 'Cake', quantity: 1, unitPrice: 60),
        OrderItem(description: 'Cupcakes', quantity: 12, unitPrice: 3),
      ]);
      expect(o.total, 96);
      expect(o.balance, 76);
      expect(o.itemCount, 13);
    });

    test('survives a JSON round-trip', () {
      final o = Order(
        id: 'o1',
        customer: 'Sam',
        due: '2026-09-01',
        dueTime: '14:00',
        fulfillment: Fulfillment.delivery,
        address: '1 Main St',
        status: OrderStatus.baking,
        deposit: 25,
        notes: 'nut-free',
        created: '2026-08-24',
        items: [OrderItem(description: 'Cake', quantity: 2, unitPrice: 40)],
      );
      final back = Order.fromJson(o.toJson());
      expect(back.customer, 'Sam');
      expect(back.fulfillment, Fulfillment.delivery);
      expect(back.status, OrderStatus.baking);
      expect(back.items.single.lineTotal, 80);
      expect(back.total, 80);
    });
  });

  group('order store', () {
    test('new orders get a fresh id and today\'s date', () {
      final a = store.newOrder();
      final b = store.newOrder();
      expect(a.id, isNot(b.id));
      expect(a.created, isNotEmpty);
    });

    test('save adds then updates by id; delete removes', () {
      final o = store.newOrder()..customer = 'Sam';
      store.saveOrder(o);
      expect(store.orders.length, 1);
      store.saveOrder(o..customer = 'Alex');
      expect(store.orders.length, 1);
      expect(store.orders.single.customer, 'Alex');
      store.deleteOrder(o.id);
      expect(store.orders, isEmpty);
    });

    test('orders persist across a reload', () async {
      store.saveOrder(store.newOrder()..customer = 'Sam');
      await store.load();
      expect(store.orders.single.customer, 'Sam');
    });

    test('ordersByDue puts dated first and ascending; open drops completed', () {
      store.saveOrder(store.newOrder()
        ..customer = 'later'
        ..due = '2026-09-10');
      store.saveOrder(store.newOrder()..customer = 'undated');
      store.saveOrder(store.newOrder()
        ..customer = 'soon'
        ..due = '2026-09-01'
        ..status = OrderStatus.completed);
      final due = store.ordersByDue;
      expect(due.first.customer, 'soon'); // earliest date first
      expect(due.last.customer, 'undated'); // no date, sorts last
      expect(store.openOrders.map((o) => o.customer), isNot(contains('soon')));
    });
  });

  group('the Orders tab', () {
    testWidgets('is locked for free and live once Pro is granted', (t) async {
      await t.pumpWidget(const MaterialApp(home: OrdersTab()));
      await t.pumpAndSettle();
      expect(find.text('Take and track your orders.'), findsOneWidget);
      expect(find.byType(OrdersScreen), findsNothing);

      store.grantPro(const Entitlement.license('KEY-123'));
      await t.pumpAndSettle();
      expect(find.text('Take and track your orders.'), findsNothing);
      expect(find.byType(OrdersScreen), findsOneWidget);
    });
  });
}
