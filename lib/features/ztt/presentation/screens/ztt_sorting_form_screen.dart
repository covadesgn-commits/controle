import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mobile/features/ztt/domain/models/factory_model.dart';
import 'package:mobile/features/ztt/presentation/providers/ztt_providers.dart';
import 'package:mobile/features/ztt/domain/models/ztt_report.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../core/constants/guinea_geography.dart';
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

  // Lieux de tri de la zone pilote (Labé) : Hafia est le quartier pilote.
  final List<String> _lieux = [
    'Sélectionner un lieu',
    ...GuineaGeography.labeSortingPlaces,
  ];

  String _selectedLieu = 'Sélectionner un lieu';
  String? _selectedFactoryId;
  String? _selectedFactoryName;
  bool _isLoading = false;
  /// Erreurs persistantes (V2 flux 37 : tri sans usine = silence total).
  /// Une SnackBar seule ne suffit pas : le message reste affiché sous le
  /// champ tant que l'utilisateur ne corrige pas.
  String? _lieuError;
  String? _factoryError;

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
      setState(() => _lieuError = 'Veuillez sélectionner un lieu de tri');
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      final snack = messenger.showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un lieu de tri'),
          duration: Duration(seconds: 3),
        ),
      );
      var snackClosed = false;
        unawaited(snack.closed.then((_) => snackClosed = true));
        Future.delayed(const Duration(seconds: 3), () {
          if (!snackClosed) snack.close();
      });
      return;
    }
    
    if (_selectedFactoryId == null) {
      setState(() => _factoryError = 'Veuillez sélectionner une usine destinataire');
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      final snack = messenger.showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner une usine destinataire'),
          duration: Duration(seconds: 3),
        ),
      );
      var snackClosed = false;
        unawaited(snack.closed.then((_) => snackClosed = true));
        Future.delayed(const Duration(seconds: 3), () {
          if (!snackClosed) snack.close();
      });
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
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        final snack = messenger.showSnackBar(
          const SnackBar(
            content: Text('Veuillez saisir au moins une quantité par type'),
            duration: Duration(seconds: 3),
          ),
        );
        var snackClosed = false;
          unawaited(snack.closed.then((_) => snackClosed = true));
          Future.delayed(const Duration(seconds: 3), () {
            if (!snackClosed) snack.close();
        });
        setState(() => _isLoading = false);
        return;
      }

      await ref.read(zttRepositoryProvider).submitSortingReport(
            selections: selections,
            factoryId: _selectedFactoryId!,
            locationName: _selectedLieu,
          );

      if (mounted) {
        // Le messenger est capturé AVANT le pop : afficher la SnackBar avec
        // le context de l'écran dépilé est fragile et la laissait affichée
        // indéfiniment (validation V1 : ~5 min sur 4 écrans).
        final messenger = ScaffoldMessenger.of(context);
        context.pop();
        final savedFactoryId = _selectedFactoryId;
        final savedFactoryName = _selectedFactoryName ?? 'Usine';
        messenger.hideCurrentSnackBar();
        // Fermeture explicite : le minuteur interne du ScaffoldMessenger
        // ne se declenche pas dans cette app (SnackBar panier restee visible
        // > 55 min en test malgre duration 2 s). Le messenger a ete capture
        // avant le pop, la fermeture programmee reste donc valide.
        final snack = messenger.showSnackBar(
          SnackBar(
            content: const Text('Opération de tri enregistrée et usine notifiée !'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Discuter',
              textColor: Colors.white,
              onPressed: () {
                if (savedFactoryId != null) {
                  context.push('/chat?contactId=$savedFactoryId&contactName=${Uri.encodeComponent(savedFactoryName)}&contactRole=usine');
                }
              },
            ),
          ),
        );
        var snackClosed = false;
          unawaited(snack.closed.then((_) => snackClosed = true));
          Future.delayed(const Duration(seconds: 4), () {
            if (!snackClosed) snack.close();
        });
        ref.invalidate(zttHistoryProvider);
      }
    } catch (e) {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        final snack = messenger.showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getErrorMessage(e)),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
        var snackClosed = false;
          unawaited(snack.closed.then((_) => snackClosed = true));
          Future.delayed(const Duration(seconds: 4), () {
            if (!snackClosed) snack.close();
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openFactoryPicker(List<FactoryModel> factories) async {
    if (factories.isEmpty) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      final snack = messenger.showSnackBar(
        const SnackBar(
          content: Text('Aucune usine enregistrée. Créez un compte usine d\'abord.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
      var snackClosed = false;
        unawaited(snack.closed.then((_) => snackClosed = true));
        Future.delayed(const Duration(seconds: 3), () {
          if (!snackClosed) snack.close();
      });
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
        _factoryError = null;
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
                      onChanged: (val) => setState(() {
                        _selectedLieu = val!;
                        _lieuError = null;
                      }),
                    ),
                    if (_lieuError != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _lieuError!,
                              style: const TextStyle(color: Colors.red, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 32),

                    // Répartition par type
                    const Text('Répartition par type (kg)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1F2937))),
                    const SizedBox(height: 16),
                    ..._typeControllers.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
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
                      );
                    }),
                    const SizedBox(height: 24),

                    // Usine destinataire
                    const Text('Usine destinataire *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4B5563))),
                    const SizedBox(height: 8),
                    _buildFactorySelector(factoriesAsync),
                    if (_factoryError != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _factoryError!,
                              style: const TextStyle(color: Colors.red, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_selectedFactoryId != null) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            context.push('/chat?contactId=$_selectedFactoryId&contactName=${Uri.encodeComponent(_selectedFactoryName ?? "Usine")}&contactRole=usine');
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
