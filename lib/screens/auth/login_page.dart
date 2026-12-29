import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/screens/auth/register_page.dart';
import 'package:flutter_kelompok_keren/services/auth_service.dart';
import 'package:flutter_kelompok_keren/widgets/animated_background.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';
import 'package:flutter_kelompok_keren/widgets/satay_mascot.dart';

/// Halaman masuk akun (Email & Password) untuk Pelanggan dan Panel Admin
/// dengan identitas visual **SateKu** (Oranye • Cokelat Saus Kacang • Kuning
/// Keemasan • Krem).
///
/// Seluruh autentikasi dan validasi `expectedRole` dipertahankan penuh.
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.authService,
  });

  final AuthService authService;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _customerFormKey = GlobalKey<FormState>();
  final _adminFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  GlobalKey<FormState> get _activeFormKey =>
      _isAdminMode ? _adminFormKey : _customerFormKey;

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _submittedOnce = false;
  bool _isAdminMode = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (_isLoading) return;

    setState(() {
      _submittedOnce = true;
      _errorMessage = null;
    });

    final isValid = _activeFormKey.currentState?.validate() ?? false;
    if (!isValid) return;

    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    try {
      await widget.authService.signInWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
        expectedRole: _isAdminMode
            ? UserModel.roleAdmin
            : UserModel.roleCustomer,
      );
      // Navigasi pasca-login ditangani otomatis oleh AuthGate di main.dart.
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openRegisterPage() {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterPage(authService: widget.authService),
      ),
    );
  }

  void _toggleMode(bool adminMode) {
    if (_isLoading || _isAdminMode == adminMode) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isAdminMode = adminMode;
      _errorMessage = null;
      _submittedOnce = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _isAdminMode
          ? KeyedSubtree(
              key: const ValueKey('admin-login'),
              child: _buildAdminLogin(context),
            )
          : KeyedSubtree(
              key: const ValueKey('customer-login'),
              child: _buildCustomerLogin(context),
            ),
    );
  }

  /// Redesign Login Pelanggan selaras dengan Splash Screen SateKu.
  Widget _buildCustomerLogin(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: SateKuColors.cream,
      body: AnimatedSateKuBackground(
        isSplashStyle: false,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: Form(
                key: _customerFormKey,
                autovalidateMode: _submittedOnce
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header brand SateKu + maskot sate lucu animasi.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: SateKuColors.satayOrange
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.local_fire_department_rounded,
                                      size: 16,
                                      color: SateKuColors.satayOrange,
                                    ),
                                    SizedBox(width: 5),
                                    Text(
                                      'SateKu',
                                      style: TextStyle(
                                        color: SateKuColors.darkBrown,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Warung Sate',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: SateKuColors.darkBrown,
                                  height: 1.15,
                                ),
                              ),
                              const Text(
                                'Ayam Annie',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: SateKuColors.satayOrange,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SatayMascot(
                          size: 96,
                          showGlow: true,
                          showSteam: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Selamat datang kembali',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: SateKuColors.darkBrown,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Masuk untuk memesan sate hangat favoritmu.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SateKuColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Card form putih lembut dengan border oranye tipis.
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: SateKuColors.softOrangeBorder,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                SateKuColors.darkBrown.withValues(alpha: 0.08),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_errorMessage != null) ...[
                            _ErrorBanner(message: _errorMessage!),
                            const SizedBox(height: 16),
                          ],
                          const _FieldLabel(label: 'Email'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _emailController,
                            enabled: !_isLoading,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              hintText: 'contoh@email.com',
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: SateKuColors.peanutBrown,
                              ),
                            ),
                            validator: AuthService.validateEmail,
                          ),
                          const SizedBox(height: 16),
                          const _FieldLabel(label: 'Kata Sandi'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _passwordController,
                            enabled: !_isLoading,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submitLogin(),
                            decoration: InputDecoration(
                              hintText: 'Minimal 6 karakter',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                color: SateKuColors.peanutBrown,
                              ),
                              suffixIcon: IconButton(
                                onPressed: _isLoading
                                    ? null
                                    : () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                tooltip: _obscurePassword
                                    ? 'Tampilkan kata sandi'
                                    : 'Sembunyikan kata sandi',
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: SateKuColors.peanutBrown,
                                ),
                              ),
                            ),
                            validator: AuthService.validatePassword,
                          ),
                          const SizedBox(height: 22),
                          BouncyPressButton(
                            onPressed: _isLoading ? null : _submitLogin,
                            height: 52,
                            gradient: SateKuColors.primaryGradient,
                            child: _isLoading
                                ? const _ButtonLoadingLabel(
                                    label: 'Memproses...',
                                  )
                                : const Text(
                                    'Masuk',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Belum punya akun? ',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: SateKuColors.textSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: _isLoading ? null : _openRegisterPage,
                          child: Text(
                            'Daftar sekarang',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: SateKuColors.satayOrange,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Center(
                      child: TextButton(
                        onPressed: _isLoading ? null : () => _toggleMode(true),
                        child: const Text.rich(
                          TextSpan(
                            style: TextStyle(
                              color: SateKuColors.textSecondary,
                              fontSize: 12.5,
                            ),
                            children: [
                              TextSpan(text: 'Admin? '),
                              TextSpan(
                                text: 'Masuk ke panel admin',
                                style: TextStyle(
                                  color: SateKuColors.darkBrown,
                                  fontWeight: FontWeight.w800,
                                  decoration: TextDecoration.underline,
                                  decorationColor: SateKuColors.peanutBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Redesign Login Panel Admin — lebih formal & profesional dengan gradien
  /// cokelat gelap ke oranye, card putih, dan aksen maskot sate.
  Widget _buildAdminLogin(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: SateKuColors.darkBrown,
      body: AnimatedSateKuBackground(
        isSplashStyle: true,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: SateKuColors.cream.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          Icons.verified_user_outlined,
                          color: SateKuColors.cream,
                          size: 28,
                        ),
                      ),
                      const Spacer(),
                      const SatayMascot(
                        size: 72,
                        showGlow: true,
                        showSteam: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Panel Admin',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'SateKu • Warung Sate Ayam Annie — kelola menu, pesanan, '
                    'dan operasional.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: SateKuColors.cream.withValues(alpha: 0.92),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: SateKuColors.goldenYellow.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              SateKuColors.espressoBrown.withValues(alpha: 0.28),
                          blurRadius: 26,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _adminFormKey,
                      autovalidateMode: _submittedOnce
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_errorMessage != null) ...[
                            _ErrorBanner(message: _errorMessage!),
                            const SizedBox(height: 16),
                          ],
                          const _FieldLabel(label: 'Email Admin'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _emailController,
                            enabled: !_isLoading,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              hintText: 'admin@warungannie.com',
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: SateKuColors.peanutBrown,
                              ),
                            ),
                            validator: AuthService.validateEmail,
                          ),
                          const SizedBox(height: 16),
                          const _FieldLabel(label: 'Kata Sandi'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _passwordController,
                            enabled: !_isLoading,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submitLogin(),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              hintText: 'Minimal 6 karakter',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                color: SateKuColors.peanutBrown,
                              ),
                              suffixIcon: IconButton(
                                onPressed: _isLoading
                                    ? null
                                    : () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                tooltip: _obscurePassword
                                    ? 'Tampilkan kata sandi'
                                    : 'Sembunyikan kata sandi',
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: SateKuColors.peanutBrown,
                                ),
                              ),
                            ),
                            validator: AuthService.validatePassword,
                          ),
                          const SizedBox(height: 22),
                          BouncyPressButton(
                            onPressed: _isLoading ? null : _submitLogin,
                            height: 52,
                            gradient: SateKuColors.primaryGradient,
                            child: _isLoading
                                ? const _ButtonLoadingLabel(
                                    label: 'Memproses...',
                                  )
                                : const Text(
                                    'Masuk ke Dasbor',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: TextButton(
                      onPressed: _isLoading ? null : () => _toggleMode(false),
                      child: const Text.rich(
                        TextSpan(
                          style: TextStyle(
                            color: SateKuColors.cream,
                            fontSize: 13,
                          ),
                          children: [
                            TextSpan(text: 'Bukan admin? '),
                            TextSpan(
                              text: 'Masuk sebagai pelanggan',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                decoration: TextDecoration.underline,
                                decorationColor: SateKuColors.goldenYellow,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      label,
      style: theme.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: SateKuColors.darkBrown,
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: SateKuColors.errorTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: SateKuColors.errorRust.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: SateKuColors.errorRust,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: SateKuColors.darkBrown,
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ButtonLoadingLabel extends StatelessWidget {
  const _ButtonLoadingLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
