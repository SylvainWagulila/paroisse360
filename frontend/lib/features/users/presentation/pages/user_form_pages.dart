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
import '../../data/models/user_model.dart';
import '../providers/user_providers.dart';
import '../state/user_state.dart';
import '../widgets/user_list_widgets.dart';
import '../widgets/user_role_widgets.dart';

/// Formulaire de création d'un compte utilisateur.
///
/// La création appelle uniquement `POST /users` (Phase 11A). Les rôles
/// proposés proviennent de `GET /users/roles` et respectent l'indicateur
/// `assignable` renvoyé par le backend.
class UserCreatePage extends ConsumerStatefulWidget {
  const UserCreatePage({super.key});

  @override
  ConsumerState<UserCreatePage> createState() => _UserCreatePageState();
}

class _UserCreatePageState extends ConsumerState<UserCreatePage> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isActive = true;
  bool _obscurePassword = true;
  Set<String> _selectedRoles = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(userFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canCreate = user?.hasPermission('users.create') ?? false;
    final canManageRoles =
        user?.hasPermission('users.manage_roles') ?? false;
    final formState = ref.watch(userFormProvider);
    final textTheme = Theme.of(context).textTheme;

    if (!canCreate) {
      return _ForbiddenFormScaffold(
        title: 'Nouvel utilisateur',
        message: 'Vous n\'avez pas la permission de créer un utilisateur.',
        onBack: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.users),
      );
    }

    final roleCatalog = canManageRoles
        ? ref.watch(userRoleCatalogProvider)
        : const AsyncValue<List<UserRoleOption>>.data(<UserRoleOption>[]);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _FormAppBar(
                title: 'Nouvel utilisateur',
                onClose: () =>
                    context.canPop() ? context.pop() : context.go(AppRoutes.users),
              ),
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
                          if (formState.error != null) ...[
                            _ErrorBanner(message: formState.error!),
                            const SizedBox(height: AppDimensions.spaceLG),
                          ],

                          const _SectionLabel('Identité *'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _nameCtrl,
                            label: 'Nom complet *',
                            serverError: _serverError(formState, 'name'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Le nom est requis.'
                                : null,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) =>
                                ref.read(userFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _usernameCtrl,
                            label: 'Nom d\'utilisateur',
                            serverError: _serverError(formState, 'username'),
                            textInputAction: TextInputAction.next,
                            onChanged: (_) =>
                                ref.read(userFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _emailCtrl,
                            label: 'Email *',
                            serverError: _serverError(formState, 'email'),
                            keyboardType: TextInputType.emailAddress,
                            validator: _validateEmail,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) =>
                                ref.read(userFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _phoneCtrl,
                            label: 'Téléphone',
                            serverError: _serverError(formState, 'phone'),
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) =>
                                ref.read(userFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          const _SectionLabel('Sécurité *'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _LightTextField(
                            controller: _passwordCtrl,
                            label: 'Mot de passe *',
                            serverError: _serverError(formState, 'password'),
                            obscureText: _obscurePassword,
                            helperText: 'Au moins 8 caractères.',
                            textInputAction: TextInputAction.done,
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Le mot de passe est requis.';
                              }
                              if (v.length < 8) {
                                return 'Le mot de passe doit contenir au moins '
                                    '8 caractères.';
                              }
                              return null;
                            },
                            onChanged: (_) =>
                                ref.read(userFormProvider.notifier).clearErrors(),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          const _SectionLabel('Rôles *'),
                          const SizedBox(height: AppDimensions.spaceMD),
                          if (!canManageRoles)
                            _InfoBanner(
                              icon: Icons.lock_outline_rounded,
                              message:
                                  'La permission users.manage_roles est requise '
                                  'pour attribuer des rôles. La création est '
                                  'impossible sans rôle.',
                            )
                          else
                            roleCatalog.when(
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppDimensions.spaceLG,
                                ),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              error: (error, _) => _ErrorBanner(
                                message: error is ApiException
                                    ? error.message
                                    : 'Impossible de charger les rôles '
                                          'disponibles.',
                              ),
                              data: (options) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  UserRoleSelector(
                                    options: options,
                                    selected: _selectedRoles,
                                    enabled: !formState.isLoading,
                                    onChanged: (next) => setState(
                                      () => _selectedRoles = next,
                                    ),
                                  ),
                                  if (_selectedRoles.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppDimensions.spaceSM,
                                      ),
                                      child: Text(
                                        'Au moins un rôle est requis.',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          if (_serverError(formState, 'roles') != null) ...[
                            const SizedBox(height: AppDimensions.spaceSM),
                            _FieldError(_serverError(formState, 'roles')!),
                          ],
                          const SizedBox(height: AppDimensions.spaceXL),

                          _ActiveSwitch(
                            value: _isActive,
                            enabled: !formState.isLoading,
                            onChanged: (v) => setState(() => _isActive = v),
                          ),
                          if (_serverError(formState, 'is_active') != null) ...[
                            const SizedBox(height: AppDimensions.spaceSM),
                            _FieldError(
                              _serverError(formState, 'is_active')!,
                            ),
                          ],
                          const SizedBox(height: AppDimensions.space2XL),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                                  formState.isLoading || !canManageRoles
                                  ? null
                                  : _submit,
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
                                formState.isLoading
                                    ? 'Enregistrement…'
                                    : 'Créer le compte',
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

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'L\'adresse email est requise.';
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email)) return 'L\'adresse email est invalide.';
    return null;
  }

  String? _serverError(UserActionState formState, String field) {
    return formState.validationErrors?[field]?.firstOrNull;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedRoles.isEmpty) {
      return;
    }

    final data = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'password': _passwordCtrl.text,
      'is_active': _isActive,
      'roles': (_selectedRoles.toList(growable: false)..sort()),
      if (_usernameCtrl.text.trim().isNotEmpty)
        'username': _usernameCtrl.text.trim(),
      if (_phoneCtrl.text.trim().isNotEmpty)
        'phone': _phoneCtrl.text.trim(),
    };

    final user = await ref.read(userFormProvider.notifier).create(data);
    if (user != null && mounted) {
      ref.read(userListProvider.notifier).refresh();
      context.go(
        AppRoutes.success,
        extra: ParoisseSuccessArgs(
          title: 'Utilisateur créé avec succès !',
          message: '${user.name} peut désormais se connecter à Paroisse360.',
          icon: Icons.person_add_alt_1_rounded,
          details: [
            ParoisseSuccessDetail(label: 'Nom', value: user.name),
            ParoisseSuccessDetail(
              label: 'Identifiant',
              value: user.loginIdentifier,
            ),
            ParoisseSuccessDetail(
              label: 'Rôles',
              value: user.roleLabels.isNotEmpty
                  ? user.roleLabels.join(', ')
                  : 'Aucun',
            ),
            ParoisseSuccessDetail(
              label: 'Statut',
              value: user.isActive ? 'Actif' : 'Inactif',
            ),
          ],
          primaryActionLabel: 'Voir la fiche',
          primaryActionIcon: Icons.visibility_outlined,
          onPrimaryAction: (ctx) => ctx.go(AppRoutes.userDetail(user.id)),
          secondaryActionLabel: 'Retour aux utilisateurs',
          secondaryActionIcon: Icons.manage_accounts_outlined,
          onSecondaryAction: (ctx) => ctx.go(AppRoutes.users),
        ),
      );
    }
  }
}

