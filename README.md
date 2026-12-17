# HabitFlow

**Final project for Mobile Development (RMPFlutter 3301): Variant 0 capstone.**

HabitFlow is a Flutter app for habits and fitness with a built-in store. It has a glass-style interface, light and dark themes, a live REST catalog, a shopping cart shared across screens through BLoC, and offline storage that survives a force-quit.

<p>
  <img src="docs/screenshots/login.png" width="160" alt="Login">
  <img src="docs/screenshots/home.png" width="160" alt="Home">
  <img src="docs/screenshots/catalog.png" width="160" alt="Catalog">
  <img src="docs/screenshots/cart.png" width="160" alt="Cart">
  <img src="docs/screenshots/error.png" width="160" alt="Offline error with Retry">
  <img src="docs/screenshots/splash.png" width="160" alt="Splash screen">
</p>

Demo account: `student@narxoz.kz` / `123456`

## Rubric map

| Requirement | Where it is |
| --- | --- |
| Folder separation | `lib/models`, `lib/bloc` + `lib/state` (state layer), `lib/screens`, `lib/widgets`, `lib/services` |
| 3+ connected screens | Login → Shell (Home, Habits, Statistics, Catalog, Profile) → Product details → Cart, Vault, Photo Diary |
| Hero, PageView carousel, Pull-to-Refresh | `catalog_screen.dart` (`Hero`, `RefreshIndicator`), `product_detail_screen.dart` (`PageView.builder`) |
| Centralized store | `CartBloc`, `AuthCubit`, `DiaryCubit` in a `MultiBlocProvider` above `MaterialApp` (`main.dart`) |
| Multi-screen sync | Add to Cart on Details or Catalog updates the cart badge (`CartBadgeButton`) at once |
| `watch` in build, `read` in handlers | `BlocBuilder` / `BlocSelector` / `context.watch` in `build`; `context.read<CartBloc>().add(...)` in `onTap` |
| Live REST API | `ProductService.fetchProducts()`: `GET https://fakestoreapi.com/products` with a 10 s timeout |
| Type-safe `fromJson` | `Product.fromJson`: `(json['price'] as num?)?.toDouble()` |
| Loading → Success → Error + Retry | `LoadState` enum and `_ErrorView` in `catalog_screen.dart` |
| Theme loaded before `runApp()` | `main()` awaits `SharedPreferences` first; `AppState._loadSettings()` reads the theme |
| Cart / notes / habits cached to disk | `CartBloc.onChange` → `jsonEncode` (`cart_items`); notes (`notes_vault_items`); habits (`habits_list`) |
| Kill App & Restart | Theme, cart, habits, notes, diary and login session all come back after a force-quit |
| **Bonus:** `flutter_secure_storage` | `SessionStorage`: the login session lives in the Keychain/KeyStore, so a signed-in user skips Login |
| **Bonus:** Deep linking | `narxoz://store/product/{id}` opens that product (`CFBundleURLTypes` in `Info.plist`, `intent-filter` in `AndroidManifest.xml`, `onGenerateRoute` in `main.dart`, `utils/deep_link.dart`) |
| **Bonus:** Search with debounce | Catalog search filters 400 ms after the last keystroke (`Timer`, `kSearchDebounce`) |
| **Bonus:** App icon and splash | `flutter_launcher_icons` + `flutter_native_splash` from `assets/icon/` |

## Features

