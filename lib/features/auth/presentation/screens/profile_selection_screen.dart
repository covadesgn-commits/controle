import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../shared/widgets/covades_animated_entry.dart';
import '../../../../shared/widgets/role_card.dart';

class ProfileSelectionScreen extends StatelessWidget {
  const ProfileSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    void navigateToRegister(String role) {
      final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];
      if (redirect != null && redirect.isNotEmpty) {
        context.go('/register/$role?redirect=${Uri.encodeComponent(redirect)}');
      } else {
        context.go('/register/$role');
      }
    }

    final roles = [
      (
        role: 'citizen',
        title: 'Citoyen',
        subtitle: 'Signaler & s\'abonner',
        icon: Icons.person_outline_rounded,
      ),
      (
        role: 'pme',
        title: 'PME',
        subtitle: 'Collecte & tournées',
        icon: Icons.business_center_outlined,
      ),
      (
        role: 'ztt',
        title: 'ZTT',
        subtitle: 'Tri & valorisation',
        icon: Icons.local_shipping_outlined,
      ),
      (
        role: 'usine',
        title: 'Usine',
        subtitle: 'Matières & boutique',
        icon: Icons.factory_outlined,
      ),
      (
        role: 'mairie',
        title: 'Mairie',
        subtitle: 'Supervision & agréments',
        icon: Icons.account_balance_outlined,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer un compte'),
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
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CovadesAnimatedEntry(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Qui êtes-vous ?',
                      style: textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Sélectionnez votre profil pour accéder à l\'espace CoVaDeS adapté.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Expanded(
                child: GridView.builder(
                  itemCount: roles.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSpacing.lg,
                    mainAxisSpacing: AppSpacing.lg,
                    childAspectRatio: 1.05,
                  ),
                  itemBuilder: (context, index) {
                    final item = roles[index];
                    return CovadesAnimatedEntry(
                      index: index,
                      child: RoleCard(
                        title: item.title,
                        subtitle: item.subtitle,
                        icon: item.icon,
                        isSelected: false,
                        onTap: () => navigateToRegister(item.role),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
