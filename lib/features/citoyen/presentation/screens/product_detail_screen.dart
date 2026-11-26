import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../../../../shared/widgets/covades_animated_entry.dart';
import '../providers/cart_provider.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailScreen({
    super.key,
    required this.product,
  });

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _quantity = 1;
  bool _expandedDescription = false;

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final textTheme = Theme.of(context).textTheme;
    final product = widget.product;
    final cartState = ref.watch(cartProvider);

    final String title = (product['name'] ?? product['title'] ?? 'Produit valorisé').toString();
    final String category = (product['category'] ?? 'Recyclé').toString();
    final String description = (product['description'] ??
            'Ce produit écologique est fabriqué localement à partir de matières premières recyclées issues des centres de tri de Guinée.')
        .toString();

    final double rawPrice = (product['rawPrice'] as num?)?.toDouble() ??
        (product['price'] as num?)?.toDouble() ??
        0.0;
    final bool isOnPromo = product['isOnPromo'] == true;
    final double promoPrice = (product['promoPrice'] as num?)?.toDouble() ?? 0.0;
    final double promoDiscount = (product['promoDiscount'] as num?)?.toDouble() ?? 0.0;

    double effectivePrice = rawPrice;
    if (isOnPromo && promoPrice > 0) {
      effectivePrice = promoPrice;
    } else if (isOnPromo && promoDiscount > 0) {
      effectivePrice = rawPrice * (1 - promoDiscount / 100);
    }

    final int stock = (product['stock'] as num?)?.toInt() ?? 99;
    final bool isAvailable = stock > 0;
    final double recycledPercentage =
        (product['recycledMaterialPercentage'] as num?)?.toDouble() ?? 0.0;
    final String unit = (product['unit'] ?? 'unité').toString();
    final List<String> materials =
        (product['materials'] as List?)?.map((e) => e.toString()).toList() ?? const [];

    final String? image = product['image'] as String? ??
        ((product['images'] is List && (product['images'] as List).isNotEmpty)
            ? (product['images'] as List)[0]?.toString()
            : null);

    String factoryName = 'Usine de valorisation partenaire';
    if (product['factory'] is Map) {
      final fMap = product['factory'] as Map;
      factoryName = (fMap['factoryInfo']?['factoryName'] ??
              fMap['factoryInfo']?['companyName'] ??
              fMap['name'] ??
              'Unité industrielle CoVaDeS')
          .toString();
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Curved CoVaDeS Showcase Hero (inspired by Capture 1 & 2)
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          AppSpacing.xxl,
                        ),
                        child: Column(
                          children: [
                            // Floating Top Actions
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _FloatingCircleBtn(
                                  icon: Icons.arrow_back_rounded,
                                  onTap: () => context.pop(),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.white.withValues(alpha: 0.16),
                                    borderRadius: AppRadius.pillBorder,
                                  ),
                                  child: Text(
                                    category.toUpperCase(),
                                    style: const TextStyle(
                                      color: AppColors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _FloatingCircleBtn(
                                      icon: Icons.shopping_cart_outlined,
                                      onTap: () => context.push('/cart'),
                                    ),
                                    if (cartState.totalQuantity > 0)
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: AppColors.primaryDarkest,
                                            shape: BoxShape.circle,
                                          ),
                                          constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                          child: Text(
                                            '${cartState.totalQuantity}',
                                            style: const TextStyle(
                                              color: AppColors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ClipRRect(
                              borderRadius: AppRadius.xlBorder,
                              child: Container(
                                height: 210,
                                width: double.infinity,
                                color: AppColors.getSurfaceColor(context),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: image != null
                                          ? (image.startsWith('http')
                                              ? Image.network(
                                                  image,
                                                  fit: BoxFit.cover,
                                                  width: double.infinity,
                                                  height: double.infinity,
                                                  errorBuilder: (_, __, ___) => const Icon(
                                                    Icons.inventory_2_outlined,
                                                    size: 72,
                                                    color: AppColors.primary,
                                                  ),
                                                )
                                              : Image.asset(
                                                  image,
                                                  fit: BoxFit.cover,
                                                  width: double.infinity,
                                                  height: double.infinity,
                                                  errorBuilder: (_, __, ___) => const Icon(
                                                    Icons.inventory_2_outlined,
                                                    size: 72,
                                                    color: AppColors.primary,
                                                  ),
                                                ))
                                          : const Icon(
                                              Icons.inventory_2_outlined,
                                              size: 72,
                                              color: AppColors.primary,
                                            ),
                                    ),
                                    if (isOnPromo)
                                      Positioned(
                                        top: AppSpacing.md,
                                        left: AppSpacing.md,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.md,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.warning,
                                            borderRadius: AppRadius.pillBorder,
                                          ),
                                          child: Text(
                                            promoDiscount > 0
                                                ? '-${promoDiscount.toInt()}% EN PROMO'
                                                : 'OFFRE SPÉCIALE',
                                            style: const TextStyle(
                                              color: AppColors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: CovadesAnimatedEntry(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title & Price Pill Row
                          Text(title, style: textTheme.headlineMedium),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (isOnPromo && promoPrice > 0)
                                    Text(
                                      '${currencyFormat.format(rawPrice)} GNF',
                                      style: textTheme.bodySmall?.copyWith(
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  Text(
                                    '${currencyFormat.format(effectivePrice)} GNF',
                                    style: textTheme.headlineMedium?.copyWith(
                                      color: isOnPromo ? AppColors.warning : AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              if (isAvailable)
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.getSubtleSurfaceColor(context),
                                    borderRadius: AppRadius.pillBorder,
                                    border: Border.all(color: AppColors.getBorderColor(context)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove_rounded, size: 18),
                                        onPressed: _quantity > 1
                                            ? () => setState(() => _quantity--)
                                            : null,
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        child: Text(
                                          '$_quantity',
                                          style: textTheme.titleMedium,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.add_rounded, size: 18),
                                        onPressed: _quantity < stock
                                            ? () => setState(() => _quantity++)
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          // 3-column Spec Strip (Capture 1 inspired)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                              horizontal: AppSpacing.sm,
                            ),
                            decoration: AppDecorations.surfaceCard(
                              context,
                              radius: AppRadius.lg,
                              withShadow: false,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _SpecItem(
                                    icon: isAvailable
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.cancel_outlined,
                                    color: isAvailable ? AppColors.primary : AppColors.error,
                                    label: isAvailable ? '$stock en stock' : 'Épuisé',
                                  ),
                                ),
                                Container(width: 1, height: 24, color: AppColors.getBorderColor(context)),
                                Expanded(
                                  child: _SpecItem(
                                    icon: Icons.eco_outlined,
                                    color: AppColors.primary,
                                    label: '${recycledPercentage.toInt()}% recyclé',
                                  ),
                                ),
                                Container(width: 1, height: 24, color: AppColors.getBorderColor(context)),
                                Expanded(
                                  child: _SpecItem(
                                    icon: Icons.straighten_rounded,
                                    color: AppColors.primaryDark,
                                    label: 'Par $unit',
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (materials.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xl),
                            Text('Matières valorisées', style: textTheme.titleMedium),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: materials
                                  .map(
                                    (m) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: AppSpacing.xs,
                                      ),
                                      decoration: AppDecorations.primaryTintedCard(
                                        context,
                                        radius: AppRadius.pill,
                                      ),
                                      child: Text(
                                        m,
                                        style: textTheme.labelMedium?.copyWith(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],

                          const SizedBox(height: AppSpacing.xl),
                          Text('Description', style: textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            description,
                            maxLines: _expandedDescription ? null : 3,
                            overflow: _expandedDescription ? null : TextOverflow.ellipsis,
                            style: textTheme.bodyMedium,
                          ),
                          if (description.length > 100)
                            TextButton(
                              onPressed: () => setState(
                                () => _expandedDescription = !_expandedDescription,
                              ),
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                              child: Text(
                                _expandedDescription ? 'Voir moins' : 'Lire la suite',
                              ),
                            ),

                          const SizedBox(height: AppSpacing.lg),
                          Container(
                            padding: AppSpacing.cardPadding,
                            decoration: AppDecorations.surfaceCard(context, withShadow: false),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.getPrimaryTintColor(context),
                                    borderRadius: AppRadius.mdBorder,
                                  ),
                                  child: const Icon(
                                    Icons.factory_outlined,
                                    color: AppColors.primary,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Producteur certifié CoVaDeS',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(factoryName, style: textTheme.titleSmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sticky Bottom Action Bar
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            decoration: BoxDecoration(
              color: AppColors.getSurfaceColor(context),
              border: Border(top: BorderSide(color: AppColors.getBorderColor(context))),
            ),
            child: SafeArea(
              top: false,
              child: ElevatedButton.icon(
                onPressed: isAvailable
                    ? () {
                        ref.read(cartProvider.notifier).addItem(product, quantity: _quantity);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$_quantity × $title ajouté au panier !'),
                            backgroundColor: AppColors.primary,
                            action: SnackBarAction(
                              label: 'VOIR PANIER',
                              textColor: AppColors.white,
                              onPressed: () => context.push('/cart'),
                            ),
                          ),
                        );
                      }
                    : null,
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: Text(
                  isAvailable
                      ? 'Ajouter au panier · ${currencyFormat.format(effectivePrice * _quantity)} GNF'
                      : 'Rupture de stock',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _FloatingCircleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: AppColors.textPrimary, size: 20),
        ),
      ),
    );
  }
}

class _SpecItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _SpecItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
