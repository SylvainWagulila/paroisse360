import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/paroisse_success_screen.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/member_model.dart';
import '../providers/member_providers.dart';
import '../state/member_state.dart';

/// Formulaire de création d'un fidèle.
class MemberCreatePage extends ConsumerStatefulWidget {
  const MemberCreatePage({super.key});

  @override
  ConsumerState<MemberCreatePage> createState() => _MemberCreatePageState();
}

class _MemberCreatePageState extends ConsumerState<MemberCreatePage> {
  final _formKey = GlobalKey<FormState>();

  final _lastNameCtrl = TextEditingController();
  final _postNameCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _gender;
  DateTime? _birthDate;
  DateTime? _registrationDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(memberFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _lastNameCtrl.dispose();
    _postNameCtrl.dispose();
    _firstNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canCreate = user?.hasPermission('members.create') ?? false;
    final formState = ref.watch(memberFormProvider);
    final textTheme = Theme.of(context).textTheme;

    if (!canCreate) {
      return _ForbiddenFormScaffold(
        title: 'Nouveau fidèle',
        message: 'Vous n\'avez pas la permission de créer un fidèle.',
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.members),
      );
    }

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
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.members),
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
                        'Nouveau fidèle',
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.textOnDarkPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Corps ─────────────────────────────────────────────────────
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
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Erreur globale
                          if (formState.error != null) ...[
                            _ErrorBanner(message: formState.error!),
                            const SizedBox(height: AppDimensions.spaceLG),
                          ],

                          _SectionLabel('Identité *'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _lastNameCtrl,
                            label: 'Nom *',
                            serverError: _serverError(formState, 'last_name'),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'Le nom est requis.' : null,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => ref.read(memberFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _postNameCtrl,
                            label: 'Postnom',
                            serverError: _serverError(formState, 'post_name'),
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => ref.read(memberFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _firstNameCtrl,
                            label: 'Prénom *',
                            serverError: _serverError(formState, 'first_name'),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'Le prénom est requis.' : null,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => ref.read(memberFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          _SectionLabel('Sexe'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _GenderSelector(
                            value: _gender,
                            onChanged: (v) => setState(() => _gender = v),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          _SectionLabel('Date de naissance'),
                          const SizedBox(height: AppDimensions.spaceSM),
                          _DatePickerField(
                            label: 'Date de naissance',
                            value: _birthDate,
                            onPick: (d) => setState(() => _birthDate = d),
                            onClear: () => setState(() => _birthDate = null),
                          ),
                          if (_serverError(formState, 'birth_date') != null) ...[
                            const SizedBox(height: 4),
                            _FieldError(_serverError(formState, 'birth_date')!),
                          ],
                          const SizedBox(height: AppDimensions.space2XL),

                          _SectionLabel('Coordonnées'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _phoneCtrl,
                            label: 'Téléphone',
                            serverError: _serverError(formState, 'phone'),
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => ref.read(memberFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _emailCtrl,
                            label: 'Email',
                            serverError: _serverError(formState, 'email'),
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => ref.read(memberFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _addressCtrl,
                            label: 'Adresse',
                            serverError: _serverError(formState, 'address'),
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => ref.read(memberFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          _SectionLabel('Inscription'),
                          const SizedBox(height: AppDimensions.spaceSM),
                          _DatePickerField(
                            label: 'Date d\'inscription',
                            value: _registrationDate,
                            onPick: (d) => setState(() => _registrationDate = d),
                            onClear: () => setState(() => _registrationDate = null),
                          ),
                          if (_serverError(formState, 'registration_date') != null) ...[
                            const SizedBox(height: 4),
                            _FieldError(_serverError(formState, 'registration_date')!),
                          ],
                          const SizedBox(height: AppDimensions.space2XL),

                          _SectionLabel('Notes'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _notesCtrl,
                            label: 'Notes internes',
                            serverError: _serverError(formState, 'notes'),
                            maxLines: 4,
                            onChanged: (_) => ref.read(memberFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: formState.isLoading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.textOnDarkPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppDimensions.borderRadiusInput,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              icon: formState.isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.textOnDarkPrimary,
                                      ),
                                    )
                                  : const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                formState.isLoading ? 'Enregistrement…' : 'Enregistrer',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.textOnDarkPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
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

  String? _serverError(MemberActionState formState, String field) {
    return formState.validationErrors?[field]?.firstOrNull;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final data = <String, dynamic>{
      'last_name': _lastNameCtrl.text.trim(),
      'first_name': _firstNameCtrl.text.trim(),
      if (_postNameCtrl.text.trim().isNotEmpty)
        'post_name': _postNameCtrl.text.trim(),
      if (_gender != null) 'gender': _gender,
      if (_phoneCtrl.text.trim().isNotEmpty) 'phone': _phoneCtrl.text.trim(),
      if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
      if (_addressCtrl.text.trim().isNotEmpty) 'address': _addressCtrl.text.trim(),
      if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
      if (_birthDate != null) 'birth_date': _isoDate(_birthDate!),
      if (_registrationDate != null)
        'registration_date': _isoDate(_registrationDate!),
    };

    final member = await ref.read(memberFormProvider.notifier).create(data);
    if (member != null && mounted) {
      // Invalide la liste pour la recharger
      ref.read(memberListProvider.notifier).refresh();
      context.go(
        AppRoutes.success,
        extra: ParoisseSuccessArgs(
          title: 'Fidèle enregistré avec succès !',
          message:
              '${member.fullName} (${member.memberNumber}) a été ajouté au registre.',
          icon: Icons.person_add_alt_1_rounded,
          details: [
            ParoisseSuccessDetail(
              label: 'N° membre',
              value: member.memberNumber,
            ),
            ParoisseSuccessDetail(
              label: 'Nom complet',
              value: member.fullName,
            ),
            ParoisseSuccessDetail(label: 'Sexe', value: member.genderLabel),
            if (member.phone != null)
              ParoisseSuccessDetail(label: 'Téléphone', value: member.phone!),
          ],
          primaryActionLabel: 'Voir la fiche',
          primaryActionIcon: Icons.visibility_outlined,
          onPrimaryAction: (ctx) => ctx.go(AppRoutes.memberDetail(member.id)),
          secondaryActionLabel: 'Retour aux fidèles',
          secondaryActionIcon: Icons.people_alt_outlined,
          onSecondaryAction: (ctx) => ctx.go(AppRoutes.members),
        ),
      );
    }
  }

  String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ─── Formulaire de modification ───────────────────────────────────────────────

/// Formulaire de modification d'un fidèle existant.
class MemberEditPage extends ConsumerStatefulWidget {
  const MemberEditPage({super.key, required this.memberId});

  final int memberId;

  @override
  ConsumerState<MemberEditPage> createState() => _MemberEditPageState();
}

class _MemberEditPageState extends ConsumerState<MemberEditPage> {
  final _formKey = GlobalKey<FormState>();
  bool _initialized = false;

  final _lastNameCtrl = TextEditingController();
  final _postNameCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _gender;
  DateTime? _birthDate;
  DateTime? _registrationDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(memberFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _lastNameCtrl.dispose();
    _postNameCtrl.dispose();
    _firstNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _initFromMember(MemberModel m) {
    if (_initialized) return;
    _initialized = true;
    _lastNameCtrl.text = m.lastName;
    _postNameCtrl.text = m.postName ?? '';
    _firstNameCtrl.text = m.firstName;
    _phoneCtrl.text = m.phone ?? '';
    _emailCtrl.text = m.email ?? '';
    _addressCtrl.text = m.address ?? '';
    _notesCtrl.text = m.notes ?? '';
    _gender = m.gender;
    _birthDate = m.birthDate != null ? DateTime.tryParse(m.birthDate!) : null;
    _registrationDate = m.registrationDate != null
        ? DateTime.tryParse(m.registrationDate!)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canUpdate = user?.hasPermission('members.update') ?? false;
    final textTheme = Theme.of(context).textTheme;

    if (!canUpdate) {
      return _ForbiddenFormScaffold(
        title: 'Modifier le fidèle',
        message: 'Vous n\'avez pas la permission de modifier ce fidèle.',
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.memberDetail(widget.memberId)),
      );
    }

    final asyncMember = ref.watch(memberDetailProvider(widget.memberId));
    final formState = ref.watch(memberFormProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: asyncMember.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.space2XL),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      err is ApiException
                          ? err.message
                          : 'Impossible de charger le fidèle.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.textOnDarkPrimary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceLG),
                    ElevatedButton(
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.memberDetail(widget.memberId)),
                      child: const Text('Retour'),
                    ),
                  ],
                ),
              ),
            ),
            data: (member) {
              _initFromMember(member);
              return Column(
                children: [
                  // ── AppBar ──────────────────────────────────────────────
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
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.go(
                                  AppRoutes.memberDetail(widget.memberId),
                                ),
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
                            'Modifier le fidèle',
                            style: textTheme.titleLarge?.copyWith(
                              color: AppColors.textOnDarkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Corps ───────────────────────────────────────────────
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
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // N° membre (lecture seule)
                              Container(
                                padding: AppDimensions.cardPadding,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceLightCard,
                                  borderRadius: AppDimensions.borderRadiusCard,
                                  border: Border.all(color: AppColors.borderLightSubtle),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.tag_rounded,
                                      size: 16,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(width: AppDimensions.spaceSM),
                                    Text(
                                      'N° : ${member.memberNumber}',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Non modifiable',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.textMuted,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              if (formState.error != null) ...[
                                _ErrorBanner(message: formState.error!),
                                const SizedBox(height: AppDimensions.spaceLG),
                              ],

                              _SectionLabel('Identité *'),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _lastNameCtrl,
                                label: 'Nom *',
                                serverError: _serverError(formState, 'last_name'),
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Le nom est requis.'
                                    : null,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) =>
                                    ref.read(memberFormProvider.notifier).clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _postNameCtrl,
                                label: 'Postnom',
                                serverError: _serverError(formState, 'post_name'),
                                textInputAction: TextInputAction.next,
                                onChanged: (_) =>
                                    ref.read(memberFormProvider.notifier).clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _firstNameCtrl,
                                label: 'Prénom *',
                                serverError: _serverError(formState, 'first_name'),
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Le prénom est requis.'
                                    : null,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) =>
                                    ref.read(memberFormProvider.notifier).clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              _SectionLabel('Sexe'),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _GenderSelector(
                                value: _gender,
                                onChanged: (v) => setState(() => _gender = v),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              _SectionLabel('Date de naissance'),
                              const SizedBox(height: AppDimensions.spaceSM),
                              _DatePickerField(
                                label: 'Date de naissance',
                                value: _birthDate,
                                onPick: (d) => setState(() => _birthDate = d),
                                onClear: () => setState(() => _birthDate = null),
                              ),
                              if (_serverError(formState, 'birth_date') != null) ...[
                                const SizedBox(height: 4),
                                _FieldError(_serverError(formState, 'birth_date')!),
                              ],
                              const SizedBox(height: AppDimensions.space2XL),

                              _SectionLabel('Coordonnées'),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _phoneCtrl,
                                label: 'Téléphone',
                                serverError: _serverError(formState, 'phone'),
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) =>
                                    ref.read(memberFormProvider.notifier).clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _emailCtrl,
                                label: 'Email',
                                serverError: _serverError(formState, 'email'),
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) =>
                                    ref.read(memberFormProvider.notifier).clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _addressCtrl,
                                label: 'Adresse',
                                serverError: _serverError(formState, 'address'),
                                textInputAction: TextInputAction.next,
                                onChanged: (_) =>
                                    ref.read(memberFormProvider.notifier).clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              _SectionLabel('Inscription'),
                              const SizedBox(height: AppDimensions.spaceSM),
                              _DatePickerField(
                                label: 'Date d\'inscription',
                                value: _registrationDate,
                                onPick: (d) => setState(() => _registrationDate = d),
                              ),
                              if (_serverError(formState, 'registration_date') != null) ...[
                                const SizedBox(height: 4),
                                _FieldError(_serverError(formState, 'registration_date')!),
                              ],
                              const SizedBox(height: AppDimensions.space2XL),

                              _SectionLabel('Notes'),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _notesCtrl,
                                label: 'Notes internes',
                                serverError: _serverError(formState, 'notes'),
                                maxLines: 4,
                                onChanged: (_) =>
                                    ref.read(memberFormProvider.notifier).clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: formState.isLoading
                                      ? null
                                      : () => _submit(member.id),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.textOnDarkPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: AppDimensions.borderRadiusInput,
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                  ),
                                  icon: formState.isLoading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.textOnDarkPrimary,
                                          ),
                                        )
                                      : const Icon(Icons.check_rounded, size: 18),
                                  label: Text(
                                    formState.isLoading ? 'Enregistrement…' : 'Enregistrer',
                                    style: textTheme.titleMedium?.copyWith(
                                      color: AppColors.textOnDarkPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String? _serverError(MemberActionState formState, String field) {
    return formState.validationErrors?[field]?.firstOrNull;
  }

  Future<void> _submit(int id) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final data = <String, dynamic>{
      'last_name': _lastNameCtrl.text.trim(),
      'first_name': _firstNameCtrl.text.trim(),
      'post_name': _postNameCtrl.text.trim().isNotEmpty
          ? _postNameCtrl.text.trim()
          : null,
      'gender': _gender,
      'phone': _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null,
      'email': _emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : null,
      'address': _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : null,
      'notes': _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      'birth_date': _birthDate != null ? _isoDate(_birthDate!) : null,
      if (_registrationDate != null)
        'registration_date': _isoDate(_registrationDate!),
    };

    final updated = await ref.read(memberFormProvider.notifier).update(id, data);
    if (updated != null && mounted) {
      ref.read(memberDetailProvider(id).notifier).update(updated);
      ref.read(memberListProvider.notifier).replaceMember(updated);
      context.go(
        AppRoutes.success,
        extra: ParoisseSuccessArgs(
          title: 'Fidèle mis à jour avec succès !',
          message:
              'Les informations de ${updated.fullName} ont été enregistrées.',
          icon: Icons.check_circle_outline_rounded,
          details: [
            ParoisseSuccessDetail(
              label: 'N° membre',
              value: updated.memberNumber,
            ),
            ParoisseSuccessDetail(
              label: 'Nom complet',
              value: updated.fullName,
            ),
            ParoisseSuccessDetail(
              label: 'Statut',
              value: updated.isActive ? 'Actif' : 'Archivé',
            ),
          ],
          primaryActionLabel: 'Voir la fiche',
          primaryActionIcon: Icons.visibility_outlined,
          onPrimaryAction: (ctx) => ctx.go(AppRoutes.memberDetail(id)),
          secondaryActionLabel: 'Retour aux fidèles',
          secondaryActionIcon: Icons.people_alt_outlined,
          onSecondaryAction: (ctx) => ctx.go(AppRoutes.members),
        ),
      );
    }
  }

  String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ─── Widgets partagés du formulaire ──────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _LightTextField extends StatelessWidget {
  const _LightTextField({
    required this.controller,
    required this.label,
    this.serverError,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? serverError;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: AppDimensions.borderRadiusInput,
      borderSide: const BorderSide(color: AppColors.borderLightSubtle),
    );

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        errorText: serverError,
        filled: true,
        fillColor: AppColors.surfaceLightCard,
        labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceLG,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.error,
            ),
      ),
    );
  }
}

class _GenderSelector extends StatelessWidget {
  const _GenderSelector({required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppDimensions.spaceSM,
      runSpacing: AppDimensions.spaceSM,
      children: [
        _GenderChip(
          label: 'Non renseigné',
          selected: value == null,
          onTap: () => onChanged(null),
        ),
        _GenderChip(
          label: 'Masculin',
          selected: value == 'male',
          onTap: () => onChanged('male'),
        ),
        _GenderChip(
          label: 'Féminin',
          selected: value == 'female',
          onTap: () => onChanged('female'),
        ),
      ],
    );
  }
}

class _GenderChip extends StatelessWidget {
  const _GenderChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: selected ? AppColors.textOnDarkPrimary : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onPick,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final display = value != null ? _format(value!) : null;

    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          builder: (ctx, child) {
            return Theme(
              data: Theme.of(ctx).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: AppColors.primary,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) onPick(picked);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceLG,
          vertical: 14,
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
              size: 18,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: AppDimensions.spaceSM),
            Expanded(
              child: Text(
                display ?? label,
                style: textTheme.bodyMedium?.copyWith(
                  color: display != null ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
            ),
            if (value != null && onClear != null)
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

  String _format(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.errorBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 18),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.error,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.error,
          ),
    );
  }
}

class _ForbiddenFormScaffold extends StatelessWidget {
  const _ForbiddenFormScaffold({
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

