import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/app/router/app_router.dart';
import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/features/auth/application/controllers/auth_flow_controller.dart';
import 'package:sone_see_yar/features/auth/application/controllers/otp_countdown_controller.dart';
import 'package:sone_see_yar/features/auth/application/providers/auth_providers.dart';
import 'package:sone_see_yar/features/auth/application/services/google_id_token_service.dart';
import 'package:sone_see_yar/features/auth/data/models/region_tree_dto.dart';
import 'package:sone_see_yar/features/auth/domain/entities/auth_session.dart';
import 'package:sone_see_yar/features/auth/presentation/pages/login_page.dart';
import 'package:sone_see_yar/features/auth/presentation/widgets/auth_panel.dart';
import 'package:sone_see_yar/features/pages/domain/entities/static_page.dart';
import 'package:sone_see_yar/features/profile/application/providers/profile_providers.dart';
import 'package:sone_see_yar/features/system/application/controllers/system_controller.dart';
import 'package:sone_see_yar/shared/providers/language.dart';
import 'package:sone_see_yar/shared/providers/theme.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_backdrop.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_banner.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';

import 'auth_controllers_test.dart'
    show
        FakeAuthRepository,
        FakeProfileRepository,
        FakePushSync,
        FakeTokenStore;

class _DarkThemeController extends ThemeModeController {
  @override
  ThemeMode build() => ThemeMode.dark;
  @override
  Future<void> toggle() async {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  @override
  Future<void> setDark(bool dark) async {
    state = dark ? ThemeMode.dark : ThemeMode.light;
  }
}

class _MyLanguage extends Language {
  @override
  String build() => 'my';
}

Dio _mockDio() {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final Object data = switch (options.path) {
          'home' => {'featured': []},
          'config' => {
            'app': {
              'name': 'Sone See Yar',
              'min_supported_app_version': '1.0.0',
              'latest_app_version': '1.0.0',
              'update_url': null,
              'force_update_message': '',
            },
            'maintenance': {'enabled': false, 'message': ''},
            'locales': {
              'supported': ['my', 'en'],
              'default': 'en',
              'current': 'en',
            },
            'features': {
              'chat_enabled': true,
              'require_login_to_call': true,
              'billing_enabled': false,
            },
            'uploads': {
              'max_listing_images': 4,
              'max_image_size_kb': 10240,
              'allowed_image_types': ['jpg', 'png'],
            },
          },
          _ => [],
        };
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {'success': true, 'data': data},
          ),
        );
      },
    ),
  );
  return dio;
}

final _tree = [
  const RegionNode(
    id: 1,
    slug: 'yangon',
    name: 'Yangon',
    districts: [
      DistrictNode(
        id: 2,
        slug: 'yangon-district',
        name: 'City',
        townships: [TownshipNode(id: 3, slug: 'town', name: 'Town')],
      ),
    ],
  ),
];

class FakeGoogleIdTokens implements GoogleIdTokenService {
  FakeGoogleIdTokens([this.token = 'firebase-id-token']);

  String? token;
  Object? error;
  int calls = 0;

  @override
  Future<String?> obtainFirebaseIdToken() async {
    calls++;
    if (error != null) throw error!;
    return token;
  }
}

