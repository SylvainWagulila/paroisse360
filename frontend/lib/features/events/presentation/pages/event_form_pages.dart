import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/paroisse_success_screen.dart';
import '../../../auth/data/models/auth_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/event_model.dart';
import '../providers/event_providers.dart';
import '../state/event_state.dart';
import '../widgets/event_list_widgets.dart';

/// Formulaire de création d'un événement paroissial.
class EventCreatePage extends ConsumerStatefulWidget {
  const EventCreatePage({super.key});

  @override
  ConsumerState<EventCreatePage> createState() => _EventCreatePageState();
}

class _EventCreatePageState extends ConsumerState<EventCreatePage> {
  final _formKey = GlobalKey<FormState>();

  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _collectionTargetCtrl = TextEditingController();

  String? _type;
  String _status = EventStatus.planned;
  late DateTime _startsAt;
  DateTime? _endsAt;
  int? _managerId;
  String? _currencyCode;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startsAt = DateTime(now.year, now.month, now.day, now.hour + 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(eventFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _descriptionCtrl.dispose();
    _collectionTargetCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formState = ref.read(eventFormProvider);
    if (formState.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_endsAt != null && !_endsAt!.isAfter(_startsAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La date de fin doit être postérieure à la date de début.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final rawTarget = _collectionTargetCtrl.text.trim().replaceAll(',', '.');
    final hasTarget = rawTarget.isNotEmpty;

    if (hasTarget && (_currencyCode == null || _currencyCode!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Veuillez sélectionner une devise pour l\'objectif de collecte.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final payload = <String, dynamic>{
      'title': _titleCtrl.text.trim(),
      'status': _status,
      'starts_at': _startsAt.toUtc().toIso8601String(),
      if (_endsAt != null) 'ends_at': _endsAt!.toUtc().toIso8601String(),
      if (_type != null && _type!.isNotEmpty) 'type': _type,
      if (_locationCtrl.text.trim().isNotEmpty)
        'location': _locationCtrl.text.trim(),
      if (_descriptionCtrl.text.trim().isNotEmpty)
        'description': _descriptionCtrl.text.trim(),
      if (_managerId != null) 'manager_id': _managerId,
      if (hasTarget) ...{
        'collection_target': rawTarget,
        'currency_code': _currencyCode,
      },
    };

    final created = await ref.read(eventFormProvider.notifier).create(payload);
    if (!mounted || created == null) return;

    ref.read(eventListProvider.notifier).refresh();

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Événement créé avec succès !',
        message: 'Votre événement « ${created.title} » a été enregistré.',
        icon: Icons.event_available_rounded,
        details: [
          ParoisseSuccessDetail(label: 'Titre', value: created.title),
          if (created.startsAtDateTime != null)
            ParoisseSuccessDetail(
              label: 'Début',
              value: EventDateFormatter.formatDateTime(
                created.startsAtDateTime!,
              ),
            ),
          ParoisseSuccessDetail(label: 'Statut', value: created.statusLabel),
          if (created.location != null)
            ParoisseSuccessDetail(label: 'Lieu', value: created.location!),
        ],
        primaryActionLabel: 'Voir l\'événement',
        primaryActionIcon: Icons.visibility_outlined,
        onPrimaryAction: (ctx) => ctx.go(AppRoutes.eventDetail(created.id)),
        secondaryActionLabel: 'Retour aux événements',
        secondaryActionIcon: Icons.list_alt_rounded,
        onSecondaryAction: (ctx) => ctx.go(AppRoutes.events),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canCreate = user?.hasPermission('events.create') ?? false;
    final formState = ref.watch(eventFormProvider);

    if (!canCreate) {
      return _ForbiddenEventFormScaffold(
        title: 'Nouvel événement',
        message: 'Vous n\'avez pas la permission de créer un événement.',
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.events),
      );
    }

    return _EventFormScaffold(
      title: 'Nouvel événement',
      submitLabel: 'Créer l\'événement',
      formKey: _formKey,
      formState: formState,
      onBack: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutes.events),
      onSubmit: _submit,
      titleCtrl: _titleCtrl,
      locationCtrl: _locationCtrl,
      descriptionCtrl: _descriptionCtrl,
      collectionTargetCtrl: _collectionTargetCtrl,
      type: _type,
      onTypeChanged: (v) => setState(() => _type = v),
      status: _status,
      onStatusChanged: (v) => setState(() => _status = v),
      startsAt: _startsAt,
      onStartsAtChanged: (dt) => setState(() => _startsAt = dt),
      endsAt: _endsAt,
      onEndsAtChanged: (dt) => setState(() => _endsAt = dt),
      managerId: _managerId,
      existingManager: null,
      currentUser: user,
      onManagerIdChanged: (v) => setState(() => _managerId = v),
      currencyCode: _currencyCode,
      onCurrencyChanged: (v) => setState(() => _currencyCode = v),
    );
  }
}

/// Formulaire de modification d'un événement existant.
class EventEditPage extends ConsumerStatefulWidget {
  const EventEditPage({super.key, required this.eventId});

  final int eventId;

  @override
  ConsumerState<EventEditPage> createState() => _EventEditPageState();
}

class _EventEditPageState extends ConsumerState<EventEditPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _collectionTargetCtrl = TextEditingController();

  bool _initialized = false;
  String? _type;
  String _status = EventStatus.planned;
  late DateTime _startsAt;
  DateTime? _endsAt;
  int? _managerId;
  EventManager? _existingManager;
  String? _currencyCode;

  @override
  void initState() {
    super.initState();
    _startsAt = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(eventFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _descriptionCtrl.dispose();
    _collectionTargetCtrl.dispose();
    super.dispose();
  }

  void _prefill(EventModel event) {
    if (_initialized) return;
    _initialized = true;
    _titleCtrl.text = event.title;
    _locationCtrl.text = event.location ?? '';
    _descriptionCtrl.text = event.description ?? '';
    _collectionTargetCtrl.text = event.collectionTarget ?? '';
    _type = event.type;
    _status = event.isCancelled ? EventStatus.planned : event.status;
    _startsAt = event.startsAtDateTime ?? DateTime.now();
    _endsAt = event.endsAtDateTime;
    _managerId = event.managerId;
    _existingManager = event.manager;
    _currencyCode = event.targetCurrency?.code;
  }

  Future<void> _submit() async {
    final formState = ref.read(eventFormProvider);
    if (formState.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_endsAt != null && !_endsAt!.isAfter(_startsAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La date de fin doit être postérieure à la date de début.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final rawTarget = _collectionTargetCtrl.text.trim().replaceAll(',', '.');
    final hasTarget = rawTarget.isNotEmpty;

    if (hasTarget && (_currencyCode == null || _currencyCode!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Veuillez sélectionner une devise pour l\'objectif de collecte.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final payload = <String, dynamic>{
      'title': _titleCtrl.text.trim(),
      'description': _descriptionCtrl.text.trim().isEmpty
          ? null
          : _descriptionCtrl.text.trim(),
      'type': _type,
      'status': _status,
      'starts_at': _startsAt.toUtc().toIso8601String(),
      'ends_at': _endsAt?.toUtc().toIso8601String(),
      'location': _locationCtrl.text.trim().isEmpty
          ? null
          : _locationCtrl.text.trim(),
      'manager_id': _managerId,
      'collection_target': hasTarget ? rawTarget : null,
      if (hasTarget) 'currency_code': _currencyCode,
    };

    final updated = await ref
        .read(eventFormProvider.notifier)
        .update(widget.eventId, payload);
    if (!mounted || updated == null) return;

    ref.read(eventDetailProvider(widget.eventId).notifier).update(updated);
    ref.read(eventListProvider.notifier).replaceEvent(updated);

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Modifications enregistrées !',
        message:
            'Les informations de l\'événement « ${updated.title} » ont été mises à jour.',
        icon: Icons.check_rounded,
        details: [
          ParoisseSuccessDetail(label: 'Titre', value: updated.title),
          if (updated.startsAtDateTime != null)
            ParoisseSuccessDetail(
              label: 'Début',
              value: EventDateFormatter.formatDateTime(
                updated.startsAtDateTime!,
              ),
            ),
          ParoisseSuccessDetail(label: 'Statut', value: updated.statusLabel),
          if (updated.location != null)
            ParoisseSuccessDetail(label: 'Lieu', value: updated.location!),
        ],
        primaryActionLabel: 'Voir l\'événement',
        primaryActionIcon: Icons.visibility_outlined,
        onPrimaryAction: (ctx) => ctx.go(AppRoutes.eventDetail(updated.id)),
        secondaryActionLabel: 'Retour aux événements',
        secondaryActionIcon: Icons.list_alt_rounded,
        onSecondaryAction: (ctx) => ctx.go(AppRoutes.events),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canUpdate = user?.hasPermission('events.update') ?? false;

    if (!canUpdate) {
      return _ForbiddenEventFormScaffold(
        title: 'Modifier l\'événement',
        message: 'Vous n\'avez pas la permission de modifier cet événement.',
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.eventDetail(widget.eventId)),
      );
    }

    final asyncEvent = ref.watch(eventDetailProvider(widget.eventId));
    final formState = ref.watch(eventFormProvider);

    return asyncEvent.when(
      loading: () => const Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      ),
      error: (err, _) => _ForbiddenEventFormScaffold(
        title: 'Modifier l\'événement',
        message: err is ApiException ? err.message : 'Chargement impossible.',
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.events),
      ),
      data: (event) {
        if (event.isCancelled) {
          return _ForbiddenEventFormScaffold(
            title: 'Modification impossible',
            message:
                'Un événement annulé ne peut plus être modifié.',
            onBack: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.eventDetail(event.id)),
          );
        }

        _prefill(event);

        return _EventFormScaffold(
          title: 'Modifier l\'événement',
          submitLabel: 'Enregistrer les modifications',
          formKey: _formKey,
          formState: formState,
          onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.eventDetail(widget.eventId)),
          onSubmit: _submit,
          titleCtrl: _titleCtrl,
          locationCtrl: _locationCtrl,
          descriptionCtrl: _descriptionCtrl,
          collectionTargetCtrl: _collectionTargetCtrl,
          type: _type,
          onTypeChanged: (v) => setState(() => _type = v),
          status: _status,
          onStatusChanged: (v) => setState(() => _status = v),
          startsAt: _startsAt,
          onStartsAtChanged: (dt) => setState(() => _startsAt = dt),
          endsAt: _endsAt,
          onEndsAtChanged: (dt) => setState(() => _endsAt = dt),
          managerId: _managerId,
          existingManager: _existingManager,
          currentUser: user,
          onManagerIdChanged: (v) => setState(() => _managerId = v),
          currencyCode: _currencyCode,
          onCurrencyChanged: (v) => setState(() => _currencyCode = v),
        );
      },
    );
  }
}

