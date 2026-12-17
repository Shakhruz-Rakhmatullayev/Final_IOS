import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bloc/auth/auth_cubit.dart';
import 'bloc/cart/cart_bloc.dart';
import 'bloc/diary/diary_cubit.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';
import 'services/location_service.dart';
import 'services/media_service.dart';
import 'services/product_service.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  runApp(
    HabitflowApp(
      state: AppState(prefs: prefs),
      prefs: prefs,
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
            BlocProvider(create: (_) => authCubit ?? AuthCubit()),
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
              home: requireLogin ? const LoginScreen() : const AppShell(),
            ),
          ),
        ),
      ),
    );
  }
}
