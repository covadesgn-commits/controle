import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../providers/cart_provider.dart';
import '../providers/citoyen_providers.dart';
import '../../../../core/theme/app_colors.dart';

class CitoyenMarketplaceScreen extends ConsumerStatefulWidget {
  const CitoyenMarketplaceScreen({super.key});

  @override
  ConsumerState<CitoyenMarketplaceScreen> createState() => _CitoyenMarketplaceScreenState();
}

class _CitoyenMarketplaceScreenState extends ConsumerState<CitoyenMarketplaceScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final cartState = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Marketplace',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.getTextPrimaryColor(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Matériaux & Objets Valorisés',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      // Orders Button
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.getSurfaceColor(context),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.getBorderColor(context)),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.receipt_long_outlined, color: AppColors.primary, size: 20),
                          tooltip: 'Mes commandes',
                          onPressed: () => context.push('/citoyen/commandes'),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Cart Button with Badge
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.getSurfaceColor(context),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.getBorderColor(context)),
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.shopping_cart_outlined, color: AppColors.primary, size: 20),
                              tooltip: 'Panier',
                              onPressed: () => context.push('/cart'),
                            ),
                          ),
                          if (cartState.totalQuantity > 0)
                            Positioned(
                              right: 2,
                              top: 2,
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
                    ],
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Rechercher un pavé, brique, meuble...',
                  hintStyle: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => _searchController.clear(),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                  ),
                  filled: true,
                  fillColor: AppColors.getSurfaceColor(context),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Subtitle & Count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: productsAsync.when(
                  data: (products) {
                    final filtered = _filterProducts(products);
                    return Text(
                      '${filtered.length} produit(s) disponible(s)',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
                  loading: () => const SizedBox(height: 18),
                  error: (_, __) => const Text('Chargement impossible'),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Grid
            Expanded(
              child: productsAsync.when(
                data: (products) {
                  final filtered = _filterProducts(products);

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.storefront_outlined, size: 64, color: AppColors.getBorderColor(context)),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Aucun résultat pour "$_searchQuery"'
                                  : 'Aucun produit disponible',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.getTextSecondaryColor(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Essayez une autre recherche ou réinitialisez les filtres.'
                                  : 'Les produits apparaîtront dès qu\'une usine les publiera.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.68,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      return _ProductCard(product: product);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: AppColors.error, size: 48),
                        const SizedBox(height: 12),
                        Text('Erreur: $err', textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => ref.invalidate(productsProvider),
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _filterProducts(List<Map<String, dynamic>> all) {
    if (_searchQuery.isEmpty) return all;
    return all.where((p) {
      final name = (p['title'] ?? p['name'] ?? '').toString().toLowerCase();
      final cat = (p['category'] ?? '').toString().toLowerCase();
      final desc = (p['description'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery) || cat.contains(_searchQuery) || desc.contains(_searchQuery);
    }).toList();
  }
}

class _ProductCard extends ConsumerWidget {
  final Map<String, dynamic> product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');

    final String title = (product['name'] ?? product['title'] ?? 'Sans nom').toString();
    final String category = (product['category'] ?? 'Recyclé').toString();
    final String? imagePath = product['image'] as String?;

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

    return Container(
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOnPromo ? Colors.orange.shade300 : AppColors.getBorderColor(context),
          width: isOnPromo ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            context.push('/marketplace/product-detail', extra: product);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Region
              Expanded(
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                      child: Container(
                        width: double.infinity,
                        color: AppColors.getBackgroundColor(context),
                        child: imagePath != null
                            ? (imagePath.startsWith('http')
                                ? Image.network(
                                    imagePath,
                                    fit: BoxFit.cover,
                                    height: double.infinity,
                                    width: double.infinity,
                                    errorBuilder: (_, __, ___) =>
                                        const Icon(Icons.image_outlined, color: AppColors.textHint, size: 36),
                                  )
                                : Image.asset(
                                    imagePath,
                                    fit: BoxFit.cover,
                                    height: double.infinity,
                                    width: double.infinity,
                                    errorBuilder: (_, __, ___) =>
                                        const Icon(Icons.image_outlined, color: AppColors.textHint, size: 36),
                                  ))
                            : const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 36),
                      ),
                    ),
                    if (isOnPromo)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE65100),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            promoDiscount > 0 ? '-${promoDiscount.toInt()}%' : 'PROMO',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Info Section
              Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.getTextPrimaryColor(context),
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isOnPromo && promoPrice > 0) ...[
                                Text(
                                  '${currencyFormat.format(rawPrice)} GNF',
                                  style: TextStyle(
                                    fontSize: 10,
                                    decoration: TextDecoration.lineThrough,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                              Text(
                                '${currencyFormat.format(effectivePrice)} GNF',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isOnPromo ? const Color(0xFFE65100) : AppColors.getTextPrimaryColor(context),
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: isAvailable ? AppColors.primary : Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: isAvailable
                                  ? () {
                                      ref.read(cartProvider.notifier).addItem(product);
                                      final messenger = ScaffoldMessenger.of(context);
                                      messenger.hideCurrentSnackBar();
                                      // Fermeture explicite : voir product_detail_screen.dart
                                      final snack = messenger.showSnackBar(
                                        SnackBar(
                                          content: Text('$title ajouté au panier !'),
                                          backgroundColor: AppColors.primary,
                                          duration: const Duration(seconds: 2),
                                          action: SnackBarAction(
                                            label: 'PANIER',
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
                              borderRadius: BorderRadius.circular(8),
                              child: const Padding(
                                padding: EdgeInsets.all(6.0),
                                child: Icon(Icons.add_shopping_cart_rounded, color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
