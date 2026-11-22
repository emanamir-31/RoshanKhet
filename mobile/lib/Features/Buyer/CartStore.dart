import 'package:flutter/foundation.dart';

class CartItem {
  final Map<String, dynamic> product;
  int quantity;
  CartItem({required this.product, this.quantity = 1});
}

class CartStore extends ChangeNotifier {
  CartStore._();
  static final CartStore instance = CartStore._();

  final List<CartItem> items = [];

  void add(Map<String, dynamic> product) {
    final existing = items.where(
      (i) => i.product['public_id'] == product['public_id'],
    );
    if (existing.isNotEmpty) {
      if (existing.first.quantity < 1000000) existing.first.quantity++;
    } else {
      items.add(CartItem(product: product));
    }
    notifyListeners();
  }

  void increase(CartItem item) {
    if (item.quantity < 1000000) item.quantity++;
    notifyListeners();
  }

  void decrease(CartItem item) {
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      items.remove(item);
    }
    notifyListeners();
  }

  void remove(CartItem item) {
    items.remove(item);
    notifyListeners();
  }

  void clear() {
    items.clear();
    notifyListeners();
  }
}
