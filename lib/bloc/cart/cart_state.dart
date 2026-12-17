part of 'cart_bloc.dart';

/// A product in the cart and how many pieces of it were picked. Immutable:
/// a change creates a new item with [copyWith].
class CartItem extends Equatable {
  const CartItem({required this.product, this.quantity = 1});

  final Product product;
  final int quantity;

  double get subtotal => product.price * quantity;

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);

  Map<String, dynamic> toJson() => {
    'product': product.toJson(),
    'quantity': quantity,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    product: Product.fromJson(json['product'] as Map<String, dynamic>),
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
  );

  @override
  List<Object?> get props => [product, quantity];
}

/// The whole cart. [totalPrice] and [count] are computed once from [items]
/// when the state is built, so every state is consistent.
class CartState extends Equatable {
  CartState({List<CartItem> items = const []})
    : items = List.unmodifiable(items),
      totalPrice = items.fold(0.0, (sum, i) => sum + i.subtotal),
      count = items.fold(0, (sum, i) => sum + i.quantity);

  final List<CartItem> items;
  final double totalPrice;

  /// Total pieces across all products (shown on the AppBar badge).
  final int count;

  bool get isEmpty => items.isEmpty;

  bool contains(int productId) => items.any((i) => i.product.id == productId);

  @override
  List<Object?> get props => [items, totalPrice, count];
}
