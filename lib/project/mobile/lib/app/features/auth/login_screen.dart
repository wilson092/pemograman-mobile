import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pemob/project/mobile/lib/app/core/config/api_config.dart';
import 'package:pemob/project/mobile/lib/app/core/constants/app_dimensions.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_colors.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_text_styles.dart';
import 'package:pemob/project/mobile/lib/app/data/models/app_user.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/auth_repository.dart';
import 'package:pemob/project/mobile/lib/app/widgets/app_text_field.dart';
import 'package:pemob/project/mobile/lib/app/widgets/primary_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pwd = TextEditingController();
  bool _obscure = true;
  bool _isRegister = false;
  bool _loading = false;
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pwd.dispose();
    super.dispose();
  }

  Future<void> _completeSignIn(AppUser user, String? accessToken) async {
    ref.read(currentUserProvider.notifier).state = user;
    ref.read(authTokenProvider.notifier).state = accessToken;
    await ref.read(favoriteCitiesProvider.notifier).loadForUser(user.id);

    if (!mounted) return;
    context.go(user.role == UserRole.admin ? '/admin' : '/home');
  }

  Future<void> _onSubmit() async {
    if (_loading) return;
    final email = _email.text.trim();
    final password = _pwd.text;
    final name = _name.text.trim();

    if (email.isEmpty || password.isEmpty || (_isRegister && name.isEmpty)) {
      setState(() => _err = 'Semua kolom wajib diisi');
      return;
    }
    if (_isRegister && password.length < 6) {
      setState(() => _err = 'Password minimal 6 karakter');
      return;
    }

    setState(() {
      _loading = true;
      _err = null;
    });

    try {
      final authRepo = ref.read(authRepositoryProvider);
      final user = _isRegister
          ? await authRepo.register(name: name, email: email, password: password)
          : await authRepo.login(email, password);

      await _completeSignIn(user, authRepo.lastAccessToken);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _err = error.message);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _onGoogleLogin() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _err = null;
    });

    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: ApiConfig.googleServerClientId,
        scopes: const ['email', 'profile'],
      );
      final account = await googleSignIn.signIn();
      if (account == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final authentication = await account.authentication;
      final idToken = authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw AuthException('Google tidak mengembalikan ID Token');
      }

      final authRepo = ref.read(authRepositoryProvider);
      final user = await authRepo.loginWithGoogle(idToken);
      await _completeSignIn(user, authRepo.lastAccessToken);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _err = error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _err = 'Gagal masuk dengan Google: $error');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPaddingH * 1.5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.cloud_outlined,
                        size: 38, color: AppColors.accentBlueLight),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'WeatherInsight',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isRegister
                      ? 'Buat akun baru untuk menyimpan kota favorit Anda'
                      : 'Pantau cuaca, analisis risiko, dan kualitas udara dalam satu aplikasi',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body
                      .copyWith(color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 32),
                if (_isRegister) ...[
                  AppTextField(
                    label: 'Nama Lengkap',
                    hintText: 'Nama Anda',
                    controller: _name,
                  ),
                  const SizedBox(height: 16),
                ],
                AppTextField(
                  label: 'Email',
                  hintText: 'Email akun Anda',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Password',
                        style: AppTextStyles.bodyStrong.copyWith(fontSize: 12)),
                    if (!_isRegister)
                      Text(
                        'Lupa kata sandi?',
                        style: AppTextStyles.caption.copyWith(
                            color: AppColors.accentBlueLight,
                            fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                AppTextField(
                  hintText: '••••••••',
                  controller: _pwd,
                  obscureText: _obscure,
                  suffixIcon: IconButton(
                    icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                if (_err != null) ...[
                  const SizedBox(height: 8),
                  Text(_err!,
                      style: AppTextStyles.caption.copyWith(
                          color: AppColors.error, fontWeight: FontWeight.w500)),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  text: _loading
                      ? 'Memproses...'
                      : (_isRegister ? 'Daftar Akun →' : 'Masuk →'),
                  backgroundColor: AppColors.accentBlue,
                  onPressed: _loading ? () {} : _onSubmit,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('atau',
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.textSecondary)),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                PrimaryButton.outlined(
                  text: 'Masuk dengan Google',
                  leadingIcon: Text(
                    'G',
                    style: AppTextStyles.bodyStrong
                        .copyWith(fontSize: 18, color: Colors.red[600]),
                  ),
                  onPressed: _loading ? () {} : _onGoogleLogin,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _isRegister = !_isRegister;
                            _err = null;
                          }),
                  child: Text(
                    _isRegister
                        ? 'Sudah punya akun? Masuk di sini'
                        : 'Belum punya akun? Daftar di sini',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.accentBlueLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Login wajib untuk mengakses fitur aplikasi',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
