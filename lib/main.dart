import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bloc/auth/auth_cubit.dart';
import 'bloc/cart/cart_bloc.dart';
import 'bloc/diary/diary_cubit.dart';
import 'screens/deep_link_product_screen.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';
import 'services/location_service.dart';
import 'services/media_service.dart';
import 'services/product_service.dart';
import 'services/session_storage.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'utils/deep_link.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  // Everything the first frame needs is read from disk BEFORE runApp(), so
  // the saved theme, cart, habits and session are there on a cold start.
  final prefs = await SharedPreferences.getInstance();
  final session = SessionStorage();
  final savedEmail = await session.readEmail();
  runApp(
    HabitflowApp(
      state: AppState(prefs: prefs),
      prefs: prefs,
      sessionStorage: session,
      savedEmail: savedEmail,
    ),
  );
}

class HabitflowApp extends StatelessWidget {
  const HabitflowApp({
    super.key,
    required this.state,
    this.productService,
    this.requireLogin = true,
    this.authCubit,
    this.prefs,
    this.locationService,
    this.mediaService,
    this.sessionStorage,
    this.savedEmail,
  });

  final AppState state;

  /// Injected in tests with a mock HTTP client; the real API otherwise.
  final ProductService? productService;

  /// Starts on the Login screen; tests of the other screens turn this off.
  final bool requireLogin;

  /// Injected in tests (e.g. with a shorter delay).
  final AuthCubit? authCubit;

  /// Storage for the offline photo diary (null in most tests).
  final SharedPreferences? prefs;

  /// GPS and camera/gallery access; fakes are injected in tests.
  final LocationService? locationService;
  final MediaService? mediaService;

  /// Encrypted session storage and the email read from it at startup.
  final SessionStorage? sessionStorage;
  final String? savedEmail;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: state,
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ProductService>(
            create: (_) => productService ?? ProductService(),
          ),
          RepositoryProvider<LocationService>(
            create: (_) => locationService ?? const LocationService(),
          ),
          RepositoryProvider<MediaService>(
            create: (_) => mediaService ?? MediaService(),
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) =>
                  authCubit ??
                  AuthCubit(session: sessionStorage, savedEmail: savedEmail),
            ),
            BlocProvider(create: (_) => CartBloc(prefs: prefs)),
            BlocProvider(create: (_) => DiaryCubit(prefs: prefs)),
          ],
          child: ListenableBuilder(
            listenable: state,
            builder: (context, _) => MaterialApp(
              title: 'Habitflow',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: state.themeMode,
              home: requireLogin && savedEmail == null
                  ? const LoginScreen()
                  : const AppShell(),
              // Deep links: iOS/Android pass narxoz://store/product/{id} to
              // the Navigator as a route name, and this opens that product.
              onGenerateRoute: (settings) {
                final id = productIdFromLink(settings.name);
                if (id == null) return null;
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => DeepLinkProductScreen(productId: id),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
