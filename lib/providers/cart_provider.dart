import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/watch.dart';

class CartProvider extends ChangeNotifier {
  final Map<String, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();
  int get itemCount => _items.values.fold(0, (sum, i) => sum + i.quantity);

  double get total =>
      _items.values.fold(0, (sum, item) => sum + item.subtotal);

  bool contains(String watchId) => _items.containsKey(watchId);

  void add(Watch watch, {int quantity = 1}) {
    if (_items.containsKey(watch.id)) {
      _items[watch.id]!.quantity += quantity;
    } else {
      _items[watch.id] = CartItem(watch: watch, quantity: quantity);
    }
    notifyListeners();
  }

  void remove(String watchId) {
    _items.remove(watchId);
    notifyListeners();
  }

  void updateQuantity(String watchId, int quantity) {
    if (!_items.containsKey(watchId)) return;
    if (quantity <= 0) {
      _items.remove(watchId);
    } else {
      _items[watchId]!.quantity = quantity;
    }
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
