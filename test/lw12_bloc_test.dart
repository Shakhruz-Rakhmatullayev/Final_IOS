import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/bloc/auth/auth_cubit.dart';
import 'package:habitflow/bloc/cart/cart_bloc.dart';
import 'package:habitflow/main.dart';
import 'package:habitflow/models/product.dart';
import 'package:habitflow/services/product_service.dart';
import 'package:habitflow/services/session_storage.dart';
import 'package:habitflow/state/app_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

final fixture = [
  {
    'id': 1,
    'title': 'Foldsack Backpack',
    'price': 100.0,
    'category': 'bags',
    'image': '',
    'rating': {'rate': 3.9, 'count': 120},
  },
  {
    'id': 2,
    'title': 'Slim Fit T-Shirt',
    'price': 20.5,
    'category': 'shirts',
    'image': '',
    'rating': {'rate': 4, 'count': 259},
  },
];

/// In-memory stand-in for the Keychain (no platform channel in tests).
class FakeSession extends SessionStorage {
  String? email;

  @override
  Future<String?> readEmail() async => email;

  @override
  Future<void> saveEmail(String email) async => this.email = email;

  @override
  Future<void> clear() async => email = null;
}

final a = Product.fromJson(fixture[0]);
final b = Product.fromJson(fixture[1]);

