import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../providers/auth_providers.dart';

/// Écran « Mot de passe oublié » en 2 étapes :
/// 1. saisir le numéro -> envoi d'un code de réinitialisation (SMS, modèle OTP)
/// 2. saisir le code + le nouveau mot de passe -> réinitialisation, puis /login
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _codeSent = false;
  bool _isSending = false;
  bool _isResetting = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  /// Erreur serveur affichée en dur sous le bouton (V2 flux 6 : la 1re
  /// soumission « Envoyer le code » paraissait sans effet).
  String? _errorMessage;

  void _clearError() {
    if (_errorMessage != null) setState(() => _errorMessage = null);
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    try {
      final msg = await ref.read(authRepositoryProvider).forgotPassword(
            phone: _phoneController.text.trim(),
          );
      if (!mounted) return;
      setState(() => _codeSent = true);
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (mounted) {
        final errorMsg = ErrorHandler.getErrorMessage(e);
        setState(() => _errorMessage = errorMsg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isResetting = true;
      _errorMessage = null;
    });
    try {
      final msg = await ref.read(authRepositoryProvider).resetPassword(
            phone: _phoneController.text.trim(),
            otp: _otpController.text.trim(),
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.primary,
        ),
      );
      context.go('/login');
    } catch (e) {
      if (mounted) {
        final errorMsg = ErrorHandler.getErrorMessage(e);
        setState(() => _errorMessage = errorMsg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isResetting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mot de passe oublié'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/login');
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      color: AppColors.primary,
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(height: 20.0),
                Text(
                  _codeSent
                      ? 'Réinitialisez votre mot de passe'
                      : 'Retrouvez votre compte',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 8.0),
                Text(
                  _codeSent
                      ? 'Saisissez le code à 6 chiffres reçu par SMS, puis choisissez un nouveau mot de passe.'
                      : 'Saisissez votre numéro de téléphone : nous vous enverrons un code de réinitialisation par SMS.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 32.0),
                CustomTextField(
                  controller: _phoneController,
                  hintText: 'Téléphone (ex: 622112233 ou +224...)',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => _clearError(),
                  validator: (val) => val == null || val.trim().isEmpty
                      ? 'Numéro requis'
                      : null,
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _otpController,
                    hintText: 'Code de réinitialisation (6 chiffres)',
                    prefixIcon: Icons.pin_outlined,
                    keyboardType: TextInputType.number,
                    validator: (val) {
                      final trimmed = val?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Veuillez saisir le code reçu par SMS';
                      }
                      if (trimmed.length < 4) return 'Code invalide';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _passwordController,
                    hintText: 'Nouveau mot de passe (6 caractères min)',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: true,
                    validator: (val) {
                      if (val == null || val.length < 6) {
                        return 'Le mot de passe doit contenir au moins 6 caractères';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _confirmController,
                    hintText: 'Confirmez le nouveau mot de passe',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: true,
                    validator: (val) {
                      if (val != _passwordController.text) {
                        return 'Les deux mots de passe ne correspondent pas';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 24.0),
                PrimaryButton(
                  text: _codeSent
                      ? 'Réinitialiser le mot de passe'
                      : 'Envoyer le code',
                  isLoading: _codeSent ? _isResetting : _isSending,
                  onPressed: _codeSent ? _resetPassword : _sendCode,
                ),
                // Erreur serveur persistante (V2 flux 6).
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_codeSent) ...[
                  const SizedBox(height: 16.0),
                  Center(
                    child: TextButton.icon(
                      onPressed: (_isSending || _cooldownSeconds > 0)
                          ? null
                          : _sendCode,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        _cooldownSeconds > 0
                            ? 'Renvoyer dans ${_cooldownSeconds}s'
                            : 'Renvoyer le code',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