ProviderContainer _container({
  FakeAuthRepository? repo,
  FakeTokenStore? store,
  FakePushSync? push,
  FakeGoogleIdTokens? google,
  AuthenticationConfig? authentication = const AuthenticationConfig(),
  String initialLocation = '/login',
  List<Override> overrides = const [],
}) {
  final container = ProviderContainer(
    overrides: [
      initialLocationProvider.overrideWithValue(initialLocation),
      apiClientProvider.overrideWith((ref) {
        final dio = _mockDio();
        ref.onDispose(() => dio.close(force: true));
        return dio;
      }),
      tokenStoreProvider.overrideWithValue(store ?? FakeTokenStore()),
      authRepositoryProvider.overrideWithValue(repo ?? FakeAuthRepository()),
      googleIdTokenProvider.overrideWithValue(google ?? FakeGoogleIdTokens()),
      if (authentication != null)
        authenticationConfigProvider.overrideWithValue(authentication),
      profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      pushTokenSyncProvider.overrideWithValue(push ?? FakePushSync()),
      regionsTreeProvider.overrideWith((ref) async => _tree),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _finish(
  WidgetTester tester,
  List<ProviderContainer> containers,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
  for (final container in containers) {
    container.dispose();
  }
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _pumpApp(
  WidgetTester tester,
  ProviderContainer container, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SoneSeeYarApp(),
    ),
  );
  await tester.pumpAndSettle();
}

String _path(ProviderContainer container) =>
    container.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

Uri _uri(ProviderContainer container) =>
    container.read(routerProvider).routerDelegate.currentConfiguration.uri;

Future<void> _go(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  container.read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login renders visible liquid glass, no demo copy or nav', (
    tester,
  ) async {
    final container = _container();
    await _pumpApp(tester, container);
    await _go(tester, container, '/login');

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is AuthWavePainter,
      ),
      findsOneWidget,
    );
    expect(find.byType(GlassPrimaryButton), findsOneWidget);
    expect(find.byType(AuthPanel), findsOneWidget);
    expect(find.text('Sone See Yar'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Mobile number'), findsNothing);
    expect(find.text('English'), findsOneWidget);
    expect(find.byType(ActionBar), findsNothing);
    expect(find.text('246810'), findsNothing);
    expect(find.text('Fill sample details'), findsNothing);
    expect(find.text('Demo only. Please use sample details.'), findsNothing);
    expect(find.textContaining('official site'), findsNothing);
    await _finish(tester, [container]);
  });

  testWidgets('login validation, email normalization, eye toggle and errors', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final repo = FakeAuthRepository();
    final container = _container(repo: repo);
    await _pumpApp(tester, container);
    await _go(tester, container, '/login');

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(repo.calls, isEmpty);

    await tester.enterText(find.byType(TextField).at(0), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(1), 'wrong-pass');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(repo.calls, isEmpty);

    expect(find.bySemanticsLabel('Show password'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.eye));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Hide password'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
      isFalse,
    );
    await tester.tap(find.byIcon(LucideIcons.eyeOff));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
      isTrue,
    );

    repo.errors['login'] = [
      const AppFailure(
        FailureKind.unauthorized,
        status: 401,
        code: 'INVALID_CREDENTIALS',
        message: 'The sign-in details or password are incorrect.',
      ),
    ];
    await tester.enterText(find.byType(TextField).at(0), 'Aung@Example.com');
    await tester.enterText(find.byType(TextField).at(1), 'wrong-pass');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(repo.lastLogin!.email, 'aung@example.com');
    expect(repo.lastLogin!.phone, isNull);
    expect(
      find.text('The sign-in details or password are incorrect.'),
      findsOneWidget,
    );
    expect(
      container.read(sessionProvider).status,
      isNot(SessionStatus.authenticated),
    );
    expect(container.read(tokenStoreProvider).read(), completion(isNull));
    semantics.dispose();
    await _finish(tester, [container]);
  });

  testWidgets('phone login appears only when config enables phone auth', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final container = _container(
      repo: repo,
      authentication: const AuthenticationConfig(phoneEnabled: true),
    );
    await _pumpApp(tester, container);
    await _go(tester, container, '/login');

    expect(find.text('Email'), findsWidgets);
    expect(find.text('Phone'), findsOneWidget);
    await tester.tap(find.text('Phone'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile number'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '09791234567');
    await tester.pump();
    final phoneField = tester.widget<TextField>(find.byType(TextField).at(0));
    expect(phoneField.controller!.text, '791 234 567');
    await tester.enterText(find.byType(TextField).at(1), 'secret-pass');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(repo.lastLogin!.phone, '+959791234567');
    expect(repo.lastLogin!.email, isNull);
    await _finish(tester, [container]);
  });

  testWidgets('login loading disables CTA and success navigates to next/home', (
    tester,
  ) async {
    final repo = FakeAuthRepository()
      ..loginCompleter = Completer<AuthSession>();
    final store = FakeTokenStore();
    final container = _container(repo: repo, store: store);
    await _pumpApp(tester, container);
    await _go(tester, container, '/login');

    await tester.enterText(find.byType(TextField).at(0), 'aung@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret-pass');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(
      tester
          .widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton))
          .onPressed,
      isNull,
    );
    expect(repo.calls.where((c) => c == 'login'), hasLength(1));

    repo.loginCompleter!.complete(repo.session);
    await tester.pumpAndSettle();
    expect(_path(container), '/');
    expect(store.value, 'token-1');
    expect(container.read(sessionProvider).status, SessionStatus.authenticated);
    await _finish(tester, [container]);
  });

  testWidgets('login reason notices and rate-limit countdown', (tester) async {
    final repo = FakeAuthRepository();
    repo.errors['login'] = [
      const AppFailure(
        FailureKind.rateLimited,
        status: 429,
        code: 'RATE_LIMITED',
        message: 'Too many attempts.',
        details: {'retry_after': 2},
      ),
    ];
    final container = _container(repo: repo);
    await _pumpApp(tester, container);
    await _go(tester, container, '/login?reason=logged_out');
    expect(find.text('You have been logged out.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'aung@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret-pass');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Try again in 00:02'), findsOneWidget);
    expect(
      tester
          .widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton))
          .onPressed,
      isNull,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Try again in 00:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(
      tester
          .widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton))
          .onPressed,
      isNotNull,
    );
    await _finish(tester, [container]);
  });

  testWidgets('guest guard returns to safe next and rejects unsafe next', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final container = _container(repo: repo);
    await _pumpApp(tester, container);
    container.read(routerProvider).go('/favorites');
    await tester.pumpAndSettle();
    expect(_path(container), '/login');
    expect(_uri(container).queryParameters['next'], '/favorites');

    await tester.enterText(find.byType(TextField).at(0), 'aung@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret-pass');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(_path(container), '/favorites');

    final container2 = _container(repo: FakeAuthRepository());
    await _pumpApp(tester, container2);
    await _go(tester, container2, '/login?next=https%3A%2F%2Fevil.example');
    await tester.enterText(find.byType(TextField).at(0), 'aung@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret-pass');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(_path(container2), '/');
    await _finish(tester, [container, container2]);
  });

  testWidgets(
    'register wizard: progress, OTP countdown, details and business fields',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final repo = FakeAuthRepository();
      final container = _container(repo: repo);
      await _pumpApp(tester, container);
      await _go(tester, container, '/register');

      expect(find.byType(AuthProgressBar), findsOneWidget);
      expect(find.bySemanticsLabel('Registration progress'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(
        find.textContaining(
          'We will send a 6-digit code to your email. It expires in 10 minutes.',
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).at(0), 'Aung@Example.com');
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(repo.lastRegistrationEmail, 'aung@example.com');
      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text('6-digit code'), findsOneWidget);
      expect(find.textContaining('Resend in '), findsOneWidget);
      expect(find.textContaining('Code expires in '), findsOneWidget);
      expect(find.textContaining('aung@example.com'), findsWidgets);

      await tester.tap(find.text('Change email'));
      await tester.pumpAndSettle();
      expect(find.text('Create account'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        'Aung@Example.com',
      );

      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '123456');
      await tester.tap(find.text('Verify code'));
      await tester.pumpAndSettle();
      expect(repo.lastVerifiedEmail, 'aung@example.com');
      expect(
        find.text('Almost done. Tell us your name and choose a password.'),
        findsOneWidget,
      );
      expect(find.text('Account type'), findsOneWidget);
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Shop address'), findsNothing);
      expect(find.textContaining('Complete within '), findsOneWidget);

      await tester.tap(find.text('Business'));
      await tester.pumpAndSettle();
      expect(find.text('Shop address'), findsOneWidget);
      expect(find.text('Opening hours (optional)'), findsOneWidget);
      expect(find.text('About the business (optional)'), findsOneWidget);
      expect(find.text('Verified email'), findsOneWidget);
      expect(find.text('Shop contact number'), findsNothing);

      await tester.ensureVisible(find.byType(DropdownButton<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yangon').last);
      await tester.pumpAndSettle();
      expect(container.read(authFlowControllerProvider).draft.regionId, 1);

      await tester.ensureVisible(find.byType(DropdownButton<int>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<int>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('City').last);
      await tester.pumpAndSettle();
      expect(container.read(authFlowControllerProvider).draft.districtId, 2);

      await tester.ensureVisible(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Town').last);
      await tester.pumpAndSettle();
      expect(container.read(authFlowControllerProvider).draft.township, 'town');

      await tester.ensureVisible(find.text('Create account').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account').last);
      await tester.pumpAndSettle();
      expect(find.text('Enter your name (2–100 characters).'), findsOneWidget);
      expect(find.text('Use at least 8 characters.'), findsWidgets);
      expect(find.text('Enter your shop address.'), findsOneWidget);
      semantics.dispose();
      await _finish(tester, [container]);
    },
  );

  testWidgets('forgot password anti-enumeration copy and done screen', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final container = _container(repo: repo);
    await _pumpApp(tester, container);
    await _go(tester, container, '/forgot-password');

    expect(find.text('Reset password'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Aung@Example.com');
    await tester.tap(find.text('Get code'));
    await tester.pumpAndSettle();
    expect(repo.lastResetEmail, 'aung@example.com');
    expect(find.text('Verify your email'), findsOneWidget);
    expect(
      find.textContaining('If aung@example.com has an account'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.tap(find.text('Verify code'));
    await tester.pumpAndSettle();
    expect(find.text('New password'), findsWidgets);
    expect(find.text('Confirm password'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'new-secret-pass');
    await tester.enterText(find.byType(TextField).at(1), 'new-secret-pass');
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();
    expect(repo.lastResetToken, 'email-reset-token');
    expect(repo.lastResetPassword, 'new-secret-pass');
    expect(repo.calls, contains('resetEmailPassword'));
    expect(find.text('Password changed'), findsOneWidget);
    expect(
      find.text(
        'Your password has been changed. Please log in again on all devices.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Reset preview complete'), findsNothing);
    expect(find.textContaining('Your real account password'), findsNothing);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(_path(container), '/login');
    expect(_uri(container).queryParameters['reason'], 'password_changed');
    expect(
      find.text('Your password has been changed. Please log in again.'),
      findsOneWidget,
    );
    await _finish(tester, [container]);
  });

  testWidgets('Google login follows config and sends the Firebase ID token', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final google = FakeGoogleIdTokens('firebase-id-token');
    final store = FakeTokenStore();
    final container = _container(
      repo: repo,
      store: store,
      google: google,
      authentication: const AuthenticationConfig(googleEnabled: true),
    );
    await _pumpApp(tester, container);
    await _go(tester, container, '/login');

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Mobile number'), findsNothing);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('or'), findsOneWidget);
    expect(find.text('Phone'), findsNothing);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(google.calls, 1);
    expect(repo.calls, contains('loginWithGoogle'));
    expect(repo.lastGoogleIdToken, 'firebase-id-token');
    expect(store.value, 'token-1');
    expect(container.read(sessionProvider).status, SessionStatus.authenticated);
    expect(_path(container), '/');
    await _finish(tester, [container]);
  });

  testWidgets('Google cancellation stays quiet and failures show a banner', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final google = FakeGoogleIdTokens(null);
    final container = _container(
      repo: repo,
      google: google,
      authentication: const AuthenticationConfig(googleEnabled: true),
    );
    await _pumpApp(tester, container);
    await _go(tester, container, '/login');
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    expect(find.byType(GlassBanner), findsNothing);

    google.token = 'firebase-id-token';
    repo.errors['loginWithGoogle'] = [
      const AppFailure(
        FailureKind.conflict,
        status: 409,
        code: 'ACCOUNT_LINK_REQUIRED',
        message:
            'Sign in to the existing account and link Google from Settings.',
      ),
    ];
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Sign in to the existing account and link Google from Settings.',
      ),
      findsOneWidget,
    );
    expect(
      container.read(sessionProvider).status,
      isNot(SessionStatus.authenticated),
    );
    await _finish(tester, [container]);
  });

  testWidgets('Google-only and disabled auth configs hide password flows', (
    tester,
  ) async {
    final googleOnly = _container(
      authentication: const AuthenticationConfig(
        emailEnabled: false,
        googleEnabled: true,
      ),
    );
    await _pumpApp(tester, googleOnly);
    await _go(tester, googleOnly, '/login');
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Password'), findsNothing);
    expect(find.text('Forgot password?'), findsNothing);
    expect(find.text('Sign in'), findsNothing);

    await _go(tester, googleOnly, '/register');
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Send code'), findsNothing);
    expect(
      find.text(
        'No sign-in methods are available right now. Please try again later.',
      ),
      findsNothing,
    );

    await _go(tester, googleOnly, '/forgot-password');
    expect(
      find.text(
        'No sign-in methods are available right now. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(find.text('Get code'), findsNothing);
    await _finish(tester, [googleOnly]);

    final disabled = _container(
      authentication: const AuthenticationConfig(emailEnabled: false),
    );
    await _pumpApp(tester, disabled);
    await _go(tester, disabled, '/login');
    expect(
      find.text(
        'No sign-in methods are available right now. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsNothing);
    expect(find.text('Create account'), findsNothing);
    await _finish(tester, [disabled]);
  });

  testWidgets('auth pages refetch config when opened and apply changes', (
    tester,
  ) async {
    var calls = 0;
    final configs = [
      const AuthenticationConfig(emailEnabled: true),
      const AuthenticationConfig(emailEnabled: false, phoneEnabled: true),
      const AuthenticationConfig(
        emailEnabled: true,
        phoneEnabled: true,
        googleEnabled: true,
      ),
      const AuthenticationConfig(emailEnabled: true, googleEnabled: true),
    ];
    final container = _container(
      authentication: null,
      initialLocation: '/',
      overrides: [
        appConfigProvider.overrideWith((ref) async {
          final index = calls < configs.length ? calls : configs.length - 1;
          calls++;
          return AppConfig(authentication: configs[index]);
        }),
      ],
    );
    await _pumpApp(tester, container);
    expect(calls, 1);

    await _go(tester, container, '/login');
    expect(calls, 2);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Email'), findsNothing);

    await _go(tester, container, '/register');
    expect(calls, 3);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);

    await _go(tester, container, '/forgot-password');
    expect(calls, 4);
    expect(find.text('Email'), findsWidgets);
    expect(find.text('Mobile number'), findsNothing);
    expect(find.text('Continue with Google'), findsNothing);
    await _finish(tester, [container]);
  });

  testWidgets('phone registration and reset stay available when enabled', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final container = _container(
      repo: repo,
      authentication: const AuthenticationConfig(
        emailEnabled: false,
        phoneEnabled: true,
      ),
    );
    await _pumpApp(tester, container);
    await _go(tester, container, '/register');
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Email'), findsNothing);
    expect(
      find.textContaining('We will send a verification code by SMS.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).at(0), '09791234567');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(repo.lastRegistrationOtpPhone, '+959791234567');
    expect(find.text('Verify your number'), findsOneWidget);

    await _go(tester, container, '/forgot-password');
    expect(find.text('Mobile number'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '09791234567');
    await tester.tap(find.text('Get code'));
    await tester.pumpAndSettle();
    expect(repo.lastResetOtpPhone, '+959791234567');
    expect(
      find.textContaining('If +959791234567 has an account'),
      findsOneWidget,
    );
    await _finish(tester, [container]);
  });

  testWidgets('language picker switches EN/MY/ZH and dark tokens apply', (
    tester,
  ) async {
    final container = _container();
    await _pumpApp(tester, container);
    await _go(tester, container, '/login');
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-my')));
    await tester.pumpAndSettle();
    expect(find.text('ပြန်လည်ကြိုဆိုပါတယ်'), findsOneWidget);
    await tester.tap(find.text('မြန်မာ'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-zh')));
    await tester.pumpAndSettle();
    expect(find.text('欢迎回来'), findsOneWidget);
    expect(find.text('简体中文'), findsOneWidget);

    final darkContainer = _container(
      overrides: [themeModeProvider.overrideWith(_DarkThemeController.new)],
    );
    await _pumpApp(tester, darkContainer);
    await _go(tester, darkContainer, '/login');
    final element = tester.element(find.byType(LoginPage));
    expect(Theme.of(element).brightness, Brightness.dark);
    expect(AppPalette.of(element).isDark, isTrue);
    expect(find.byType(BackdropFilter), findsWidgets);
    await _finish(tester, [container, darkContainer]);
  });

  testWidgets('Myanmar layout fits 360x640 without overflow', (tester) async {
    final container = _container(
      overrides: [languageProvider.overrideWith(_MyLanguage.new)],
    );
    await _pumpApp(tester, container, size: const Size(360, 640));
    await _go(tester, container, '/login');
    expect(find.text('ပြန်လည်ကြိုဆိုပါတယ်'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _finish(tester, [container]);
  });

  testWidgets('all auth methods fit a small Myanmar screen', (tester) async {
    final container = _container(
      authentication: const AuthenticationConfig(
        phoneEnabled: true,
        googleEnabled: true,
      ),
      overrides: [languageProvider.overrideWith(_MyLanguage.new)],
    );
    await _pumpApp(tester, container, size: const Size(360, 640));
    await _go(tester, container, '/login');
    expect(find.text('အီးမေးလ်'), findsWidgets);
    expect(find.text('ဖုန်း'), findsOneWidget);
    expect(find.text('Google ဖြင့် ဆက်လုပ်မည်'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _go(tester, container, '/register');
    expect(find.text('အီးမေးလ်'), findsWidgets);
    expect(find.text('Google ဖြင့် ဆက်လုပ်မည်'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _go(tester, container, '/forgot-password');
    expect(find.text('အီးမေးလ်'), findsWidgets);
    expect(find.text('Google ဖြင့် ဆက်လုပ်မည်'), findsNothing);
    expect(tester.takeException(), isNull);
    await _finish(tester, [container]);
  });

  testWidgets('guest public profile and private guards', (tester) async {
    final container = _container();
    await _pumpApp(tester, container);
    await _go(tester, container, '/profile');
    expect(_path(container), '/profile');
    expect(find.text('Sign in'), findsOneWidget);
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    final pushedUri = container.read(routerProvider).state.uri;
    expect(pushedUri.path, '/login');
    expect(pushedUri.queryParameters['next'], '/favorites');

    await _go(tester, container, '/profile');
    expect(find.text('Seller dashboard'), findsNothing);
    await tester.tap(find.text('My listings'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(
      container.read(routerProvider).state.uri.queryParameters['next'],
      '/profile?tab=public',
    );

    for (final pair in {
      '/alerts': '/alerts',
      '/chat': '/chat',
      '/publish': '/publish',
      '/sell': '/sell',
      '/profile/settings': '/profile/settings',
    }.entries) {
      container.read(routerProvider).go(pair.key);
      await tester.pumpAndSettle();
      expect(_path(container), '/login', reason: pair.key);
      expect(
        _uri(container).queryParameters['next'],
        pair.value,
        reason: pair.key,
      );
    }
    await _finish(tester, [container]);
  });

  testWidgets('authenticated aliases and auth guest redirects', (tester) async {
    final container = _container(store: FakeTokenStore('token'));
    await container.read(sessionProvider.notifier).save('token');
    await _pumpApp(tester, container);

    final redirects = <String, String>{
      '/home': '/',
      '/login': '/',
      '/login?next=https%3A%2F%2Fevil.example': '/',
      '/login?next=%2Ffavorites': '/favorites',
      '/register': '/',
      '/forgot-password': '/',
      '/notifications': '/alerts',
      '/settings': '/alerts/settings',
      '/orders': '/profile/orders',
      '/devices': '/profile/devices',
      '/dashboard': '/profile/dashboard',
      '/shop': '/profile/shop',
      '/my_listings': '/profile',
      '/featured': '/profile',
      '/messages': '/chat',
      '/sell': '/publish',
      '/messages/abc': '/chat/abc',
      '/pages/terms': '/pages/terms',
      '/shops/demo': '/shops/demo',
      '/listings/123': '/listings/123',
    };
    for (final entry in redirects.entries) {
      container.read(routerProvider).go(entry.key);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_path(container), entry.value, reason: entry.key);
    }
    await _finish(tester, [container]);
  });

  testWidgets('session expiry, suspension and logout redirect to login', (
    tester,
  ) async {
    final container = _container(store: FakeTokenStore('token'));
    await container.read(sessionProvider.notifier).save('token');
    await _pumpApp(tester, container);
    await _go(tester, container, '/favorites');
    expect(_path(container), '/favorites');

    await container
        .read(sessionProvider.notifier)
        .expire(reason: 'session_expired', next: '/favorites');
    await tester.pumpAndSettle();
    expect(_path(container), '/login');
    expect(_uri(container).queryParameters['next'], '/favorites');
    expect(_uri(container).queryParameters['reason'], 'session_expired');
    expect(find.text('Please log in to continue.'), findsOneWidget);

    final container2 = _container(store: FakeTokenStore('token'));
    await container2.read(sessionProvider.notifier).save('token');
    await _pumpApp(tester, container2);
    await container2
        .read(sessionProvider.notifier)
        .expire(
          reason: 'suspended',
          message: 'Your account has been suspended. Please contact support.',
          force: true,
        );
    await tester.pumpAndSettle();
    expect(_path(container2), '/login');
    expect(_uri(container2).queryParameters['reason'], 'suspended');
    expect(
      find.text('Your account has been suspended. Please contact support.'),
      findsOneWidget,
    );
    await _finish(tester, [container, container2]);
  });

  testWidgets('OTP countdown ticks, clamps and cancels on dispose', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final sub = container.listen(otpCountdownProvider, (_, _) {});
    addTearDown(sub.close);
    final countdown = container.read(otpCountdownProvider.notifier);
    expect(sub, isNotNull);

    countdown.start(resendAfter: 2, expiresIn: 3);
    expect(container.read(otpCountdownProvider).resendRemaining, 2);
    expect(container.read(otpCountdownProvider).expiresRemaining, 3);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(otpCountdownProvider).resendRemaining, 1);
    expect(container.read(otpCountdownProvider).expiresRemaining, 2);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(otpCountdownProvider).resendRemaining, 0);
    expect(container.read(otpCountdownProvider).expiresRemaining, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(otpCountdownProvider).expiresRemaining, 0);

    countdown.startTokenExpiry(2);
    expect(container.read(otpCountdownProvider).tokenRemaining, 2);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(otpCountdownProvider).tokenRemaining, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(otpCountdownProvider).tokenRemaining, 0);

    countdown.start(resendAfter: 5, expiresIn: 5);
    countdown.startResendOnly(2);
    expect(container.read(otpCountdownProvider).resendRemaining, 2);
    expect(container.read(otpCountdownProvider).expiresRemaining, 5);
    countdown.startVerifyOnly(1);
    expect(container.read(otpCountdownProvider).canVerify, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(otpCountdownProvider).canVerify, isTrue);
    countdown.stop();
    expect(container.read(otpCountdownProvider).resendRemaining, 0);
    await tester.pump(const Duration(seconds: 3));
    await _finish(tester, [container]);
  });
}
