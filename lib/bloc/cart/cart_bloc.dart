import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/product.dart';

part 'cart_event.dart';
part 'cart_state.dart';

/// SharedPreferences key for the cached cart (a JSON list of [CartItem]s).
const kCartKey = 'cart_items';

/// Event-driven shopping cart shared by the Catalog, Details and Cart screens.
///
/// Each handler builds a new list and emits a new [CartState]; the old state
/// is never changed in place.
///
/// Offline persistence: the starting state is read from [prefs] (already
/// loaded in `main()` before `runApp()`), and every new state is written back
/// with `jsonEncode` in [onChange], so the cart survives a force-quit.
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({SharedPreferences? prefs})
    : _prefs = prefs,
      super(CartState(items: loadItems(prefs))) {
    on<AddProductEvent>(_onAdd);
    on<RemoveProductEvent>(_onRemove);
    on<DecreaseQuantityEvent>(_onDecrease);
    on<ClearCartEvent>(_onClear);
  }

  /// Null in tests, where nothing is saved.
  final SharedPreferences? _prefs;

  /// Reads the saved cart. A missing or corrupt value gives an empty cart
  /// instead of a crash on cold start.
  static List<CartItem> loadItems(SharedPreferences? prefs) {
    final raw = prefs?.getString(kCartKey);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(CartItem.fromJson)
          .toList();
    } on Object {
      return const [];
    }
  }

  /// Called by the bloc after every emit: save the new cart to disk.
  @override
  void onChange(Change<CartState> change) {
    super.onChange(change);
    _prefs?.setString(
      kCartKey,
      jsonEncode([for (final i in change.nextState.items) i.toJson()]),
    );
  }

  void _onAdd(AddProductEvent event, Emitter<CartState> emit) {
    final items = [...state.items];
    final index = items.indexWhere((i) => i.product.id == event.product.id);
    if (index == -1) {
      items.add(CartItem(product: event.product));
    } else {
      items[index] = items[index].copyWith(quantity: items[index].quantity + 1);
    }
    emit(CartState(items: items));
  }

  void _onRemove(RemoveProductEvent event, Emitter<CartState> emit) {
    emit(
      CartState(
        items: [
          for (final i in state.items)
            if (i.product.id != event.productId) i,
        ],
      ),
    );
  }

  void _onDecrease(DecreaseQuantityEvent event, Emitter<CartState> emit) {
    emit(
      CartState(
        items: [
          for (final i in state.items)
            if (i.product.id == event.productId && i.quantity > 1)
              i.copyWith(quantity: i.quantity - 1)
            else
              i,
        ],
      ),
    );
  }

  void _onClear(ClearCartEvent event, Emitter<CartState> emit) {
    emit(CartState());
  }
}
