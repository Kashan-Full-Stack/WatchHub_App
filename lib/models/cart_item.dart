import 'watch.dart';

class CartItem {
  final Watch watch;
  int quantity;

  CartItem({required this.watch, this.quantity = 1});

  double get subtotal => watch.price * quantity;
}
