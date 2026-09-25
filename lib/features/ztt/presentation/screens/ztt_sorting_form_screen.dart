import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mobile/features/ztt/domain/models/factory_model.dart';
import 'package:mobile/features/ztt/presentation/providers/ztt_providers.dart';
import 'package:mobile/features/ztt/domain/models/ztt_report.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../core/theme/app_colors.dart';

class ZttSortingFormScreen extends ConsumerStatefulWidget {
  const ZttSortingFormScreen({super.key});

  @override
  ConsumerState<ZttSortingFormScreen> createState() => _ZttSortingFormScreenState();
}

class _ZttSortingFormScreenState extends ConsumerState<ZttSortingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _totalWeightController = TextEditingController();
  
  final Map<String, TextEditingController> _typeControllers = {
    'Plastique': TextEditingController(),
    'Organique': TextEditingController(),
    'Verre': TextEditingController(),
    'Carton': TextEditingController(),
    'Fer / Métal': TextEditingController(),
    'Débris': TextEditingController(),
    'Sans intérêt': TextEditingController(),
  };

  final Map<String, Color> _typeColors = {
    'Plastique': const Color(0xFF00E676),
    'Organique': const Color(0xFFFF9800),
    'Verre': const Color(0xFF2196F3),
    'Carton': const Color(0xFFD97706),
    'Fer / Métal': const Color(0xFF64748B),
    'Débris': const Color(0xFFEF4444),
    'Sans intérêt': const Color(0xFFCBD5E1),
  };

  final List<String> _lieux = [
    'Sélectionner un lieu',
    'Ratoma',
    'Matoto',
    'Kaloum',
    'Dixinn',
    'Matam'
  ];

  String _selectedLieu = 'Sélectionner un lieu';
  String? _selectedFactoryId;
  String? _selectedFactoryName;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Add listeners to type controllers to update total weight
    for (var controller in _typeControllers.values) {
      controller.addListener(_updateTotalWeight);
    }
  }

  void _updateTotalWeight() {
    double total = 0;
    for (var controller in _typeControllers.values) {
      final val = double.tryParse(controller.text) ?? 0;
      total += val;
    }
    setState(() {
      _totalWeightController.text = total > 0 ? total.toStringAsFixed(1) : '';
    });
  }

  @override
  void dispose() {
    _totalWeightController.dispose();
    for (var controller in _typeControllers.values) {
      controller.removeListener(_updateTotalWeight);
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedLieu == 'Sélectionner un lieu') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un lieu de tri')),
      );
      return;
    }
    
    if (_selectedFactoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une usine destinataire')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final selections = _typeControllers.entries
          .where((e) => e.value.text.isNotEmpty)
          .map((e) => WasteTypeSelection(
                type: e.key,
                weight: double.parse(e.value.text),
              ))
          .toList();

      if (selections.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez saisir au moins une quantité par type')),
        );
        setState(() => _isLoading = false);
        return;
      }

      await ref.read(zttRepositoryProvider).submitSortingReport(
            selections: selections,
            factoryId: _selectedFactoryId!,
            locationName: _selectedLieu,
          );

      if (mounted) {
        context.pop();
        final savedFactoryId = _selectedFactoryId;
        final savedFactoryName = _selectedFactoryName ?? 'Usine';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Opération de tri enregistrée et usine notifiée !'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Discuter',
              textColor: Colors.white,
              onPressed: () {
                if (savedFactoryId != null) {
                  context.push('/chat?contactId=$savedFactoryId&contactName=${Uri.encodeComponent(savedFactoryName)}&role=usine');
                }
              },
            ),
          ),
        );
        ref.invalidate(zttHistoryProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getErrorMessage(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openFactoryPicker(List<FactoryModel> factories) async {
    if (factories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucune usine enregistrée. Créez un compte usine d\'abord.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final selected = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Sélectionner une usine',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: factories.length,
                  itemBuilder: (context, index) {
                    final factory = factories[index];
                    final subtitle = factory.specializedWasteTypes.isNotEmpty
                        ? factory.specializedWasteTypes.join(', ')
                        : factory.description;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primaryLighter.withValues(alpha: 0.35),
                        child: const Icon(Icons.factory, color: AppColors.primary),
                      ),
                      title: Text(factory.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: subtitle.isNotEmpty
                          ? Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis)
                          : null,
                      trailing: _selectedFactoryId == factory.id
                          ? const Icon(Icons.check_circle, color: AppColors.primary)
                          : null,
                      onTap: () => Navigator.pop(ctx, {
                        'id': factory.id,
                        'name': factory.name,
                      }),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (selected != null) {
      setState(() {
        _selectedFactoryId = selected['id'];
        _selectedFactoryName = selected['name'];
      });
    }
  }

  Widget _buildFactorySelector(AsyncValue<List<FactoryModel>> factoriesAsync) {
    return factoriesAsync.when(
      data: (factories) => InkWell(
        onTap: () => _openFactoryPicker(factories),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          child: Text(
            _selectedFactoryName ?? 'Sélectionner une usine',
            style: TextStyle(
              fontSize: 15,
              color: _selectedFactoryName != null
                  ? const Color(0xFF1F2937)
                  : const Color(0xFF4B5563),
            ),
          ),
        ),
      ),
      loading: () => const Center(child: LinearProgressIndicator(color: AppColors.primary)),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Impossible de charger les usines : $e', style: const TextStyle(color: Colors.red, fontSize: 13)),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => ref.invalidate(zttFactoriesProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final factoriesAsync = ref.watch(zttFactoriesProvider);
    final String currentDate = DateFormat('EEEE d MMMM y à HH:mm', 'fr_FR').format(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Nouveau tri', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => context.pop(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date & Heure
                    const Row(
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 16, color: Colors.grey),
                        SizedBox(width: 8),
                        Text('Date et heure', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4B5563))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        currentDate,
                        style: const TextStyle(fontSize: 15, color: Color(0xFF4B5563)),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Poids Total
                    const Text('Poids total (kg) *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4B5563))),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _totalWeightController,
                      keyboardType: TextInputType.number,
                      readOnly: true, // Auto-calculated
                      decoration: InputDecoration(
                        hintText: 'Le total se calculera automatiquement',
                        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFFF3F4F6),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Requis';
                        }
                        if (double.tryParse(value) == null) {
                          return 'Invalide';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Lieu du tri
                    const Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                        SizedBox(width: 8),
                        Text('Lieu du tri *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4B5563))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedLieu,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      items: _lieux.map((l) {
                        return DropdownMenuItem(value: l, child: Text(l, style: const TextStyle(fontSize: 15)));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedLieu = val!),
                    ),
                    const SizedBox(height: 32),

                    // Répartition par type
                    const Text('Répartition par type (kg)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1F2937))),
                    const SizedBox(height: 16),
                    ..._typeControllers.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _typeColors[entry.key],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: entry.value,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  hintText: entry.key,
                                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                                  filled: true,
                                  fillColor: const Color(0xFFF9FAFB),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  isDense: true,
                                ),
                                validator: (value) {
                                  if (value != null && value.isNotEmpty) {
                                    if (double.tryParse(value) == null) {
                                      return 'Inv';
                                    }
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 24),

                    // Usine destinataire
                    const Text('Usine destinataire *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4B5563))),
                    const SizedBox(height: 8),
                    _buildFactorySelector(factoriesAsync),
                    if (_selectedFactoryId != null) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            context.push('/chat?contactId=$_selectedFactoryId&contactName=${Uri.encodeComponent(_selectedFactoryName ?? "Usine")}&role=usine');
                          },
                          icon: const Icon(Icons.chat_outlined, size: 16, color: AppColors.primary),
                          label: Text(
                            'Discuter avec ${_selectedFactoryName ?? "l'usine"}',
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),

                    // Boutons
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: () => context.pop(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF3F4F6),
                                foregroundColor: const Color(0xFF4B5563),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text('Annuler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _isLoading 
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text('Valider le tri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
