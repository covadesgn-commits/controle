import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/citoyen_repository.dart';
import '../providers/cart_provider.dart';
import '../providers/citoyen_providers.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _omPhoneController = TextEditingController();

  String _selectedCity = GuineaGeography.defaultCity;
  String _selectedCommune = GuineaGeography.defaultCommune;
  String _selectedPaymentMethod = 'orange_money'; // 'orange_money' or 'cash_on_delivery'
  bool _isSubmitting = false;
  bool _profileLoaded = false;

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _omPhoneController.dispose();
    super.dispose();
  }

  void _initProfileData(Map<String, dynamic>? profile) {
    if (_profileLoaded || profile == null) return;
    _profileLoaded = true;

    if (profile['phone'] != null && _phoneController.text.isEmpty) {
      _phoneController.text = profile['phone'].toString();
      _omPhoneController.text = profile['phone'].toString();
    }
    if (profile['location_address'] != null && _addressController.text.isEmpty) {
      _addressController.text = profile['location_address'].toString();
    }
    if (profile['location_commune'] != null) {
      final userCommune = profile['location_commune'].toString();
      // La ville se déduit de la commune : le profil ne stocke pas la ville,
      // donc chercher « Labé Centre » dans les communes de Conakry échouait
      // et laissait le défaut Ratoma.
      final userCity = profile['location_city']?.toString() ??
          GuineaGeography.cityForCommune(userCommune);
      if (userCity != null) {
        _selectedCity = userCity;
        final communes = GuineaGeography.citiesAndCommunes[userCity] ?? [];
        if (communes.contains(userCommune)) {
          _selectedCommune = userCommune;
        }
      }
    }
  }

  Future<void> _submitOrder(CartState cart) async {
    if (!_formKey.currentState!.validate()) return;

    if (cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre panier est vide.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final repository = ref.read(citoyenRepositoryProvider);
      final items = cart.items.map((i) => i.toOrderItem()).toList();

      final shippingAddress = {
        'address': _addressController.text.trim(),
        'city': _selectedCity,
        'commune': _selectedCommune,
        'phone': _phoneController.text.trim(),
      };

      final paymentRef = _selectedPaymentMethod == 'orange_money'
          ? 'OM-GN-${DateTime.now().millisecondsSinceEpoch}'
          : 'COD-${DateTime.now().millisecondsSinceEpoch}';

      final result = await repository.createOrder(
        items: items,
        shippingAddress: shippingAddress,
        paymentMethod: _selectedPaymentMethod,
        paymentReference: paymentRef,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (result['success'] == true) {
        final orderData = result['data'] as Map<String, dynamic>? ?? {};
        final orderId = orderData['_id'] ?? orderData['id'] ?? 'Nouvelle commande';

        // Clear cart and invalidate orders
        ref.read(cartProvider.notifier).clear();
        ref.invalidate(myOrdersProvider);

        // Show Success Modal
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogCtx) => AlertDialog(
            backgroundColor: AppColors.getSurfaceColor(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 54),
                ),
                const SizedBox(height: 16),
                Text(
                  'Commande validée !',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.getTextPrimaryColor(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Votre commande a été transmise avec succès aux unités de valorisation partenaires.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.getTextSecondaryColor(context),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.getBackgroundColor(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Référence :', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          Text('#${orderId.toString().substring(orderId.toString().length > 8 ? orderId.toString().length - 8 : 0)}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Paiement :', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          Text(
                            _selectedPaymentMethod == 'orange_money' ? 'Orange Money Guinée' : 'À la livraison',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogCtx).pop();
                      context.push('/citoyen/commandes');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Voir mes commandes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    context.go('/marketplace');
                  },
                  child: const Text('Retour à la boutique', style: TextStyle(color: AppColors.primary)),
                ),
              ],
            ),
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Erreur lors de la validation de la commande.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final cart = ref.watch(cartProvider);
    final profileAsync = ref.watch(userProfileProvider);

    profileAsync.whenData((p) => _initProfileData(p));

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
          'Mon Panier (${cart.totalQuantity})',
          style: TextStyle(
            color: AppColors.getTextPrimaryColor(context),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          if (cart.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.error),
              tooltip: 'Vider le panier',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Vider le panier ?'),
                    content: const Text('Tous les articles seront retirés de votre panier.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
                      TextButton(
                        onPressed: () {
                          ref.read(cartProvider.notifier).clear();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Vider', style: TextStyle(color: AppColors.error)),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: cart.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.remove_shopping_cart_outlined, size: 64, color: AppColors.primary),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Votre panier est vide',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.getTextPrimaryColor(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Découvrez nos pavés, briques et produits valorisés issus du recyclage local.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.getTextSecondaryColor(context),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.storefront_outlined, color: Colors.white),
                      label: const Text('Explorer la marketplace', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Articles list
                  Text(
                    'Articles commandés',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimaryColor(context),
                    ),
                  ),
                  const SizedBox(height: 12),

                  ...cart.items.map((item) => _CartItemTile(item: item)),

                  const SizedBox(height: 24),

                  // Shipping Information
                  Text(
                    'Adresse de livraison & Contact',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimaryColor(context),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // City / Commune
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedCity,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Ville',
                                  prefixIcon: Icon(Icons.location_city, size: 20, color: AppColors.primary),
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                                items: GuineaGeography.citiesAndCommunes.keys.map((c) {
                                  return DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _selectedCity = val;
                                      final list = GuineaGeography.citiesAndCommunes[val] ?? [];
                                      if (list.isNotEmpty) _selectedCommune = list.first;
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedCommune,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Commune',
                                  prefixIcon: Icon(Icons.map, size: 20, color: AppColors.primary),
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                                items: (GuineaGeography.citiesAndCommunes[_selectedCity] ?? []).map((commune) {
                                  return DropdownMenuItem(value: commune, child: Text(commune, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedCommune = val);
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Street / Address
                        TextFormField(
                          controller: _addressController,
                          decoration: const InputDecoration(
                            labelText: 'Adresse exacte / Quartier / Repère',
                            hintText: 'Ex: Kipé Centre Émetteur, face pharmacie',
                            prefixIcon: Icon(Icons.home_outlined, size: 20, color: AppColors.primary),
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                          validator: (val) => (val == null || val.trim().isEmpty) ? 'Veuillez saisir votre adresse' : null,
                        ),

                        const SizedBox(height: 14),

                        // Phone
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Numéro de téléphone de contact',
                            hintText: 'Ex: 620 00 00 00',
                            prefixIcon: Icon(Icons.phone_outlined, size: 20, color: AppColors.primary),
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                          validator: (val) => (val == null || val.trim().isEmpty) ? 'Numéro de contact requis' : null,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Payment Method
                  Text(
                    'Mode de règlement',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimaryColor(context),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                    ),
                    child: Column(
                      children: [
                        RadioListTile<String>(
                          value: 'orange_money',
                          groupValue: _selectedPaymentMethod,
                          activeColor: AppColors.primary,
                          title: const Row(
                            children: [
                              Icon(Icons.phone_android, color: Color(0xFFFF6600), size: 22),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text('Orange Money Guinée', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                          subtitle: const Text('Paiement sécurisé instantané', style: TextStyle(fontSize: 12)),
                          onChanged: (val) => setState(() => _selectedPaymentMethod = val!),
                        ),
                        if (_selectedPaymentMethod == 'orange_money')
                          Padding(
                            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 14),
                            child: TextFormField(
                              controller: _omPhoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'Numéro Orange Money',
                                hintText: '62X XX XX XX',
                                prefixIcon: const Icon(Icons.payment, size: 18, color: Color(0xFFFF6600)),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                        const Divider(height: 1),
                        RadioListTile<String>(
                          value: 'cash_on_delivery',
                          groupValue: _selectedPaymentMethod,
                          activeColor: AppColors.primary,
                          title: const Row(
                            children: [
                              Icon(Icons.payments_outlined, color: AppColors.primary, size: 22),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text('Paiement à la livraison', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                          subtitle: const Text('Règlement en espèces à réception des articles', style: TextStyle(fontSize: 12)),
                          onChanged: (val) => setState(() => _selectedPaymentMethod = val!),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Order Summary Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Récapitulatif financier',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Articles (${cart.totalQuantity})', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                            Text('${currencyFormat.format(cart.totalAmount)} GNF', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Livraison CoVaDeS', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                            Text('Gratuite', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'TOTAL À PAYER',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${currencyFormat.format(cart.totalAmount)} GNF',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Validation Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : () => _submitOrder(cart),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : Text(
                              'Confirmer la commande (${currencyFormat.format(cart.totalAmount)} GNF)',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _CartItemTile extends ConsumerWidget {
  final CartItem item;

  const _CartItemTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: Row(
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 52,
              height: 52,
              color: AppColors.getBackgroundColor(context),
              child: item.image != null
                  ? (item.image!.startsWith('http')
                      ? Image.network(
                          item.image!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 22),
                        )
                      : Image.asset(
                          item.image!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 22),
                        ))
                  : const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 22),
            ),
          ),

          const SizedBox(width: 10),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.category.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.getTextPrimaryColor(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${currencyFormat.format(item.price)} GNF / ${item.unit}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.getTextSecondaryColor(context),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),

          // Quantity controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 19),
                color: AppColors.getTextSecondaryColor(context),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: () {
                  ref.read(cartProvider.notifier).updateQuantity(item.productId, item.quantity - 1);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '${item.quantity}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 19),
                color: AppColors.primary,
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: item.quantity < item.stock
                    ? () {
                        ref.read(cartProvider.notifier).updateQuantity(item.productId, item.quantity + 1);
                      }
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.error),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: () {
                  ref.read(cartProvider.notifier).removeItem(item.productId);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
