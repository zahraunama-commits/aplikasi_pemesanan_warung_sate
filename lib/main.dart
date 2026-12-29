import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/firebase_options.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/screens/admin/admin_home_page.dart';
import 'package:flutter_kelompok_keren/screens/auth/login_page.dart';
import 'package:flutter_kelompok_keren/screens/customer/customer_home_page.dart';
import 'package:flutter_kelompok_keren/screens/onboarding/onboarding_screen.dart';
import 'package:flutter_kelompok_keren/screens/onboarding/splash_screen.dart';
import 'package:flutter_kelompok_keren/services/auth_service.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? initError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Gagal inisialisasi Firebase: $e');
    initError =
        'Gagal menghubungkan aplikasi ke Firebase. Pastikan konfigurasi proyek sudah benar.';
  }

  runApp(WarungSateApp(initError: initError));
}

ThemeData _buildAppTheme() {
  const background = SateKuColors.cream;
  const surface = Colors.white;
  const inputFill = Colors.white;
  const border = SateKuColors.softOrangeBorder;
  const primaryOrange = SateKuColors.satayOrange;
  const peanutBrown = SateKuColors.peanutBrown;
  const goldenYellow = SateKuColors.goldenYellow;
  const onPrimary = Colors.white;
  const textPrimary = SateKuColors.darkBrown;
  const textMuted = SateKuColors.textSecondary;
  const errorColor = SateKuColors.errorRust;
  const errorContainer = SateKuColors.errorTint;

  const colorScheme = ColorScheme.light(
    primary: primaryOrange,
    onPrimary: onPrimary,
    primaryContainer: SateKuColors.warmTint,
    onPrimaryContainer: SateKuColors.darkBrown,
    secondary: goldenYellow,
    onSecondary: textPrimary,
    secondaryContainer: Color(0xFFFFF0C7),
    onSecondaryContainer: SateKuColors.darkBrown,
    tertiary: peanutBrown,
    onTertiary: Colors.white,
    surface: surface,
    onSurface: textPrimary,
    onSurfaceVariant: textMuted,
    error: errorColor,
    onError: Colors.white,
    errorContainer: errorContainer,
    onErrorContainer: SateKuColors.darkBrown,
    outline: border,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: background,
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryOrange,
      foregroundColor: onPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: onPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
      iconTheme: IconThemeData(color: onPrimary),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputFill,
      labelStyle: const TextStyle(color: textMuted),
      hintStyle: TextStyle(color: textMuted.withValues(alpha: 0.78)),
      prefixIconColor: peanutBrown,
      suffixIconColor: peanutBrown,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: primaryOrange, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: errorColor, width: 1.6),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: border.withValues(alpha: 0.6)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryOrange,
        foregroundColor: onPrimary,
        disabledBackgroundColor: const Color(0xFFE7D3BE),
        disabledForegroundColor: textMuted,
        elevation: 0,
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.15,
        ),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: peanutBrown,
        side: const BorderSide(color: Color(0xFFDFB891)),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryOrange,
        disabledForegroundColor: textMuted.withValues(alpha: 0.6),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primaryOrange,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: SateKuColors.warmTint,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: primaryOrange);
        }
        return const IconThemeData(color: textMuted);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            color: primaryOrange,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          );
        }
        return const TextStyle(
          color: textMuted,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        );
      }),
    ),
    dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: textPrimary,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

class WarungSateApp extends StatefulWidget {
  const WarungSateApp({super.key, this.initError});

  final String? initError;

  @override
  State<WarungSateApp> createState() => _WarungSateAppState();
}

class _WarungSateAppState extends State<WarungSateApp> {
  AuthService? _authService;

  @override
  void initState() {
    super.initState();
    if (widget.initError == null) {
      _authService = AuthService();
    }
  }

  @override
  void dispose() {
    _authService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SateKu - Warung Sate Ayam Annie',
      debugShowCheckedModeBanner: false,
      theme: _buildAppTheme(),
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 460;
            if (!isWide) return child;
            return ColoredBox(
              color: const Color(0xFFEFE2CC),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 430),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: SateKuColors.cream,
                    boxShadow: [
                      BoxShadow(
                        color: SateKuColors.darkBrown.withValues(alpha: 0.14),
                        blurRadius: 28,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            );
          },
        );
      },
      home: widget.initError != null
          ? _CenteredMessageScreen(
              icon: Icons.cloud_off_rounded,
              title: 'Inisialisasi Gagal',
              message: widget.initError!,
              isError: true,
            )
          : _AppEntryFlow(authService: _authService!),
    );
  }
}

enum _EntryStage { splash, onboarding, auth }

