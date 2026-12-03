import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/core/errors/app_exceptions.dart';
import 'package:w51/core/widgets/app_text_field.dart';
import 'package:w51/core/widgets/password_field.dart';
import 'package:w51/features/auth/domain/validators.dart';
import 'package:w51/features/auth/presentation/providers/auth_provider.dart';
import 'package:w51/features/auth/presentation/widgets/auth_layout.dart';

enum AuthOtpMode { registerVerify, forgotPassword }

/// Satu halaman terpadu untuk verifikasi OTP pendaftaran klien baru
/// dan pemulihan / ubah kata sandi via OTP email.
class AuthOtpPage extends ConsumerStatefulWidget {
  const AuthOtpPage.registerVerify({
    required OtpChallenge challenge,
    super.key,
  })  : mode = AuthOtpMode.registerVerify,
        initialChallenge = challenge,
        initialEmail = null;

  const AuthOtpPage.forgotPassword({this.initialEmail, super.key})
      : mode = AuthOtpMode.forgotPassword,
        initialChallenge = null;

  final AuthOtpMode mode;
  final OtpChallenge? initialChallenge;
  final String? initialEmail;

  @override
  ConsumerState<AuthOtpPage> createState() => _AuthOtpPageState();
}

class _AuthOtpPageState extends ConsumerState<AuthOtpPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  OtpChallenge? _challenge;
  bool _busy = false;
  bool _resending = false;
  int _resendSeconds = 0;
  Timer? _timer;

  bool get _isRegister => widget.mode == AuthOtpMode.registerVerify;
  bool get _isRequestStep => !_isRegister && _challenge == null;

  @override
  void initState() {
    super.initState();
    _challenge = widget.initialChallenge;
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _email.text = widget.initialEmail!;
    }
    if (_challenge != null) {
      _startCooldown(_challenge!.resendWait);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    if (seconds <= 0) {
      setState(() => _resendSeconds = 0);
      return;
    }
    setState(() => _resendSeconds = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _resendSeconds <= 1) {
        t.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : AppColors.success,
        ),
      );
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _busy = true);
    try {
      final auth = ref.read(authProvider.notifier);

      if (_isRegister) {
        final result = await auth.verifyRegisterOtp(
          challengeId: _challenge!.challengeId,
          code: _code.text,
        );
        if (!mounted) return;
        Navigator.of(context).pop<GoogleAuthResult>(result);
      } else if (_isRequestStep) {
        final challenge = await auth.requestPasswordResetOtp(email: _email.text);
        if (!mounted) return;
        setState(() => _challenge = challenge);
        _startCooldown(challenge.resendWait);
        _showSnack('Kode OTP 6 digit telah dikirim ke ${challenge.maskedEmail}');
      } else {
        await auth.resetPasswordWithOtp(
          challengeId: _challenge!.challengeId,
          code: _code.text,
          password: _password.text,
          passwordConfirmation: _confirm.text,
        );
        if (!mounted) return;
        Navigator.of(context).pop<bool>(true);
      }
    } catch (e) {
      _showSnack(userMessage(e, fallback: 'Verifikasi gagal: $e'), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    if (_resending || _resendSeconds > 0 || _challenge == null) return;
    setState(() => _resending = true);
    try {
      final updated = await ref.read(authProvider.notifier).resendOtp(
            challengeId: _challenge!.challengeId,
            purpose: _isRegister ? 'register' : 'password_reset',
          );
      if (!mounted) return;
      setState(() => _challenge = updated);
      _startCooldown(updated.resendWait);
      _showSnack('Kode OTP baru telah dikirim ke ${updated.maskedEmail}');
    } catch (e) {
      _showSnack(userMessage(e, fallback: 'Gagal mengirim ulang kode: $e'), isError: true);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  String? _validateOtp(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Kode OTP 6 digit wajib diisi';
    if (digits.length != 6) return 'Masukkan 6 digit angka OTP';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final title = _isRequestStep
        ? 'Lupa / Ubah Kata Sandi'
        : (_isRegister ? 'Verifikasi Kode OTP' : 'Buat Kata Sandi Baru');

    final subtitle = _isRequestStep
        ? 'Masukkan email yang terdaftar pada akun manual MyDream untuk menerima 6 digit kode OTP.'
        : 'Masukkan 6 digit kode verifikasi yang telah dikirim ke ${_challenge?.maskedEmail ?? '-'} (berlaku 5 menit).';

    final buttonLabel = _isRequestStep
        ? 'Kirim Kode OTP'
        : (_isRegister ? 'Verifikasi & Buat Akun' : 'Simpan Kata Sandi Baru');

    return AuthLayout(
      title: title,
      subtitle: subtitle,
      onBack: () => Navigator.of(context).pop(),
      fields: [
        if (_challenge?.devCode != null && _challenge!.devCode!.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.outline),
            ),
            child: Text(
              'Mode Uji Lokal (MAIL_MAILER=log): Kode OTP ${_challenge!.devCode}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_isRequestStep)
                AppTextField(
                  label: 'Alamat Email Terdaftar',
                  required: true,
                  controller: _email,
                  hint: 'nama@email.com',
                  keyboardType: TextInputType.emailAddress,
                  validator: validateEmail,
                )
              else ...[
                TextFormField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 8,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Kode OTP 6 Digit',
                    hintText: '000000',
                    counterText: '',
                  ),
                  validator: _validateOtp,
                ),
                if (!_isRegister) ...[
                  const SizedBox(height: 16),
                  PasswordField(
                    label: 'Kata Sandi Baru',
                    controller: _password,
                    hint: 'Minimal 6 karakter',
                    textInputAction: TextInputAction.next,
                    validator: validateNewPassword,
                  ),
                  const SizedBox(height: 14),
                  PasswordField(
                    label: 'Ulangi Kata Sandi Baru',
                    controller: _confirm,
                    hint: 'Ketik ulang kata sandi baru',
                    validator: (v) =>
                        validateConfirmPassword(v, _password.text),
                    onSubmitted: (_) => _busy ? null : _submit(),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(buttonLabel),
              ),
              if (!_isRequestStep) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: (_resending || _resendSeconds > 0) ? null : _resend,
                  child: Text(
                    _resendSeconds > 0
                        ? 'Kirim ulang kode dalam ${_resendSeconds}d'
                        : 'Belum menerima email? Kirim ulang kode',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
      footer: TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(),
        child: const Text('Kembali'),
      ),
    );
  }
}