// ─── Formulaire de modification ───────────────────────────────────────────────

/// Formulaire de modification des informations d'un compte utilisateur.
///
/// `PUT /users/{id}` ne modifie ni les rôles ni le statut : ces actions
/// disposent de leurs propres endpoints et restent accessibles depuis la fiche
/// ou via le bouton « Modifier les rôles » ci-dessous.
class UserEditPage extends ConsumerStatefulWidget {
  const UserEditPage({super.key, required this.userId});

  final int userId;

  @override
  ConsumerState<UserEditPage> createState() => _UserEditPageState();
}

class _UserEditPageState extends ConsumerState<UserEditPage> {
  final _formKey = GlobalKey<FormState>();
  bool _initialized = false;

  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(userFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _initFromUser(UserModel user) {
    if (_initialized) return;
    _initialized = true;
    _nameCtrl.text = user.name;
    _usernameCtrl.text = user.username ?? '';
    _emailCtrl.text = user.email ?? '';
    _phoneCtrl.text = user.phone ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authControllerProvider).user;
    final canUpdate = currentUser?.hasPermission('users.update') ?? false;
    final textTheme = Theme.of(context).textTheme;

    if (!canUpdate) {
      return _ForbiddenFormScaffold(
        title: 'Modifier l\'utilisateur',
        message:
            'Vous n\'avez pas la permission de modifier cet utilisateur.',
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.userDetail(widget.userId)),
      );
    }

