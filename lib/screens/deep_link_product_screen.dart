import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import 'catalog_screen.dart' show ErrorView;
import 'product_detail_screen.dart';

/// Opened by the deep link `narxoz://store/product/{id}`.
///
/// The link only carries the id, so the product is loaded from
/// `GET /products/{id}` with the same three states as the Catalog:
/// Loading spinner → the normal Details screen → Error with Retry.
class DeepLinkProductScreen extends StatefulWidget {
  const DeepLinkProductScreen({super.key, required this.productId});

  final int productId;

  @override
  State<DeepLinkProductScreen> createState() => _DeepLinkProductScreenState();
}

class _DeepLinkProductScreenState extends State<DeepLinkProductScreen> {
  Product? _product;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final product = await context.read<ProductService>().fetchProduct(
        widget.productId,
      );
      if (mounted) setState(() => _product = product);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    if (product != null) return ProductDetailScreen(product: product);

    return Scaffold(
      backgroundColor: Palette.of(context).bgBottom,
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: ScreenHeader(
                    title: 'Product #${widget.productId}',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                ),
                Expanded(
                  child: _error == null
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : ErrorView(message: _error!, onRetry: _load),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
