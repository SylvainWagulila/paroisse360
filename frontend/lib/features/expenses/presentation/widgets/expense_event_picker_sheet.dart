import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../events/data/models/event_model.dart';
import '../../../events/presentation/providers/event_providers.dart';
import '../../data/models/expense_model.dart';

/// Sélecteur modal d'événement connecté à l'API `/events` (hors annulés).
class ExpenseEventPickerSheet extends ConsumerStatefulWidget {
  const ExpenseEventPickerSheet({
    super.key,
    this.selectedEventId,
  });

  final int? selectedEventId;

  static Future<ExpenseEvent?> show(
    BuildContext context, {
    int? selectedEventId,
  }) {
    return showModalBottomSheet<ExpenseEvent>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          ExpenseEventPickerSheet(selectedEventId: selectedEventId),
    );
  }

  @override
  ConsumerState<ExpenseEventPickerSheet> createState() =>
      _ExpenseEventPickerSheetState();
}

class _ExpenseEventPickerSheetState
    extends ConsumerState<ExpenseEventPickerSheet> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  bool _isLoading = true;
  String? _error;
  List<EventModel> _events = const [];

  @override
  void initState() {
    super.initState();
    _fetchEvents('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchEvents(String search) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final page = await ref.read(eventRepositoryProvider).list(
            EventListParams(
              search: search.trim().isEmpty ? null : search.trim(),
              perPage: 25,
            ),
          );
      if (!mounted) return;
      // Le backend interdit d'associer une dépense à un événement annulé.
      final selectable = page.events
          .where((e) => e.status != EventStatus.cancelled)
          .toList(growable: false);
      setState(() {
        _events = selectable;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger la liste des événements.';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _fetchEvents(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spaceXL,
        AppDimensions.spaceMD,
        AppDimensions.spaceXL,
        AppDimensions.spaceLG + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.dividerLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceLG),
          Text(
            'Associer un événement',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Rechercher un événement…',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              filled: true,
              fillColor: AppColors.surfaceLightCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
                borderSide: const BorderSide(color: AppColors.borderLightSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
                borderSide: const BorderSide(color: AppColors.borderLightSubtle),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceMD),
                            TextButton.icon(
                              onPressed: () => _fetchEvents(_searchCtrl.text),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      )
                    : _events.isEmpty
                        ? Center(
                            child: Text(
                              'Aucun événement actif disponible.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _events.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final event = _events[index];
                              final isSelected =
                                  event.id == widget.selectedEventId;
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppDimensions.spaceXS,
                                  vertical: 2,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.surfaceLightCard,
                                  foregroundColor: AppColors.primary,
                                  child: const Icon(
                                    Icons.event_available_outlined,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  event.title,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  event.statusLabel,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                trailing: isSelected
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.success,
                                      )
                                    : null,
                                onTap: () => Navigator.of(context).pop(
                                  ExpenseEvent(
                                    id: event.id,
                                    title: event.title,
                                    status: event.status,
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

