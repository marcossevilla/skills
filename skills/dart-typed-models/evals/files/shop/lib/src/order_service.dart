class OrderService {
  final List<Map<String, dynamic>> _orders = [];

  Map<String, dynamic>? lastOrder;

  Future<void> placeOrder(
    String userId,
    String street,
    String city,
    String zip,
    int quantity,
  ) async {
    final order = <String, dynamic>{
      'userId': userId,
      'street': street,
      'city': city,
      'zip': zip,
      'quantity': quantity,
    };
    _orders.add(order);
    lastOrder = order;
  }

  dynamic quantityOf(dynamic order) => order['quantity'];

  int get count => _orders.length;
}