class _EventFormScaffold extends StatelessWidget {
  const _EventFormScaffold({
    required this.title,
    required this.submitLabel,
    required this.formKey,
    required this.formState,
    required this.onBack,
    required this.onSubmit,
    required this.titleCtrl,
    required this.locationCtrl,
    required this.descriptionCtrl,
    required this.collectionTargetCtrl,
    required this.type,
    required this.onTypeChanged,
    required this.status,
    required this.onStatusChanged,
    required this.startsAt,
    required this.onStartsAtChanged,
    required this.endsAt,
    required this.onEndsAtChanged,
    required this.managerId,
    required this.existingManager,
    required this.currentUser,
    required this.onManagerIdChanged,
    required this.currencyCode,
    required this.onCurrencyChanged,
  });

  final String title;
  final String submitLabel;
  final GlobalKey<FormState> formKey;
  final EventActionState formState;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  final TextEditingController titleCtrl;
  final TextEditingController locationCtrl;
  final TextEditingController descriptionCtrl;
  final TextEditingController collectionTargetCtrl;

  final String? type;
  final ValueChanged<String?> onTypeChanged;
  final String status;
  final ValueChanged<String> onStatusChanged;
  final DateTime startsAt;
  final ValueChanged<DateTime> onStartsAtChanged;
  final DateTime? endsAt;
  final ValueChanged<DateTime?> onEndsAtChanged;
  final int? managerId;
  final EventManager? existingManager;
  final AuthUser? currentUser;
  final ValueChanged<int?> onManagerIdChanged;
  final String? currencyCode;
  final ValueChanged<String?> onCurrencyChanged;

