import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/notification_badge_icon.dart';
import '../../domain/models/factory_product.dart';
import '../providers/usine_providers.dart';
import '../widgets/product_card.dart';
import '../widgets/custom_button.dart';

class UsineProductionScreen extends ConsumerStatefulWidget {
  const UsineProductionScreen({super.key});

  @override
  ConsumerState<UsineProductionScreen> createState() => _UsineProductionScreenState();
}

class _UsineProductionScreenState extends ConsumerState<UsineProductionScreen> {
  final _currencyFormat = NumberFormat('#,###', 'fr_FR');

  void _showCreateProductModal() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final priceController = TextEditingController();
    final stockController = TextEditingController(text: '10');
    final discountController = TextEditingController(text: '10');
    File? selectedProductImage;
    String selectedCategory = 'briques';
    bool isOnPromo = false;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final rawPrice = double.tryParse(priceController.text) ?? 0.0;
            final rawDiscount = double.tryParse(discountController.text) ?? 0.0;
            final calculatedPromoPrice = rawPrice > 0 && rawDiscount > 0
                ? rawPrice * (1 - (rawDiscount / 100))
                : rawPrice;

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Publier un produit recyclé',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: nameController,
                      label: 'Nom de l\'article',
                      hint: 'Ex: Pavés en plastique recyclé, Briques écologiques',
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: descController,
                      label: 'Description du produit',
                      hint: 'Qualité, dimensions, matière première utilisée...',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Catégorie',
                      style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedCategory,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: 'briques', child: Text('Matériaux de construction & Pavés')),
                            DropdownMenuItem(value: 'meubles', child: Text('Mobilier & Décoration')),
                            DropdownMenuItem(value: 'outil', child: Text('Outillage & Contenants')),
                            DropdownMenuItem(value: 'autre', child: Text('Autre produit recyclé')),
                          ],
                          onChanged: (val) {
                            if (val != null) setModalState(() => selectedCategory = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: priceController,
                            label: 'Prix unitaire (GNF)',
                            hint: 'Ex: 25000',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setModalState(() {}),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: stockController,
                            label: 'Quantité en stock',
                            hint: 'Ex: 100',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Photo du produit',
                      style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    if (selectedProductImage != null) ...[
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(
                              selectedProductImage!,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white, size: 18),
                                padding: EdgeInsets.zero,
                                onPressed: () => setModalState(() => selectedProductImage = null),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () async {
                                final XFile? img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 75);
                                if (img != null) {
                                  setModalState(() => selectedProductImage = File(img.path));
                                }
                              },
                              icon: const Icon(Icons.camera_alt_outlined, size: 18),
                              label: const Text('Caméra', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                              onPressed: () async {
                                final XFile? img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
                                if (img != null) {
                                  setModalState(() => selectedProductImage = File(img.path));
                                }
                              },
                              icon: const Icon(Icons.photo_library_outlined, size: 18),
                              label: const Text('Galerie', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Promotion Card Section
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isOnPromo ? const Color(0xFFFFF8E1) : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isOnPromo ? Colors.orange.shade300 : Colors.grey.shade200,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.local_offer_outlined,
                                    color: isOnPromo ? const Color(0xFFE65100) : Colors.grey,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Mettre en promotion',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ],
                              ),
                              Switch.adaptive(
                                value: isOnPromo,
                                activeTrackColor: AppColors.primary,
                                onChanged: (val) => setModalState(() => isOnPromo = val),
                              ),
                            ],
                          ),
                          if (isOnPromo) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    controller: discountController,
                                    label: 'Réduction (%)',
                                    hint: 'Ex: 20',
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setModalState(() {}),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Prix promo calculé',
                                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: Colors.orange.shade300),
                                        ),
                                        child: Text(
                                          '${_currencyFormat.format(calculatedPromoPrice)} GNF',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Color(0xFFE65100),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Ce produit apparaîtra avec le badge PROMO et le prix barré sur la Marketplace Citoyen.',
                              style: TextStyle(fontSize: 11, color: Color(0xFFBF360C)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: CustomButton(
                        onPressed: isSubmitting
                            ? () {}
                            : () async {
                                final name = nameController.text.trim();
                                final price = double.tryParse(priceController.text) ?? 0.0;
                                final stock = int.tryParse(stockController.text) ?? 1;

                                if (name.isEmpty || price <= 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Veuillez entrer un nom et un prix valide.')),
                                  );
                                  return;
                                }

                                final nav = Navigator.of(context);
                                final messenger = ScaffoldMessenger.of(context);

                                setModalState(() => isSubmitting = true);
                                try {
                                  final discount = double.tryParse(discountController.text) ?? 0.0;
                                  final pPrice = isOnPromo && discount > 0 ? price * (1 - discount / 100) : price;

                                  final newProduct = FactoryProduct(
                                    id: '',
                                    factoryId: '',
                                    name: name,
                                    description: descController.text.trim(),
                                    price: price,
                                    stock: stock,
                                    category: selectedCategory,
                                    isOnPromo: isOnPromo,
                                    promoDiscount: isOnPromo ? discount : 0.0,
                                    promoPrice: isOnPromo ? pPrice : 0.0,
                                  );

                                  await ref.read(usineRepositoryProvider).createProduct(
                                    newProduct,
                                    imageFile: selectedProductImage,
                                  );
                                  ref.invalidate(factoryProductsProvider);

                                  if (mounted) {
                                    nav.pop();
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        backgroundColor: AppColors.primary,
                                        content: Text('Produit publié avec succès sur la marketplace !'),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(content: Text('Erreur: $e')),
                                    );
                                  }
                                }
                              },
                        text: isSubmitting ? 'Publication en cours...' : 'Publier sur la Marketplace',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 13),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(factoryProductsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Marketplace & Produits',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        actions: const [
          NotificationBadgeIcon(
            targetRoute: '/usine/notifications',
          ),
          SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => ref.invalidate(factoryProductsProvider),
        child: productsAsync.when(
          data: (products) {
            final promoCount = products.where((p) => p.isOnPromo).length;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${products.length}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.primary),
                              ),
                              const SizedBox(height: 2),
                              const Text('Articles publiés', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Container(height: 36, width: 1, color: Colors.grey.shade300),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$promoCount',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFFE65100)),
                                ),
                                const SizedBox(height: 2),
                                const Text('En promotion', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Catalogue de vos produits',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      Text(
                        '${products.length} référence(s)',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (products.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.storefront_outlined, size: 48, color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            const Text(
                              'Aucun produit créé pour le moment.',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Publiez vos produits recyclés pour les rendre visibles aux citoyens.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...products.map((product) {
                      return ProductCard(
                        name: product.name,
                        price: '${_currencyFormat.format(product.price)} GNF',
                        status: product.stock > 0 ? 'En vente' : 'Rupture',
                        imageUrl: product.imageUrl,
                        isOnPromo: product.isOnPromo,
                        promoDiscount: product.promoDiscount,
                        promoPrice: product.promoPrice,
                      );
                    }),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (err, _) => Center(child: Text('Erreur: $err')),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateProductModal,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Créer un produit',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
