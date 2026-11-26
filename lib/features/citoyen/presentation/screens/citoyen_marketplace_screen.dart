import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../../../../shared/widgets/covades_animated_entry.dart';
import '../../../../shared/widgets/covades_search_bar.dart';
import '../../../../shared/widgets/covades_state_view.dart';
import '../providers/cart_provider.dart';
import '../providers/citoyen_providers.dart';

class CitoyenMarketplaceScreen extends ConsumerStatefulWidget {
  const CitoyenMarketplaceScreen({super.key});

  @override
  ConsumerState<CitoyenMarketplaceScreen> createState() => _CitoyenMarketplaceScreenState();
}

class _CitoyenMarketplaceScreenState extends ConsumerState<CitoyenMarketplaceScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'tous';
  bool _onlyPromos = false;
  bool _onlyInStock = false;

  static const _categories = <({String key, String label, IconData icon})>[
    (key: 'tous', label: 'Tous', icon: Icons.apps_rounded),
    (key: 'briques', label: 'Briques', icon: Icons.grid_view_rounded),
    (key: 'meuble', label: 'Meubles', icon: Icons.chair_outlined),
    (key: 'décoration', label: 'Déco', icon: Icons.yard_outlined),
    (key: 'outil', label: 'Outils', icon: Icons.build_outlined),
    (key: 'accessoire', label: 'Accessoires', icon: Icons.shopping_bag_outlined),
    (key: 'autre', label: 'Autre', icon: Icons.category_outlined),
  ];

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

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filtrer les produits', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  value: _onlyPromos,
                  activeThumbColor: AppColors.primary,
                  title: const Text('Offres promotionnelles uniquement'),
                  onChanged: (v) {
                    setModalState(() => _onlyPromos = v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  value: _onlyInStock,
                  activeThumbColor: AppColors.primary,
                  title: const Text('En stock uniquement'),
                  onChanged: (v) {
                    setModalState(() => _onlyInStock = v);
                    setState(() {});
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _onlyPromos = false;
                            _onlyInStock = false;
                            _selectedCategory = 'tous';
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text('Réinitialiser'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Appliquer'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final cartState = ref.watch(cartProvider);
    final textTheme = Theme.of(context).textTheme;
    final hasActiveFilter = _onlyPromos || _onlyInStock || _selectedCategory != 'tous';

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => ref.invalidate(productsProvider),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Marketplace', style: textTheme.headlineMedium),
                        const SizedBox(height: 2),
                        Text(
                          'Matériaux & objets valorisés en Guinée',
                          style: textTheme.labelMedium?.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                    Row(
                      children: [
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
                        const SizedBox(width: AppSpacing.sm),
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
                  ],
                ),
              ),

              // Pill Search Bar + Filter Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.sm),
                child: CovadesSearchBar(
                  controller: _searchController,
                  hintText: 'Rechercher un pavé, brique, meuble...',
                  hasActiveFilter: hasActiveFilter,
                  onFilterTap: _openFilterSheet,
                ),
              ),

              // Circular Categories Strip
              SizedBox(
                height: 88,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xs),
                  itemCount: _categories.length,
                  itemBuilder: (context, idx) {
                    final cat = _categories[idx];
                    final isSelected = _selectedCategory == cat.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.md),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedCategory = cat.key),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: AppMotion.fast,
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.getSubtleSurfaceColor(context),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.getBorderColor(context),
                                ),
                              ),
                              child: Icon(
                                cat.icon,
                                size: 21,
                                color: isSelected ? AppColors.white : AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              cat.label,
                              style: textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.getTextSecondaryColor(context),
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Content
              Expanded(
                child: productsAsync.when(
                  data: (products) {
                    final promoItem = products.cast<Map<String, dynamic>?>().firstWhere(
                          (p) => p?['isOnPromo'] == true,
                          orElse: () => null,
                        );
                    final filtered = _filterProducts(products);

                    if (filtered.isEmpty) {
                      return CovadesEmptyView(
                        icon: Icons.storefront_outlined,
                        title: _searchQuery.isNotEmpty || hasActiveFilter
                            ? 'Aucun produit correspondant'
                            : 'Aucun produit disponible',
                        message: _searchQuery.isNotEmpty || hasActiveFilter
                            ? 'Essayez un autre mot-clé ou réinitialisez les filtres.'
                            : 'Les créations recyclées apparaîtront dès qu\'une usine les publiera.',
                        actionLabel: hasActiveFilter || _searchQuery.isNotEmpty ? 'Réinitialiser' : null,
                        onAction: hasActiveFilter || _searchQuery.isNotEmpty
                            ? () {
                                _searchController.clear();
                                setState(() {
                                  _selectedCategory = 'tous';
                                  _onlyPromos = false;
                                  _onlyInStock = false;
                                });
                              }
                            : null,
                      );
                    }

                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        if (promoItem != null && _searchQuery.isEmpty && _selectedCategory == 'tous')
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.xl,
                                AppSpacing.xs,
                                AppSpacing.xl,
                                AppSpacing.md,
                              ),
                              child: _FeaturedPromoCard(product: promoItem),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xl,
                              vertical: AppSpacing.xs,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Catalogue valorisé', style: textTheme.titleMedium),
                                Text(
                                  '${filtered.length} article(s)',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            AppSpacing.sm,
                            AppSpacing.xl,
                            AppSpacing.xxl,
                          ),
                          sliver: SliverGrid(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.67,
                              crossAxisSpacing: AppSpacing.md,
                              mainAxisSpacing: AppSpacing.md,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => CovadesAnimatedEntry(
                                index: index,
                                child: _ProductCard(product: filtered[index]),
                              ),
                              childCount: filtered.length,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                  loading: () => const CovadesLoadingView(itemCount: 4, itemHeight: 110),
                  error: (err, _) => CovadesErrorView(
                    message: 'Erreur de chargement du catalogue marketplace.',
                    onRetry: () => ref.invalidate(productsProvider),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _filterProducts(List<Map<String, dynamic>> all) {
    return all.where((p) {
      final name = (p['title'] ?? p['name'] ?? '').toString().toLowerCase();
      final cat = (p['category'] ?? '').toString().toLowerCase();
      final desc = (p['description'] ?? '').toString().toLowerCase();
      final stock = (p['stock'] as num?)?.toInt() ?? 0;

      if (_searchQuery.isNotEmpty &&
          !name.contains(_searchQuery) &&
          !cat.contains(_searchQuery) &&
          !desc.contains(_searchQuery)) {
        return false;
      }
      if (_selectedCategory != 'tous') {
        if (_selectedCategory == 'meuble') {
          if (cat != 'meuble' && cat != 'meubles') return false;
        } else if (cat != _selectedCategory) {
          return false;
        }
      }
      if (_onlyPromos && p['isOnPromo'] != true) return false;
      if (_onlyInStock && stock <= 0) return false;
      return true;
    }).toList();
  }
}

class _FeaturedPromoCard extends StatelessWidget {
  final Map<String, dynamic> product;

  const _FeaturedPromoCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final textTheme = Theme.of(context).textTheme;
    final String title = (product['name'] ?? product['title'] ?? 'Offre CoVaDeS').toString();
    final double rawPrice = (product['rawPrice'] as num?)?.toDouble() ?? 0.0;
    final double promoPrice = (product['promoPrice'] as num?)?.toDouble() ?? 0.0;
    final double promoDiscount = (product['promoDiscount'] as num?)?.toDouble() ?? 0.0;
    final double effectivePrice = promoPrice > 0
        ? promoPrice
        : (promoDiscount > 0 ? rawPrice * (1 - promoDiscount / 100) : rawPrice);
    final String? imagePath = product['image'] as String?;

    return CovadesTapScale(
      onTap: () => context.push('/marketplace/product-detail', extra: product),
      child: Container(
        padding: AppSpacing.cardPadding,
        decoration: AppDecorations.primaryTintedCard(context, radius: AppRadius.xl),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.pillBorder,
                    ),
                    child: Text(
                      promoDiscount > 0 ? 'OFFRE -${promoDiscount.toInt()}%' : 'OFFRE SPÉCIALE',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Text(
                        '${currencyFormat.format(effectivePrice)} GNF',
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (rawPrice > effectivePrice)
                        Text(
                          currencyFormat.format(rawPrice),
                          style: textTheme.bodySmall?.copyWith(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            ClipRRect(
              borderRadius: AppRadius.lgBorder,
              child: Container(
                width: 72,
                height: 72,
                color: AppColors.getSurfaceColor(context),
                child: imagePath != null && imagePath.startsWith('http')
                    ? Image.network(
                        imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.eco_rounded, color: AppColors.primary, size: 30),
                      )
                    : const Icon(Icons.eco_rounded, color: AppColors.primary, size: 30),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final Map<String, dynamic> product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final textTheme = Theme.of(context).textTheme;

    final String title = (product['name'] ?? product['title'] ?? 'Sans nom').toString();
    final String category = (product['category'] ?? 'Recyclé').toString();
    final String? imagePath = product['image'] as String?;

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
    final double recycledPct = (product['recycledMaterialPercentage'] as num?)?.toDouble() ?? 0.0;

    return CovadesTapScale(
      onTap: () => context.push('/marketplace/product-detail', extra: product),
      child: Container(
        decoration: AppDecorations.surfaceCard(
          context,
          radius: AppRadius.lg,
          borderColor: isOnPromo ? AppColors.warning : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                    child: Container(
                      width: double.infinity,
                      color: AppColors.getSubtleSurfaceColor(context),
                      child: imagePath != null
                          ? (imagePath.startsWith('http')
                              ? Image.network(
                                  imagePath,
                                  fit: BoxFit.cover,
                                  height: double.infinity,
                                  width: double.infinity,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.image_outlined,
                                    color: AppColors.getTextHintColor(context),
                                    size: 36,
                                  ),
                                )
                              : Image.asset(
                                  imagePath,
                                  fit: BoxFit.cover,
                                  height: double.infinity,
                                  width: double.infinity,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.image_outlined,
                                    color: AppColors.getTextHintColor(context),
                                    size: 36,
                                  ),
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
                          color: AppColors.warning,
                          borderRadius: AppRadius.smBorder,
                        ),
                        child: Text(
                          promoDiscount > 0 ? '-${promoDiscount.toInt()}%' : 'PROMO',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  else if (recycledPct > 0)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: AppRadius.smBorder,
                        ),
                        child: Text(
                          '${recycledPct.toInt()}% éco',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: AppSpacing.compactCardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    style: textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isOnPromo && promoPrice > 0)
                              Text(
                                '${currencyFormat.format(rawPrice)} GNF',
                                style: textTheme.labelSmall?.copyWith(
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            Text(
                              '${currencyFormat.format(effectivePrice)} GNF',
                              style: textTheme.labelLarge?.copyWith(
                                fontSize: 12.5,
                                color: isOnPromo
                                    ? AppColors.warning
                                    : AppColors.getTextPrimaryColor(context),
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Material(
                        color: isAvailable ? AppColors.primary : AppColors.getBorderColor(context),
                        borderRadius: AppRadius.smBorder,
                        child: InkWell(
                          onTap: isAvailable
                              ? () {
                                  ref.read(cartProvider.notifier).addItem(product);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('$title ajouté au panier !'),
                                      backgroundColor: AppColors.primary,
                                      duration: const Duration(seconds: 2),
                                      action: SnackBarAction(
                                        label: 'PANIER',
                                        textColor: AppColors.white,
                                        onPressed: () => context.push('/cart'),
                                      ),
                                    ),
                                  );
                                }
                              : null,
                          borderRadius: AppRadius.smBorder,
                          child: const Padding(
                            padding: EdgeInsets.all(7.0),
                            child: Icon(Icons.add_rounded, color: AppColors.white, size: 17),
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
    );
  }
}
