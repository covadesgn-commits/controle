import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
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

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final product = widget.product;
    final cartState = ref.watch(cartProvider);

    final String title = (product['name'] ?? product['title'] ?? 'Produit valorisé').toString();
    final String category = (product['category'] ?? 'Recyclé').toString();
    final String description = (product['description'] ?? 'Ce produit écologique est fabriqué localement à partir de matières premières recyclées issues des centres de tri de Guinée.').toString();

    final double rawPrice = (product['rawPrice'] as num?)?.toDouble() ?? 
                            (product['price'] as num?)?.toDouble() ?? 0.0;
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
    final double recycledPercentage = (product['recycledMaterialPercentage'] as num?)?.toDouble() ?? 0.0;
    final String unit = (product['unit'] ?? 'unité').toString();

    final String? image = product['image'] as String? ??
      ((product['images'] is List && (product['images'] as List).isNotEmpty)
        ? (product['images'] as List)[0]?.toString()
        : null);

    // Factory name
    String factoryName = 'Usine de valorisation partenaire';
    if (product['factory'] is Map) {
      factoryName = product['factory']['name'] ?? 
                    product['factory']['factoryInfo']?['companyName'] ?? 
                    'Unité industrielle CoVaDeS';
    }

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        backgroundColor: AppColors.getSurfaceColor(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.getTextPrimaryColor(context)),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Détail du produit',
          style: TextStyle(
            color: AppColors.getTextPrimaryColor(context),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.shopping_cart_outlined, color: AppColors.getTextPrimaryColor(context)),
                onPressed: () => context.push('/cart'),
              ),
              if (cartState.totalQuantity > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '${cartState.totalQuantity}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Image
                  Container(
                    height: 280,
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
                                    errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, size: 80, color: AppColors.textHint),
                                  )
                                : Image.asset(
                                    image,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, size: 80, color: AppColors.textHint),
                                  ))
                            : const Icon(Icons.inventory_2_outlined, size: 80, color: AppColors.primary),
                        ),
                        if (isOnPromo)
                          Positioned(
                            top: 16,
                            left: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE65100),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                promoDiscount > 0 ? '-${promoDiscount.toInt()}% EN PROMO' : 'OFFRE SPÉCIALE',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Product Details Container
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Badges Row
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                category.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            if (recycledPercentage > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.eco, size: 13, color: Color(0xFF2E7D32)),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${recycledPercentage.toInt()}% Recyclé',
                                      style: const TextStyle(
                                        color: Color(0xFF2E7D32),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Title
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.getTextPrimaryColor(context),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Pricing and Stock
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isOnPromo && promoPrice > 0)
                                  Text(
                                    '${currencyFormat.format(rawPrice)} GNF',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.getTextSecondaryColor(context),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                Text(
                                  '${currencyFormat.format(effectivePrice)} GNF',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: isOnPromo ? const Color(0xFFE65100) : AppColors.primary,
                                  ),
                                ),
                                Text(
                                  'Prix par $unit',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.getTextSecondaryColor(context),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isAvailable
                                    ? AppColors.primary.withValues(alpha: 0.1)
                                    : AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isAvailable ? Icons.check_circle_outline : Icons.cancel_outlined,
                                    size: 16,
                                    color: isAvailable ? AppColors.primary : AppColors.error,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isAvailable ? 'En stock ($stock)' : 'Épuisé',
                                    style: TextStyle(
                                      color: isAvailable ? AppColors.primary : AppColors.error,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 16),

                        // Factory Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.getSurfaceColor(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.getBorderColor(context)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.factory_outlined, color: AppColors.primary, size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Producteur certifié CoVaDeS',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      factoryName,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.getTextPrimaryColor(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.verified, color: AppColors.primary, size: 20),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Description
                        Text(
                          'Description du produit',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.getTextPrimaryColor(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.getTextSecondaryColor(context),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Ecologic Impact Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F8E9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFC5E1A5)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.recycling_rounded, color: Color(0xFF33691E), size: 28),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Chaque achat soutient directement l\'économie circulaire et la réduction des déchets sauvages en Guinée.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF33691E),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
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

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.getSurfaceColor(context),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  // Quantity selector
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.getBorderColor(context)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove, size: 18),
                          onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                        ),
                        Text(
                          '$_quantity',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.getTextPrimaryColor(context),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, size: 18),
                          onPressed: _quantity < stock ? () => setState(() => _quantity++) : null,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Add to cart button
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isAvailable
                          ? () {
                              ref.read(cartProvider.notifier).addItem(product, quantity: _quantity);
                              final messenger = ScaffoldMessenger.of(context);
                              messenger.hideCurrentSnackBar();
                              // Fermeture explicite : le minuteur interne du
                              // ScaffoldMessenger ne se declenche pas dans cette app
                              // (SnackBar restee visible > 55 min en test).
                              final snack = messenger.showSnackBar(
                                SnackBar(
                                  content: Text('$_quantity x $title ajouté(s) au panier !'),
                                  backgroundColor: AppColors.primary,
                                  duration: const Duration(seconds: 2),
                                  action: SnackBarAction(
                                    label: 'VOIR PANIER',
                                    textColor: Colors.white,
                                    onPressed: () => context.push('/cart'),
                                  ),
                                ),
                              );
                              var snackClosed = false;
                                unawaited(snack.closed.then((_) => snackClosed = true));
                                Future.delayed(const Duration(seconds: 2), () {
                                  if (!snackClosed) snack.close();
                              });
                            }
                          : null,
                      icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 18),
                      label: const Text(
                        'Ajouter au panier',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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
    );
  }
}
