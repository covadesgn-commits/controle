import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../citoyen/presentation/providers/citoyen_providers.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  /// Raison de l'arrivée sur le login, ex. 'session_expired' après un 401.
  final String? reason;

  const LoginScreen({super.key, this.reason});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  /// Erreur serveur affichée en dur sous le bouton (reste visible tant que
  /// l'utilisateur ne corrige pas ses identifiants — une SnackBar seule
  /// disparaît et l'échec de connexion paraissait silencieux, blocage V2 n°6).
  String? _errorMessage;

  void _clearError() {
    if (_errorMessage != null) setState(() => _errorMessage = null);
  }

  @override
  void initState() {
    super.initState();
    if (widget.reason == 'session_expired') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Session expirée, reconnectez-vous.'),
            backgroundColor: AppColors.error,
            duration: Duration(seconds: 4),
          ),
        );
      });
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final authRepository = ref.read(authRepositoryProvider);
      await authRepository.signIn(
        email: _phoneController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Invalidate old session caches so fresh user-scoped data is loaded
      ref.invalidate(userNotificationsProvider);
      ref.invalidate(userProfileProvider);
      
      if (mounted) {
        if (redirect != null && redirect.isNotEmpty && redirect.startsWith('/')) {
          context.go(redirect);
        } else {
          context.go('/');
        }
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = ErrorHandler.getErrorMessage(e);
        setState(() => _errorMessage = errorMsg);
        final isPhoneNotVerified =
            errorMsg.toLowerCase().contains('pas encore vérifié');
        if (isPhoneNotVerified) {
          // Compte créé mais numéro jamais vérifié : on renvoie vers
          // l'écran OTP (le code peut être renvoyé depuis cet écran).
          final phone = _phoneController.text.trim();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
          context.push(
            phone.isNotEmpty
                ? '/verify-otp?phone=${Uri.encodeComponent(phone)}'
                : '/verify-otp',
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/profile_selection');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Se connecter',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Entrez votre numéro de téléphone et votre mot de passe.',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Champ 1: Numéro de téléphone
                    CustomTextField(
                      controller: _phoneController,
                      hintText: 'Numéro de téléphone (ex: 620000000)',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => _clearError(),
                      validator: (val) =>
                          val == null || val.trim().isEmpty ? 'Veuillez saisir votre numéro de téléphone' : null,
                    ),
                    const SizedBox(height: 16),
                    
                    // Champ 2: Mot de passe
                    CustomTextField(
                      controller: _passwordController,
                      hintText: 'Mot de passe',
                      prefixIcon: Icons.lock_outline,
                      obscureText: true,
                      onChanged: (_) => _clearError(),
                      validator: (val) =>
                          val == null || val.trim().isEmpty ? 'Veuillez saisir votre mot de passe' : null,
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          context.push('/forgot-password');
                        },
                        child: const Text(
                          'Mot de passe oublié ?',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    PrimaryButton(
                      text: 'Se connecter',
                      isLoading: _isLoading,
                      onPressed: _login,
                    ),
                    // Erreur serveur persistante (blocage V2 n°6) : reste
                    // affichée tant que l'utilisateur ne retente pas.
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
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Vous n'avez pas de compte ? ",
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        TextButton(
                          onPressed: () {
                            final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];
                            if (redirect != null && redirect.isNotEmpty) {
                              context.go('/profile_selection?redirect=${Uri.encodeComponent(redirect)}');
                            } else {
                              context.go('/profile_selection');
                            }
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            "S'inscrire",
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
