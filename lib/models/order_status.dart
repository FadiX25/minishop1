class OrderStatus {
  final String status;
  final String createdAt;
  final double total;
  final List<OrderStatusItem> items;

  const OrderStatus({
    required this.status,
    required this.createdAt,
    required this.total,
    required this.items,
  });

  factory OrderStatus.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return OrderStatus(
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['created_at']?.toString() ?? '',
      total: _number(json['total_price_tnd']),
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => OrderStatusItem(
                    name: item['name']?.toString() ?? '',
                    quantity: int.tryParse(item['quantity']?.toString() ?? '') ?? 0,
                  ),
                )
                .toList()
          : const [],
    );
  }

  static double _number(dynamic value) =>
      double.tryParse(value?.toString().replaceAll(',', '.') ?? '') ?? 0;
}

class OrderStatusItem {
  final String name;
  final int quantity;

  const OrderStatusItem({required this.name, required this.quantity});
}
