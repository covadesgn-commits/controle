import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../shared/widgets/covades_animated_entry.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../citoyen/presentation/providers/citoyen_providers.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];
    setState(() => _isLoading = true);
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
        final lowerMsg = errorMsg.toLowerCase();
        final isPending = lowerMsg.contains('en attente de validation');
        final isRejected = lowerMsg.contains('rejetée par la mairie');
        final isPhoneNotVerified = lowerMsg.contains('pas encore vérifié');

        if (isPending) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.hourglass_top_rounded, color: AppColors.primary, size: 28),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Dossier en attente',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Text(
                '$errorMsg\n\nVotre structure (PME ou ZTT) est bien enregistrée. Dès validation de votre agrément par la Mairie de votre commune, vous pourrez accéder à votre espace CoVaDeS.',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    final phone = _phoneController.text.trim();
                    Navigator.pop(ctx);
                    context.push(
                      phone.isNotEmpty
                          ? '/verify-otp?phone=${Uri.encodeComponent(phone)}'
                          : '/verify-otp',
                    );
                  },
                  child: const Text('Vérifier OTP'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
                  child: const Text('Compris'),
                ),
              ],
            ),
          );
        } else if (isPhoneNotVerified) {
          // Compte créé mais numéro jamais vérifié : on renvoie vers
          // l'écran OTP (le code peut être renvoyé depuis cet écran).
          final phone = _phoneController.text.trim();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: AppColors.error,
              duration: const Duration(seconds: 4),
            ),
          );
          context.push(
            phone.isNotEmpty
                ? '/verify-otp?phone=${Uri.encodeComponent(phone)}'
                : '/verify-otp',
          );
        } else if (isRejected) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.cancel_outlined, color: AppColors.error, size: 28),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Demande refusée',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Text(
                '$errorMsg\n\nVeuillez contacter les services techniques de votre Mairie ou le support CoVaDeS pour régulariser votre dossier.',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    minimumSize: const Size(110, 44),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Fermer'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: AppColors.error,
              duration: const Duration(seconds: 4),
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
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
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
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: CovadesAnimatedEntry(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.getPrimaryTintColor(context),
                            borderRadius: AppRadius.lgBorder,
                          ),
                          child: const Icon(
                            Icons.recycling_rounded,
                            color: AppColors.primary,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text('Se connecter', style: textTheme.displayMedium),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Accédez à votre espace CoVaDeS avec votre numéro de téléphone ou email.',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxxl),

                      // Champ 1: Numéro de téléphone ou identifiant
                      CustomTextField(
                        controller: _phoneController,
                        hintText: 'Numéro de téléphone (ex: 620000000)',
                        prefixIcon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        validator: (val) => val == null || val.trim().isEmpty
                            ? 'Veuillez saisir votre numéro de téléphone'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Champ 2: Mot de passe
                      CustomTextField(
                        controller: _passwordController,
                        hintText: 'Mot de passe',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: true,
                        validator: (val) => val == null || val.trim().isEmpty
                            ? 'Veuillez saisir votre mot de passe'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () {
                              final phone = _phoneController.text.trim();
                              context.push(
                                phone.isNotEmpty
                                    ? '/verify-otp?phone=${Uri.encodeComponent(phone)}'
                                    : '/verify-otp',
                              );
                            },
                            child: const Text('Vérifier un code OTP'),
                          ),
                          TextButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Veuillez contacter le support de votre commune pour réinitialiser votre mot de passe.',
                                  ),
                                ),
                              );
                            },
                            child: const Text('Mot de passe oublié ?'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      PrimaryButton(
                        text: 'Se connecter',
                        isLoading: _isLoading,
                        onPressed: _login,
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Vous n'avez pas de compte ? ",
                            style: textTheme.bodyMedium,
                          ),
                          TextButton(
                            onPressed: () {
                              final redirect =
                                  GoRouterState.of(context).uri.queryParameters['redirect'];
                              if (redirect != null && redirect.isNotEmpty) {
                                context.go(
                                  '/profile_selection?redirect=${Uri.encodeComponent(redirect)}',
                                );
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
                                fontWeight: FontWeight.w700,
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
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.45),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