- **Login**: `AuthCubit` checks the email and password. A `BlocConsumer` shows a spinner on the button while it checks, a red floating SnackBar on an error, and opens the Catalog on success. The session is stored in secure storage; **Log out** on the Profile screen clears it.
- **Home**: a greeting, today's stats with progress rings, quick-toggle chips for today's habits, and a featured workout card.
- **Habits**: a date strip, a summary card with a progress ring and the habit list. Mark habits done (streaks update), add habits with a custom icon, color and time, or remove them. Habits are saved to disk.
- **Statistics**: workout charts for calories and duration, plus a habit-consistency heatmap.
- **Catalog**: live products from the [Fake Store API](https://fakestoreapi.com/products) as a list or 2-column grid, with real-time search. It shows a spinner while loading and an offline screen with **Retry Connection** if the request fails (no internet, timeout, 404 or 500). Pull down to refresh, swipe left to delete (with Undo), and tap "Add to Cart". The cart button shows a live item-count badge.
- **Product details**: a Hero image transition, a swipeable photo carousel with a page counter and dots, the rating, the description and a sticky "Add to Cart" button. Share shows the product's deep link `narxoz://store/product/{id}`, and opening that link (even when the app is closed) goes straight to the product.
- **Cart**: −/+ quantity buttons, remove, the total price, **Order** and **Clear All**. It is saved to disk, so it survives a restart.
- **Profile**: personal metrics and settings (reminder time, sound, notifications, appearance, experience level, caution areas), all saved with `shared_preferences`.
- **Notes & Settings Vault** (Profile → Notes & Settings Vault): a dark-mode switch, a username field and a notes list stored as JSON.
- **Geotagged Photo Diary** (Profile → Geotagged Photo Diary): take or pick a photo, tag it with the current GPS fix, add a caption and save it to an offline feed.

## Tech stack

- Flutter (Dart SDK `^3.13.2`)
- [`flutter_bloc`](https://pub.dev/packages/flutter_bloc) + [`equatable`](https://pub.dev/packages/equatable) for app state (`CartBloc`, `AuthCubit`, `DiaryCubit`); a `ChangeNotifier` (`AppState`, through `AppScope`) for settings and habits
- [`http`](https://pub.dev/packages/http) for the REST API
- [`shared_preferences`](https://pub.dev/packages/shared_preferences) for offline storage and [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) for the login session
- [`image_picker`](https://pub.dev/packages/image_picker), [`geolocator`](https://pub.dev/packages/geolocator), [`permission_handler`](https://pub.dev/packages/permission_handler) and [`path_provider`](https://pub.dev/packages/path_provider) for the Photo Diary
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) and [`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash) (dev) for the icon and splash
- Custom painters for the progress rings, bar charts and wave graphics

## Project structure

```
lib/
├── main.dart                 # Loads prefs + secure session, then runApp()
├── bloc/                     # State layer (BLoC)
│   ├── auth/                 # AuthCubit + AuthState (Initial/Loading/Success/Error)
│   ├── cart/                 # CartBloc, CartEvent, CartState + CartItem (saved to disk)
│   └── diary/                # DiaryCubit: offline photo diary
├── state/app_state.dart      # AppState (ChangeNotifier): settings, habits, notes
├── models/                   # Product, NoteItem, DiaryEntry (toJson / fromJson)
├── services/                 # ProductService (HTTP), SessionStorage (Keychain),
│                             # LocationService (GPS), MediaService (camera/gallery)
├── screens/                  # Login, Shell, Home, Habits, Statistics, Catalog,
│                             # Product details, Cart, Profile, Vault, Photo Diary
├── widgets/                  # Glass UI, charts, product image, sheets
├── data/sample_data.dart     # Demo stats and workout data
├── theme/app_theme.dart      # Colors, text styles, light/dark themes
└── utils/format.dart         # Formatting helpers
```

## Getting started

Prerequisites: the [Flutter SDK](https://docs.flutter.dev/get-started/install), plus Xcode for iOS or Android Studio for Android.

```bash
git clone https://github.com/Shakhruz-Rakhmatullayev/Final_IOS.git
cd Final_IOS
flutter pub get
flutter run
```

Try the deep link on a running iOS Simulator:

```bash
xcrun simctl openurl booted "narxoz://store/product/3"
```

On Android: `adb shell am start -a android.intent.action.VIEW -d "narxoz://store/product/3"`

Run the tests:

```bash
flutter test
```

To regenerate the icon and splash after changing `assets/icon/`:

```bash
dart run flutter_launcher_icons && dart run flutter_native_splash:create
```

## Implementation notes

### State management: BLoC & Cubit

| Part | Where |
| --- | --- |
| `AuthCubit` with `AuthInitial`, `AuthLoading`, `AuthSuccess(username, email)`, `AuthError(message)` | `lib/bloc/auth/` |
| `login(email, password)`: emits `AuthLoading`, waits 2 seconds, then `AuthSuccess` or `AuthError` | `auth_cubit.dart` |
| `BlocConsumer`: the listener shows the SnackBar and navigates, the builder swaps the button for a spinner | `login_screen.dart` |
| `CartBloc` with `AddProductEvent`, `RemoveProductEvent`, `ClearCartEvent` (plus `DecreaseQuantityEvent` for the − button) | `lib/bloc/cart/` |
| `CartState(items, totalPrice, count)` | `cart_state.dart` |
| Live badge on the cart button: `BlocBuilder<CartBloc, CartState>` with `buildWhen` on `count` | `CartBadgeButton` in `cart_screen.dart` |
| Cart screen: remove buttons, total price, Clear All | `cart_screen.dart` |
| Tests | `test/lw12_bloc_test.dart` |

**BlocListener vs BlocBuilder.** `BlocBuilder` returns widgets. Flutter may call it many times for the same state, so it must not have side effects. `BlocListener` runs a callback once for each new state and draws nothing, so it is the place for one-time actions such as a SnackBar, navigation or a dialog. `BlocConsumer` combines the two: a `listener` plus a `builder`.

**Why Equatable.** BLoC does not emit a new state that is `==` to the current one. Without Equatable, `==` compares object identity, so two `AuthError('x')` objects would count as different and every emit would rebuild. With `props`, states that hold the same data are equal. That skips useless rebuilds, lets `buildWhen` compare old and new values, and makes tests like `expect(state, const AuthLoading())` work. This is also why `login()` always emits `AuthLoading` first: two identical errors in a row would otherwise be deduplicated and the second SnackBar would never show.

### Geotagged Photo Diary

| Part | Where |
| --- | --- |
| Android permissions: `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `READ_MEDIA_IMAGES` | `android/app/src/main/AndroidManifest.xml` |
| iOS keys: `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription` | `ios/Runner/Info.plist` |
| GPS off: a dialog with an "Open Settings" button that calls `Geolocator.openLocationSettings()` | `photo_diary_screen.dart` |
| `checkPermission()`, then `requestPermission()`, then `getCurrentPosition` with `LocationAccuracy.high` | `location_service.dart` |
| Camera permission through `permission_handler`, then `pickImage(imageQuality: 80, maxWidth: 1080)` | `media_service.dart` |
| Camera and Gallery buttons, plus a bottom sheet when you tap the preview | `photo_diary_screen.dart` |
| Preview with `ClipRRect` and `Image.file(File(path))`, or a camera icon when there is no photo | `_PhotoPreview` |
| Spinner while getting a GPS fix, which also starts automatically after a photo is picked | `_LocationPanel` |
| Caption, Save Entry, and a scrollable feed showing thumbnail, caption, coordinates and time | `photo_diary_screen.dart`, `DiaryCubit` |
| Tests that use fake GPS and camera services | `test/lw13_photo_diary_test.dart` |

`getCurrentPosition(desiredAccuracy: LocationAccuracy.high)` is deprecated in geolocator 14. The app passes `locationSettings: LocationSettings(accuracy: LocationAccuracy.high)` instead, which does the same thing.

Photos from `image_picker` land in a temporary cache folder that the OS may clear. When you save an entry, the photo is copied to the app's documents folder (`path_provider`), so the offline diary keeps working.

**Why `NSCameraUsageDescription` is mandatory on iOS.** iOS protects the camera, photos and location. Before it shows the permission dialog, iOS reads the usage-description string from `Info.plist` and displays it to the user. If the key is missing, iOS does not show a dialog: it **terminates the app immediately** (a privacy crash) as soon as the camera is accessed. App Store review also rejects builds that use the camera without a clear reason. The user can only answer once. After that, the choice can be changed only in Settings.

**What happens when a user selects "Don't ask again" on Android.** The permission becomes *permanently denied*. Later calls to `request()` return at once without showing a dialog, because the system blocks it. Since Android 11, denying twice has the same effect. The app has to notice this (`status.isPermanentlyDenied` / `LocationPermission.deniedForever`), keep working without the feature instead of crashing, explain what's needed, and send the user to the app's settings page (`openAppSettings()`) to turn the permission back on. This app does that with a red SnackBar that has a **SETTINGS** button.