void main() {
  group('AuthCubit', () {
    test('starts in AuthInitial', () {
      expect(AuthCubit().state, const AuthInitial());
    });

    test('Equatable: same data means equal states', () {
      expect(
        const AuthSuccess(username: 'a', email: 'a@b.kz'),
        const AuthSuccess(username: 'a', email: 'a@b.kz'),
      );
      expect(const AuthError('x'), isNot(const AuthError('y')));
    });

    test('valid credentials: Loading → Success', () async {
      final cubit = AuthCubit(delay: Duration.zero);
      final states = expectLater(
        cubit.stream,
        emitsInOrder([
          const AuthLoading(),
          const AuthSuccess(username: 'student', email: kDemoEmail),
        ]),
      );
      await cubit.login(' Student@Narxoz.kz ', kDemoPassword);
      await states;
    });

    test('wrong password: Loading → Error', () async {
      final cubit = AuthCubit(delay: Duration.zero);
      final states = expectLater(
        cubit.stream,
        emitsInOrder([
          const AuthLoading(),
          const AuthError('Invalid email or password.'),
        ]),
      );
      await cubit.login(kDemoEmail, 'wrong-pass');
      await states;
    });

    test('form validation errors', () async {
      final cubit = AuthCubit(delay: Duration.zero);
      await cubit.login('', '');
      expect(
        cubit.state,
        const AuthError('Please enter your email and password.'),
      );
      await cubit.login('not-an-email', '123456');
      expect(
        cubit.state,
        const AuthError('Please enter a valid email address.'),
      );
      await cubit.login(kDemoEmail, '123');
      expect(
        cubit.state,
        const AuthError('Password must be at least 6 characters.'),
      );
    });
  });

  group('CartBloc', () {
    test('Add, add again, decrease, remove, clear', () async {
      final bloc = CartBloc();
      expect(bloc.state.isEmpty, isTrue);

      bloc
        ..add(AddProductEvent(a))
        ..add(AddProductEvent(b))
        ..add(AddProductEvent(b));
      await pumpEventQueue();
      expect(bloc.state.count, 3);
      expect(bloc.state.totalPrice, 141.0);
      expect(bloc.state.items, hasLength(2));

      bloc.add(DecreaseQuantityEvent(b.id));
      await pumpEventQueue();
      expect(bloc.state.count, 2);

      bloc.add(RemoveProductEvent(a.id));
      await pumpEventQueue();
      expect(bloc.state.contains(a.id), isFalse);
      expect(bloc.state.totalPrice, 20.5);

      bloc.add(const ClearCartEvent());
      await pumpEventQueue();
      expect(bloc.state, CartState());
      expect(bloc.state.count, 0);
    });

    test('cart survives a cold restart (Kill App & Restart)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final first = CartBloc(prefs: prefs)
        ..add(AddProductEvent(a))
        ..add(AddProductEvent(a))
        ..add(AddProductEvent(b));
      await pumpEventQueue();
      await first.close();

      // A brand-new bloc, as after a force-quit, reads the cart from disk.
      final second = CartBloc(prefs: prefs);
      expect(second.state.count, 3);
      expect(second.state.items.first.product, a);
      expect(second.state.totalPrice, 220.5);
    });

    test('a corrupt saved cart starts empty instead of crashing', () async {
      SharedPreferences.setMockInitialValues({kCartKey: 'not json'});
      final prefs = await SharedPreferences.getInstance();
      expect(CartBloc(prefs: prefs).state.isEmpty, isTrue);
    });

    test('states are immutable', () {
      final state = CartState(items: [CartItem(product: a)]);
      expect(
        () => state.items.add(CartItem(product: b)),
        throwsUnsupportedError,
      );
    });
  });

  group('Secure session (flutter_secure_storage)', () {
    test('login saves the session, logout deletes it', () async {
      final session = FakeSession();
      final cubit = AuthCubit(delay: Duration.zero, session: session);
      await cubit.login(kDemoEmail, kDemoPassword);
      expect(session.email, kDemoEmail);

      await cubit.logout();
      expect(session.email, isNull);
      expect(cubit.state, const AuthInitial());
    });

    test('a failed login saves nothing', () async {
      final session = FakeSession();
      await AuthCubit(
        delay: Duration.zero,
        session: session,
      ).login(kDemoEmail, 'wrong-pass');
      expect(session.email, isNull);
    });

    test('a saved session starts signed in', () {
      expect(
        AuthCubit(savedEmail: kDemoEmail).state,
        const AuthSuccess(username: 'student', email: kDemoEmail),
      );
    });
  });

  group('Login screen', () {
    setUp(() {
      final view =
          TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
      view.physicalSize = const Size(1179, 2556);
      view.devicePixelRatio = 3;
    });

    Widget loginApp() => HabitflowApp(
      state: AppState(),
      productService: ProductService(
        client: MockClient(
          (_) async => http.Response(jsonEncode(fixture), 200),
        ),
      ),
    );

    testWidgets('saved session skips Login after a restart', (tester) async {
      await tester.pumpWidget(
        HabitflowApp(
          state: AppState(),
          productService: ProductService(
            client: MockClient(
              (_) async => http.Response(jsonEncode(fixture), 200),
            ),
          ),
          sessionStorage: FakeSession()..email = kDemoEmail,
          savedEmail: kDemoEmail,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('emailField')), findsNothing);
    });

    testWidgets('wrong password: spinner, then red SnackBar', (tester) async {
      await tester.pumpWidget(loginApp());
      await tester.enterText(find.byKey(const Key('emailField')), kDemoEmail);
      await tester.enterText(find.byKey(const Key('passwordField')), 'nope00');
      await tester.tap(find.text('Login'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Login'), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Invalid email or password.'), findsOneWidget);
      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.behavior, SnackBarBehavior.floating);
      expect(bar.backgroundColor, const Color(0xFFD9534F));
      expect(find.text('Login'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('success opens Catalog; badge syncs with cart', (tester) async {
      await tester.pumpWidget(loginApp());
      await tester.enterText(find.byKey(const Key('emailField')), kDemoEmail);
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        kDemoPassword,
      );
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('emailField')), findsNothing);
      expect(find.text('Catalog'), findsWidgets);
      expect(find.text(a.title), findsOneWidget);

      await tester.tap(find.text('Add to Cart').first);
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget); // AppBar badge

      await tester.tap(find.byIcon(Icons.shopping_bag_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Total (1 items)'), findsOneWidget);
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(find.text('Your cart is empty'), findsOneWidget);
    });
  });
}