    final asyncUser = ref.watch(userDetailProvider(widget.userId));
    final formState = ref.watch(userFormProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: asyncUser.when(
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
                          : 'Impossible de charger l\'utilisateur.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.textOnDarkPrimary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceLG),
                    ElevatedButton(
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.userDetail(widget.userId)),
                      child: const Text('Retour'),
                    ),
                  ],
                ),
              ),
            ),
            data: (user) {
              _initFromUser(user);
              return Column(
                children: [
                  _FormAppBar(
                    title: 'Modifier l\'utilisateur',
                    onClose: () => context.canPop()
                        ? context.pop()
                        : context.go(AppRoutes.userDetail(widget.userId)),
                  ),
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
                              if (formState.error != null) ...[
                                _ErrorBanner(message: formState.error!),
                                const SizedBox(height: AppDimensions.spaceLG),
                              ],

                              _SectionLabel('Identité'),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _nameCtrl,
                                label: 'Nom complet *',
                                serverError: _serverError(formState, 'name'),
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Le nom est requis.'
                                    : null,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => ref
                                    .read(userFormProvider.notifier)
                                    .clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _usernameCtrl,
                                label: 'Nom d\'utilisateur',
                                serverError: _serverError(formState, 'username'),
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => ref
                                    .read(userFormProvider.notifier)
                                    .clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _emailCtrl,
                                label: 'Email *',
                                serverError: _serverError(formState, 'email'),
                                keyboardType: TextInputType.emailAddress,
                                validator: _validateEmail,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => ref
                                    .read(userFormProvider.notifier)
                                    .clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _phoneCtrl,
                                label: 'Téléphone',
                                serverError: _serverError(formState, 'phone'),
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => ref
                                    .read(userFormProvider.notifier)
                                    .clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              _SectionLabel('Sécurité'),
                              const SizedBox(height: AppDimensions.spaceMD),
                              _LightTextField(
                                controller: _passwordCtrl,
                                label: 'Nouveau mot de passe',
                                serverError: _serverError(formState, 'password'),
                                obscureText: _obscurePassword,
                                helperText:
                                    'Laisser vide pour conserver le mot de '
                                    'passe actuel.',
                                textInputAction: TextInputAction.done,
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) return null;
                                  if (v.length < 8) {
                                    return 'Le mot de passe doit contenir au '
                                        'moins 8 caractères.';
                                  }
                                  return null;
                                },
                                onChanged: (_) => ref
                                    .read(userFormProvider.notifier)
                                    .clearErrors(),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              _RoleSummaryCard(
                                user: user,
                                currentUser: currentUser,
                                onManage: () =>
                                    _openRoleSheet(context, user),
                              ),
                              const SizedBox(height: AppDimensions.space2XL),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: formState.isLoading
                                      ? null
                                      : () => _submit(user),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.textOnDarkPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          AppDimensions.borderRadiusInput,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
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
                                      : const Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                        ),
                                  label: Text(
                                    formState.isLoading
                                        ? 'Enregistrement…'
                                        : 'Enregistrer',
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

  void _openRoleSheet(BuildContext context, UserModel user) {
    ref.read(userActionProvider.notifier).reset();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UserRoleEditSheet(
        user: user,
        onUpdated: (updated) {
          ref.read(userDetailProvider(user.id).notifier).update(updated);
          ref.read(userListProvider.notifier).replaceUser(updated);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Rôles mis à jour avec succès.'),
                backgroundColor: AppColors.success,
              ),
            );
          }
        },
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'L\'adresse email est requise.';
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email)) return 'L\'adresse email est invalide.';
    return null;
  }

  String? _serverError(UserActionState formState, String field) {
    return formState.validationErrors?[field]?.firstOrNull;
  }

  Future<void> _submit(UserModel user) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final data = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'username': _usernameCtrl.text.trim().isEmpty
          ? null
          : _usernameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim().isEmpty
          ? null
          : _phoneCtrl.text.trim(),
      if (_passwordCtrl.text.isNotEmpty) 'password': _passwordCtrl.text,
    };

    final updated = await ref
        .read(userFormProvider.notifier)
        .update(user.id, data);
    if (updated != null && mounted) {
      ref.read(userDetailProvider(user.id).notifier).update(updated);
      ref.read(userListProvider.notifier).replaceUser(updated);
      context.go(
        AppRoutes.success,
        extra: ParoisseSuccessArgs(
          title: 'Utilisateur mis à jour !',
          message: 'Les informations de ${updated.name} ont été enregistrées.',
          icon: Icons.check_circle_outline_rounded,
          details: [
            ParoisseSuccessDetail(label: 'Nom', value: updated.name),
            ParoisseSuccessDetail(
              label: 'Identifiant',
              value: updated.loginIdentifier,
            ),
            ParoisseSuccessDetail(
              label: 'Rôles',
              value: updated.roleLabels.isNotEmpty
                  ? updated.roleLabels.join(', ')
                  : 'Aucun',
            ),
          ],
          primaryActionLabel: 'Voir la fiche',
          primaryActionIcon: Icons.visibility_outlined,
          onPrimaryAction: (ctx) => ctx.go(AppRoutes.userDetail(updated.id)),
          secondaryActionLabel: 'Retour aux utilisateurs',
          secondaryActionIcon: Icons.manage_accounts_outlined,
          onSecondaryAction: (ctx) => ctx.go(AppRoutes.users),
        ),
      );
    }
  }
}

