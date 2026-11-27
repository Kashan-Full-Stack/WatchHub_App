class ShippingAddress {
  String label;
  String line1;
  String city;
  String postalCode;
  String country;

  ShippingAddress({
    required this.label,
    required this.line1,
    required this.city,
    required this.postalCode,
    required this.country,
  });
}

class AppUser {
  String id;
  String name;
  String email;
  String? phone;
  List<ShippingAddress> addresses;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    List<ShippingAddress>? addresses,
  }) : addresses = addresses ?? [];
}

enum OrderStatus { processing, shipped, outForDelivery, delivered, cancelled }

class OrderItem {
  final String watchId;
  final String name;
  final double price;
  final int quantity;
  final String imageUrl;

  OrderItem({
    required this.watchId,
    required this.name,
    required this.price,
    required this.quantity,
    required this.imageUrl,
  });
}

class Order {
  final String id;
  final DateTime placedOn;
  final List<OrderItem> items;
  final OrderStatus status;

  Order({
    required this.id,
    required this.placedOn,
    required this.items,
    required this.status,
  });

  double get total =>
      items.fold(0, (sum, item) => sum + item.price * item.quantity);
}
