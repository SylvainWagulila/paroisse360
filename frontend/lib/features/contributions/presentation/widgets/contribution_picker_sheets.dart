import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../events/data/models/event_model.dart';
import '../../../events/presentation/providers/event_providers.dart';
import '../../../members/data/models/member_model.dart';
import '../../../members/presentation/providers/member_providers.dart';
import '../../data/models/contribution_model.dart';

/// Sélecteur modal de fidèle connecté à l'API `/members`.
class ContributionMemberPickerSheet extends ConsumerStatefulWidget {
  const ContributionMemberPickerSheet({
    super.key,
    this.selectedMemberId,
  });

  final int? selectedMemberId;

  static Future<ContributionMember?> show(
    BuildContext context, {
    int? selectedMemberId,
  }) {
    return showModalBottomSheet<ContributionMember>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          ContributionMemberPickerSheet(selectedMemberId: selectedMemberId),
    );
  }

  @override
  ConsumerState<ContributionMemberPickerSheet> createState() =>
      _ContributionMemberPickerSheetState();
}

class _ContributionMemberPickerSheetState
    extends ConsumerState<ContributionMemberPickerSheet> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  bool _isLoading = true;
  String? _error;
  List<MemberModel> _members = const [];

  @override
  void initState() {
    super.initState();
    _fetchMembers('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchMembers(String search) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final page = await ref.read(memberRepositoryProvider).list(
            MemberListParams(
              search: search.trim().isEmpty ? null : search.trim(),
              status: 'active',
              perPage: 25,
            ),
          );
      if (!mounted) return;
      setState(() {
        _members = page.members;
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
        _error = 'Impossible de charger la liste des fidèles.';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _fetchMembers(value);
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
            'Sélectionner un fidèle',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Rechercher par nom ou numéro…',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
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
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _fetchMembers(_searchCtrl.text),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      )
                    : _members.isEmpty
                        ? Center(
                            child: Text(
                              'Aucun fidèle actif trouvé.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _members.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final member = _members[index];
                              final selected =
                                  member.id == widget.selectedMemberId;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.infoBgSubtle,
                                  child: Text(
                                    member.fullName.isNotEmpty
                                        ? member.fullName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  member.fullName,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  member.memberNumber,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                trailing: selected
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.success,
                                      )
                                    : null,
                                onTap: () => Navigator.of(context).pop(
                                  ContributionMember(
                                    id: member.id,
                                    memberNumber: member.memberNumber,
                                    fullName: member.fullName,
                                    status: member.status,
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

/// Sélecteur modal d'événement connecté à l'API `/events` (hors annulés).
class ContributionEventPickerSheet extends ConsumerStatefulWidget {
  const ContributionEventPickerSheet({
    super.key,
    this.selectedEventId,
  });

  final int? selectedEventId;

  static Future<ContributionEvent?> show(
    BuildContext context, {
    int? selectedEventId,
  }) {
    return showModalBottomSheet<ContributionEvent>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          ContributionEventPickerSheet(selectedEventId: selectedEventId),
    );
  }

  @override
  ConsumerState<ContributionEventPickerSheet> createState() =>
      _ContributionEventPickerSheetState();
}

class _ContributionEventPickerSheetState
    extends ConsumerState<ContributionEventPickerSheet> {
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
      // Le backend interdit d'associer une contribution à un événement annulé.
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
            'Sélectionner un événement',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Rechercher un événement…',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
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
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _fetchEvents(_searchCtrl.text),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      )
                    : _events.isEmpty
                        ? Center(
                            child: Text(
                              'Aucun événement disponible.',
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
                              final selected =
                                  event.id == widget.selectedEventId;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const CircleAvatar(
                                  backgroundColor: AppColors.infoBgSubtle,
                                  child: Icon(
                                    Icons.event_available_outlined,
                                    color: AppColors.primary,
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
                                trailing: selected
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.success,
                                      )
                                    : null,
                                onTap: () => Navigator.of(context).pop(
                                  ContributionEvent(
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