// ─── Widgets partagés ─────────────────────────────────────────────────────────

class _FormAppBar extends StatelessWidget {
  const _FormAppBar({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spaceLG,
        AppDimensions.spaceMD,
        AppDimensions.spaceLG,
        AppDimensions.spaceSM,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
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
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textOnDarkPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
    this.obscureText = false,
    this.helperText,
    this.suffixIcon,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? serverError;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final String? helperText;
  final Widget? suffixIcon;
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
      obscureText: obscureText,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        errorText: serverError,
        helperText: helperText,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppColors.surfaceLightCard,
        labelStyle: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        helperStyle: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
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
        errorStyle: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: AppColors.error),
      ),
    );
  }
}

class _ActiveSwitch extends StatelessWidget {
  const _ActiveSwitch({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.borderLightSubtle),
      ),
      child: Row(
        children: [
          Icon(
            value ? Icons.check_circle_outline_rounded : Icons.block_rounded,
            color: value ? AppColors.success : AppColors.textMuted,
            size: 22,
          ),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Compte actif',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value
                      ? 'Le compte pourra se connecter dès sa création.'
                      : 'Le compte sera créé mais ne pourra pas se connecter.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: enabled ? onChanged : null,
            activeThumbColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _RoleSummaryCard extends ConsumerWidget {
  const _RoleSummaryCard({
    required this.user,
    required this.currentUser,
    required this.onManage,
  });

  final UserModel user;
  final AuthUser? currentUser;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canManageRoles =
        currentUser?.hasPermission('users.manage_roles') ?? false;
    final isSelf = currentUser?.id == user.id;

    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.borderLightSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.admin_panel_settings_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              Expanded(
                child: Text(
                  'Rôles et permissions',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          UserRoleChips(roles: user.roles, maxVisible: 10),
          const SizedBox(height: AppDimensions.spaceSM),
          Text(
            '${user.permissions.length} permission'
            '${user.permissions.length != 1 ? "s" : ""} effective'
            '${user.permissions.length != 1 ? "s" : ""}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          if (canManageRoles) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            if (isSelf)
              Text(
                'Vous ne pouvez pas modifier vos propres rôles.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
              )
            else
              OutlinedButton.icon(
                onPressed: onManage,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusInput,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                label: const Text('Modifier les rôles'),
              ),
          ],
        ],
      ),
    );
  }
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
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 18,
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.infoBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.info, size: 18),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.info),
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
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.error),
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
