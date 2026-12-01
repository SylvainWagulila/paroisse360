import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/event_model.dart';
import 'event_list_widgets.dart';

/// Feuille de filtres et de tri pour la liste des événements.
///
/// Propose uniquement les paramètres réellement supportés par `ListEventsRequest` :
/// `status`, `type`, `start_date`, `end_date`, `sort_by` et `sort_order`.
class EventFilterSheet extends StatefulWidget {
  const EventFilterSheet({
    super.key,
    required this.currentParams,
  });

  final EventListParams currentParams;

  static Future<EventListParams?> show(
    BuildContext context,
    EventListParams currentParams,
  ) {
    return showModalBottomSheet<EventListParams>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EventFilterSheet(currentParams: currentParams),
    );
  }

  @override
  State<EventFilterSheet> createState() => _EventFilterSheetState();
}

class _EventFilterSheetState extends State<EventFilterSheet> {
  String? _status;
  String? _type;
  DateTime? _startDate;
  DateTime? _endDate;
  late String _sortBy;
  late String _sortOrder;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    _status = widget.currentParams.status;
    _type = widget.currentParams.type;
    _startDate = widget.currentParams.startDate != null
        ? DateTime.tryParse(widget.currentParams.startDate!)
        : null;
    _endDate = widget.currentParams.endDate != null
        ? DateTime.tryParse(widget.currentParams.endDate!)
        : null;
    _sortBy = widget.currentParams.sortBy;
    _sortOrder = widget.currentParams.sortOrder;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? _startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _dateError = null;
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  void _apply() {
    if (_startDate != null &&
        _endDate != null &&
        _endDate!.isBefore(_startDate!)) {
      setState(() {
        _dateError =
            'La date de fin doit être postérieure ou égale à la date de début.';
      });
      return;
    }

    Navigator.of(context).pop(
      widget.currentParams.copyWith(
        status: _status,
        clearStatus: _status == null,
        type: _type,
        clearType: _type == null,
        startDate: _startDate != null
            ? EventDateFormatter.formatApiDate(_startDate!)
            : null,
        clearStartDate: _startDate == null,
        endDate: _endDate != null
            ? EventDateFormatter.formatApiDate(_endDate!)
            : null,
        clearEndDate: _endDate == null,
        sortBy: _sortBy,
        sortOrder: _sortOrder,
        page: 1,
      ),
    );
  }

  void _reset() {
    Navigator.of(context).pop(
      EventListParams(
        search: widget.currentParams.search,
        perPage: widget.currentParams.perPage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.lightSheetGradient,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spaceXL,
        AppDimensions.spaceMD,
        AppDimensions.spaceXL,
        MediaQuery.of(context).viewInsets.bottom + AppDimensions.space2XL,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderLightSubtle,
                  borderRadius: AppDimensions.borderRadiusPill,
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtrer et trier',
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text('Réinitialiser'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceMD),

            // ── Statut ───────────────────────────────────────────────────
            Text(
              'Statut',
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Tous',
                  selected: _status == null,
                  onTap: () => setState(() => _status = null),
                ),
                for (final s in EventStatus.all)
                  _FilterChip(
                    label: EventStatus.labelOf(s),
                    selected: _status == s,
                    onTap: () => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Type ─────────────────────────────────────────────────────
            Text(
              'Type d\'événement',
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Tous',
                  selected: _type == null,
                  onTap: () => setState(() => _type = null),
                ),
                for (final entry in EventTypeHelper.knownLabels.entries)
                  _FilterChip(
                    label: entry.value,
                    selected: _type == entry.key,
                    onTap: () => setState(() => _type = entry.key),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Période ──────────────────────────────────────────────────
            Text(
              'Période',
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Row(
              children: [
                Expanded(
                  child: _DatePickChip(
                    label: 'Du',
                    value: _startDate != null
                        ? EventDateFormatter.formatDate(_startDate!)
                        : null,
                    onTap: () => _pickDate(isStart: true),
                    onClear: _startDate != null
                        ? () => setState(() {
                              _startDate = null;
                              _dateError = null;
                            })
                        : null,
                  ),
                ),
                const SizedBox(width: AppDimensions.spaceMD),
                Expanded(
                  child: _DatePickChip(
                    label: 'Au',
                    value: _endDate != null
                        ? EventDateFormatter.formatDate(_endDate!)
                        : null,
                    onTap: () => _pickDate(isStart: false),
                    onClear: _endDate != null
                        ? () => setState(() {
                              _endDate = null;
                              _dateError = null;
                            })
                        : null,
                  ),
                ),
              ],
            ),
            if (_dateError != null) ...[
              const SizedBox(height: AppDimensions.spaceXS),
              Text(
                _dateError!,
                style: textTheme.bodySmall?.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Tri ──────────────────────────────────────────────────────
            Text(
              'Trier par',
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                for (final item in const [
                  ('starts_at', 'Date de début'),
                  ('title', 'Titre'),
                  ('status', 'Statut'),
                  ('created_at', 'Création'),
                ])
                  _FilterChip(
                    label: item.$2,
                    selected: _sortBy == item.$1,
                    onTap: () => setState(() => _sortBy = item.$1),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Row(
              children: [
                _FilterChip(
                  label: 'Décroissant',
                  selected: _sortOrder == 'desc',
                  onTap: () => setState(() => _sortOrder = 'desc'),
                ),
                const SizedBox(width: AppDimensions.spaceSM),
                _FilterChip(
                  label: 'Croissant',
                  selected: _sortOrder == 'asc',
                  onTap: () => setState(() => _sortOrder = 'asc'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.space2XL),

            // ── Bouton Appliquer ─────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: AppDimensions.buttonHeight,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnDarkPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusCard,
                  ),
                ),
                child: const Text('Appliquer les filtres'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceSM,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceLightCard,
          borderRadius: AppDimensions.borderRadiusPill,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.borderLightSubtle,
          ),
        ),
        child: Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: selected
                ? AppColors.textOnDarkPrimary
                : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DatePickChip extends StatelessWidget {
  const _DatePickChip({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusInput,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceMD,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceLightCard,
          borderRadius: AppDimensions.borderRadiusInput,
          border: Border.all(color: AppColors.borderLightSubtle),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppDimensions.spaceSM),
            Expanded(
              child: Text(
                value ?? label,
                style: textTheme.bodySmall?.copyWith(
                  color: value != null
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                  fontWeight:
                      value != null ? FontWeight.w600 : FontWeight.w400,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