  Future<void> _pickDateTime(
    BuildContext context, {
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) {
      onPicked(
        DateTime(date.year, date.month, date.day, initial.hour, initial.minute),
      );
      return;
    }

    onPicked(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Options de type (inclut la valeur existante si personnalisée)
    final typeItems = <String, String>{...EventTypeHelper.knownLabels};
    if (type != null && type!.isNotEmpty && !typeItems.containsKey(type)) {
      typeItems[type!] = EventTypeHelper.labelOf(type);
    }

    // Options de responsable (basées uniquement sur l'utilisateur connecté
    // et le responsable déjà assigné, sans inventer d'endpoint /users).
    final managerOptions = <int?, String>{null: 'Non assigné'};
    if (currentUser != null) {
      managerOptions[currentUser!.id] = 'Moi-même (${currentUser!.name})';
    }
    if (existingManager != null &&
        !managerOptions.containsKey(existingManager!.id)) {
      managerOptions[existingManager!.id] = existingManager!.name;
    }

    // Options de devise
    final currencyOptions = <String>['USD', 'CDF'];
    if (currencyCode != null &&
        currencyCode!.isNotEmpty &&
        !currencyOptions.contains(currencyCode)) {
      currencyOptions.add(currencyCode!);
    }

    final startsAtError = formState.firstFieldError('starts_at');
    final endsAtError = formState.firstFieldError('ends_at');
    final currencyError =
        formState.firstFieldError('target_currency_id') ??
        formState.firstFieldError('currency_code');

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── AppBar ────────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceSM,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onBack,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceGlass,
                        side: const BorderSide(color: AppColors.borderGlass),
                      ),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textOnDarkPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceMD),
                    Expanded(
                      child: Text(
                        title,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.textOnDarkPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Corps du formulaire ───────────────────────────────────────
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: AppColors.lightSheetGradient,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDimensions.radiusSheet),
                    ),
                    boxShadow: AppDimensions.floatingSheetShadow,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spaceXL,
                      AppDimensions.spaceXL,
                      AppDimensions.spaceXL,
                      AppDimensions.space2XL,
                    ),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (formState.error != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(
                                AppDimensions.spaceMD,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.errorBgSubtle,
                                borderRadius: AppDimensions.borderRadiusInput,
                                border: Border.all(
                                  color: AppColors.error.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.error,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppDimensions.spaceSM),
                                  Expanded(
                                    child: Text(
                                      formState.error!,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceLG),
                          ],

                          // ── Informations principales ──────────────────────
                          _SectionTitle('Informations générales'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          TextFormField(
                            controller: titleCtrl,
                            maxLength: 180,
                            textInputAction: TextInputAction.next,
                            decoration: _lightInputDecoration(
                              label: 'Titre *',
                              hint: 'Ex. Retraite spirituelle de l\'Avent',
                              errorText: formState.firstFieldError('title'),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Le titre de l\'événement est requis.';
                              }
                              if (v.trim().length > 180) {
                                return 'Le titre ne peut pas dépasser 180 caractères.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),

                          DropdownButtonFormField<String?>(
                            initialValue: type,
                            decoration: _lightInputDecoration(
                              label: 'Type d\'événement',
                              errorText: formState.firstFieldError('type'),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Non précisé'),
                              ),
                              for (final entry in typeItems.entries)
                                DropdownMenuItem<String?>(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                            ],
                            onChanged: onTypeChanged,
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),

                          DropdownButtonFormField<String>(
                            initialValue: status,
                            decoration: _lightInputDecoration(
                              label: 'Statut *',
                              errorText: formState.firstFieldError('status'),
                            ),
                            items: [
                              for (final s in EventStatus.nonCancelled)
                                DropdownMenuItem<String>(
                                  value: s,
                                  child: Text(EventStatus.labelOf(s)),
                                ),
                            ],
                            onChanged: (v) {
                              if (v != null) onStatusChanged(v);
                            },
                          ),
                          const SizedBox(height: AppDimensions.spaceXL),

                          // ── Dates et horaires ─────────────────────────────
                          _SectionTitle('Date et horaires'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _DateTimeTile(
                            label: 'Début *',
                            value: EventDateFormatter.formatDateTime(startsAt),
                            errorText: startsAtError,
                            onTap: () => _pickDateTime(
                              context,
                              initial: startsAt,
                              onPicked: onStartsAtChanged,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _DateTimeTile(
                            label: 'Fin (facultatif)',
                            value: endsAt != null
                                ? EventDateFormatter.formatDateTime(endsAt!)
                                : 'Non définie',
                            isEmpty: endsAt == null,
                            errorText: endsAtError,
                            onTap: () => _pickDateTime(
                              context,
                              initial:
                                  endsAt ??
                                  startsAt.add(const Duration(hours: 2)),
                              onPicked: (dt) => onEndsAtChanged(dt),
                            ),
                            onClear: endsAt != null
                                ? () => onEndsAtChanged(null)
                                : null,
                          ),
                          const SizedBox(height: AppDimensions.spaceXL),

                          // ── Logistique & responsable ──────────────────────
                          _SectionTitle('Lieu et responsable'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          TextFormField(
                            controller: locationCtrl,
                            maxLength: 180,
                            textInputAction: TextInputAction.next,
                            decoration: _lightInputDecoration(
                              label: 'Lieu',
                              hint: 'Ex. Église paroissiale / Salle polyvalente',
                              errorText: formState.firstFieldError('location'),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          DropdownButtonFormField<int?>(
                            initialValue: managerOptions.containsKey(managerId)
                                ? managerId
                                : null,
                            decoration: _lightInputDecoration(
                              label: 'Responsable',
                              errorText: formState.firstFieldError(
                                'manager_id',
                              ),
                            ),
                            items: [
                              for (final entry in managerOptions.entries)
                                DropdownMenuItem<int?>(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                            ],
                            onChanged: onManagerIdChanged,
                          ),
                          const SizedBox(height: AppDimensions.spaceXL),

                          // ── Objectif de collecte ──────────────────────────
                          _SectionTitle('Objectif de collecte (facultatif)'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextFormField(
                                  controller: collectionTargetCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: _lightInputDecoration(
                                    label: 'Montant cible',
                                    hint: 'Ex. 1500.00',
                                    errorText: formState.firstFieldError(
                                      'collection_target',
                                    ),
                                  ),
                                  validator: (v) {
                                    final raw = v?.trim() ?? '';
                                    if (raw.isEmpty) return null;
                                    final normalized = raw.replaceAll(',', '.');
                                    final regex = RegExp(
                                      r'^\d{1,13}(\.\d{1,2})?$',
                                    );
                                    if (!regex.hasMatch(normalized)) {
                                      return 'Montant invalide (max 2 décimales).';
                                    }
                                    final parsed = double.tryParse(normalized);
                                    if (parsed == null || parsed <= 0) {
                                      return 'Doit être strictement positif.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spaceMD),
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String?>(
                                  initialValue: currencyCode,
                                  decoration: _lightInputDecoration(
                                    label: 'Devise',
                                    errorText: currencyError,
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('—'),
                                    ),
                                    for (final code in currencyOptions)
                                      DropdownMenuItem<String?>(
                                        value: code,
                                        child: Text(code),
                                      ),
                                  ],
                                  onChanged: onCurrencyChanged,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spaceXL),

                          // ── Description ───────────────────────────────────
                          _SectionTitle('Description'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          TextFormField(
                            controller: descriptionCtrl,
                            maxLength: 5000,
                            maxLines: 4,
                            decoration: _lightInputDecoration(
                              label: 'Description détaillée',
                              hint: 'Programme, consignes, informations utiles…',
                              errorText: formState.firstFieldError(
                                'description',
                              ),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          // ── Bouton de soumission ──────────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: AppDimensions.buttonHeight,
                            child: ElevatedButton(
                              onPressed: formState.isLoading ? null : onSubmit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.textOnDarkPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppDimensions.borderRadiusCard,
                                ),
                              ),
                              child: formState.isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.textOnDarkPrimary,
                                      ),
                                    )
                                  : Text(submitLabel),
                            ),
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
      ),
    );
  }

  InputDecoration _lightInputDecoration({
    required String label,
    String? hint,
    String? errorText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      filled: true,
      fillColor: AppColors.surfaceLightCard,
      border: OutlineInputBorder(
        borderRadius: AppDimensions.borderRadiusInput,
        borderSide: const BorderSide(color: AppColors.borderLightSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppDimensions.borderRadiusInput,
        borderSide: const BorderSide(color: AppColors.borderLightSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppDimensions.borderRadiusInput,
        borderSide: const BorderSide(color: AppColors.borderFocus, width: 1.5),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _DateTimeTile extends StatelessWidget {
  const _DateTimeTile({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
    this.isEmpty = false,
    this.errorText,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final bool isEmpty;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: AppDimensions.borderRadiusInput,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceLG,
              vertical: AppDimensions.spaceMD,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLightCard,
              borderRadius: AppDimensions.borderRadiusInput,
              border: Border.all(
                color: errorText != null
                    ? AppColors.error
                    : AppColors.borderLightSubtle,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppDimensions.spaceMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        style: textTheme.bodyMedium?.copyWith(
                          color: isEmpty
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                          fontWeight:
                              isEmpty ? FontWeight.w400 : FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (onClear != null)
                  IconButton(
                    onPressed: onClear,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: AppDimensions.spaceMD),
            child: Text(
              errorText!,
              style: textTheme.bodySmall?.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ],
    );
  }
}

class _ForbiddenEventFormScaffold extends StatelessWidget {
  const _ForbiddenEventFormScaffold({
    required this.title,
    required this.message,
    required this.onBack,
  });

  final String title;
  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.space2XL),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 56,
                    color: AppColors.textOnDarkSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spaceLG),
                  Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.textOnDarkPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceSM),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textOnDarkSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceXL),
                  ElevatedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Retour'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

