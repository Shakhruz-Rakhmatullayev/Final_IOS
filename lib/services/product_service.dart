import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/product.dart';

/// A failed request, with a message that is safe to show to the user.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Loads the catalog from the Fake Store REST API.
class ProductService {
  ProductService({http.Client? client}) : _client = client ?? http.Client();

  static final Uri productsUri = Uri.parse('https://fakestoreapi.com/products');
  static const timeout = Duration(seconds: 10);

  final http.Client _client;

  /// `GET /products` with a 10-second timeout.
  ///
  /// Throws [ApiException] for 404, 500, other status codes, timeouts,
  /// no connection (e.g. Airplane mode) and malformed JSON.
  Future<List<Product>> fetchProducts() => _guard(() async {
    final decoded = await _getJson(productsUri);
    if (decoded is! List) {
      throw const ApiException('Unexpected response from the server.');
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  });

  /// `GET /products/{id}`, used when a deep link opens one product.
  ///
  /// The Fake Store API answers an unknown id with 200 and an empty body,
  /// so that case is reported as "not found" too.
  Future<Product> fetchProduct(int id) => _guard(() async {
    final decoded = await _getJson(productsUri.replace(path: '/products/$id'));
    if (decoded is! Map<String, dynamic>) {
      throw ApiException('Product #$id was not found.');
    }
    return Product.fromJson(decoded);
  });

  /// Sends the GET and decodes the JSON body (null for an empty body).
  Future<Object?> _getJson(Uri uri) async {
    final response = await _client.get(uri).timeout(timeout);
    switch (response.statusCode) {
      case 200:
        return response.body.trim().isEmpty ? null : jsonDecode(response.body);
      case 404:
        throw const ApiException('Products not found (404).');
      case 500:
        throw const ApiException('Server error (500). Please try later.');
      default:
        throw ApiException('Request failed (${response.statusCode}).');
    }
  }

  /// Turns network and parsing failures into an [ApiException] with a
  /// message the UI can show.
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on TimeoutException {
      throw const ApiException(
        'The connection timed out after 10 seconds. Check your internet.',
      );
    } on SocketException {
      throw const ApiException(
        'No internet connection. Turn off Airplane mode and try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No internet connection. Turn off Airplane mode and try again.',
      );
    } on FormatException {
      throw const ApiException('Could not read the data from the server.');
    }
  }
}
