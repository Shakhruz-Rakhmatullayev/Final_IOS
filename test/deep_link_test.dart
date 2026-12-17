import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/main.dart';
import 'package:habitflow/services/product_service.dart';
import 'package:habitflow/state/app_state.dart';
import 'package:habitflow/utils/deep_link.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const backpack = {
  'id': 1,
  'title': 'Foldsack Backpack',
  'price': 109.95,
  'description': 'Your perfect pack for everyday use.',
  'category': "men's clothing",
  'image': '',
  'rating': {'rate': 3.9, 'count': 120},
};

/// Sends a link the way iOS and Android do: a `pushRouteInformation` call on
/// the `flutter/navigation` channel.
Future<void> openLink(WidgetTester tester, String link) async {
  final message = const JSONMethodCodec().encodeMethodCall(
    MethodCall('pushRouteInformation', {'location': link}),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    message,
    (_) {},
  );
}

void main() {
  group('productIdFromLink', () {
    test('reads the id from every form the platforms send', () {
      expect(productIdFromLink('narxoz://store/product/7'), 7);
      expect(productIdFromLink('/store/product/7'), 7);
      expect(productIdFromLink('/product/7'), 7);
      expect(productIdFromLink('/product/7?ref=share'), 7);
    });

    test('rejects anything that is not a product link', () {
      expect(productIdFromLink(null), isNull);
      expect(productIdFromLink('/'), isNull);
      expect(productIdFromLink('/product'), isNull);
      expect(productIdFromLink('/product/abc'), isNull);
      expect(productIdFromLink('/product/0'), isNull);
      expect(productIdFromLink('https://evil.example/product/7'), isNull);
    });
  });

  group('ProductService.fetchProduct', () {
    test('GET /products/{id}', () async {
      late Uri requested;
      final service = ProductService(
        client: MockClient((request) async {
          requested = request.url;
          return http.Response(jsonEncode(backpack), 200);
        }),
      );
      final product = await service.fetchProduct(1);
      expect(requested.path, '/products/1');
      expect(product.title, 'Foldsack Backpack');
    });

    test('an empty body means the product does not exist', () async {
      final service = ProductService(
        client: MockClient((_) async => http.Response('', 200)),
      );
      expect(
        () => service.fetchProduct(999),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Product #999 was not found.',
          ),
        ),
      );
    });
  });

  group('deep link navigation', () {
    setUp(() {
      final view =
          TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
      view.physicalSize = const Size(1179, 2556);
      view.devicePixelRatio = 3;
    });

    testWidgets('narxoz://store/product/1 opens the product details', (
      tester,
    ) async {
      await tester.pumpWidget(
        HabitflowApp(
          state: AppState(),
          requireLogin: false,
          productService: ProductService(
            client: MockClient(
              (request) async => request.url.path == '/products/1'
                  ? http.Response(jsonEncode(backpack), 200)
                  : http.Response('[]', 200),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await openLink(tester, 'narxoz://store/product/1');
      await tester.pumpAndSettle();

      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Foldsack Backpack'), findsWidgets);
    });

    testWidgets('offline: Error with Retry, then the product', (tester) async {
      var online = false;
      await tester.pumpWidget(
        HabitflowApp(
          state: AppState(),
          requireLogin: false,
          productService: ProductService(
            client: MockClient((request) async {
              if (!online) throw http.ClientException('offline');
              return request.url.path == '/products/1'
                  ? http.Response(jsonEncode(backpack), 200)
                  : http.Response('[]', 200);
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await openLink(tester, '/product/1');
      await tester.pumpAndSettle();
      expect(find.text('Retry Connection'), findsOneWidget);

      online = true;
      await tester.tap(find.text('Retry Connection'));
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsOneWidget);
    });
  });
}