/// Alur pembuka aplikasi:
/// **Splash Screen** → **Onboarding (3 halaman)** → **AuthGate (Login/Register)**.
class _AppEntryFlow extends StatefulWidget {
  const _AppEntryFlow({required this.authService});

  final AuthService authService;

  @override
  State<_AppEntryFlow> createState() => _AppEntryFlowState();
}

class _AppEntryFlowState extends State<_AppEntryFlow> {
  _EntryStage _stage = _EntryStage.splash;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    switch (_stage) {
      case _EntryStage.splash:
        child = SplashScreen(
          key: const ValueKey('sateku-splash'),
          onFinished: () {
            if (!mounted) return;
            setState(() => _stage = _EntryStage.onboarding);
          },
        );
      case _EntryStage.onboarding:
        child = OnboardingScreen(
          key: const ValueKey('sateku-onboarding'),
          onFinished: () {
            if (!mounted) return;
            setState(() => _stage = _EntryStage.auth);
          },
        );
      case _EntryStage.auth:
        child = _AuthGate(
          key: const ValueKey('sateku-auth'),
          authService: widget.authService,
        );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 520),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (widget, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: widget),
        );
      },
      child: child,
    );
  }
}

/// Gerbang sesi otomatis: memantau status login Firebase Auth dan
/// mengarahkan ke halaman login atau memuat profil & role dari Firestore.
class _AuthGate extends StatelessWidget {
  const _AuthGate({super.key, required this.authService});

  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: authService.isCreatingProfile,
      builder: (context, isCreatingProfile, _) {
        if (isCreatingProfile) {
          return const _LoadingScreen(message: 'Menyiapkan akun Anda...');
        }

        return ValueListenableBuilder<bool>(
          valueListenable: authService.isVerifyingLogin,
          builder: (context, isVerifyingLogin, _) {
            return StreamBuilder<User?>(
              stream: authService.authStateChanges,
              builder: (context, snapshot) {
                if (isVerifyingLogin) {
                  return LoginPage(authService: authService);
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _LoadingScreen(message: 'Memeriksa sesi...');
                }

                if (snapshot.hasError) {
                  return const _CenteredMessageScreen(
                    icon: Icons.error_outline_rounded,
                    title: 'Gagal Memeriksa Sesi',
                    message: 'Terjadi gangguan saat memeriksa status login.',
                    isError: true,
                  );
                }

                final user = authService.currentUser == null
                    ? null
                    : snapshot.data;
                if (user == null) {
                  return LoginPage(authService: authService);
                }

                return _UserSessionView(
                  key: ValueKey(user.uid),
                  uid: user.uid,
                  authService: authService,
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Memuat dokumen `users/{uid}` dan menentukan tampilan berdasarkan `role`.
class _UserSessionView extends StatefulWidget {
  const _UserSessionView({
    super.key,
    required this.uid,
    required this.authService,
  });

  final String uid;
  final AuthService authService;

  @override
  State<_UserSessionView> createState() => _UserSessionViewState();
}

class _UserSessionViewState extends State<_UserSessionView> {
  bool _isLoading = true;
  bool _isSigningOut = false;
  UserModel? _userProfile;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await widget.authService.getUserProfile(widget.uid);
      if (!mounted) return;
      setState(() {
        _userProfile = profile;
        _isLoading = false;
      });
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan saat memuat profil akun.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSignOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);

    try {
      await widget.authService.signOut();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _LoadingScreen(message: 'Memuat profil akun...');
    }

    if (_errorMessage != null || _userProfile == null) {
      return _CenteredMessageScreen(
        icon: Icons.manage_accounts_outlined,
        title: 'Profil Tidak Tersedia',
        message:
            _errorMessage ??
            'Profil akun belum lengkap atau peran tidak dikenali.',
        isError: true,
        actions: [
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSigningOut ? null : _loadProfile,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _isSigningOut ? null : _handleSignOut,
              icon: _isSigningOut
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout_rounded),
              label: Text(_isSigningOut ? 'Keluar...' : 'Keluar'),
            ),
          ),
        ],
      );
    }

    if (_userProfile!.isCustomer) {
      return CustomerHomePage(
        user: _userProfile!,
        isSigningOut: _isSigningOut,
        onSignOut: _handleSignOut,
      );
    }

    return AdminHomePage(
      user: _userProfile!,
      isSigningOut: _isSigningOut,
      onSignOut: _handleSignOut,
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenteredMessageScreen extends StatelessWidget {
  const _CenteredMessageScreen({
    required this.icon,
    required this.title,
    required this.message,
    this.isError = false,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final bool isError;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 44,
                        color: isError ? colors.error : colors.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        ...actions,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
