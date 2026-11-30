import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/paroisse_brand_mark.dart';
import '../../../../shared/widgets/paroisse_dark_text_field.dart';
import '../../../../shared/widgets/paroisse_glass_card.dart';
import '../../../../shared/widgets/paroisse_message_banner.dart';
import '../../../../shared/widgets/paroisse_primary_button.dart';
import '../providers/auth_providers.dart';

/// Écran de connexion réellement connecté à `POST /api/v1/auth/login`.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  static const Key emailFieldKey = Key('login_email_field');
  static const Key passwordFieldKey = Key('login_password_field');
  static const Key passwordToggleKey = Key('login_password_toggle');
  static const Key submitButtonKey = Key('login_submit_button');
  static const Key errorBannerKey = Key('login_error_banner');

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .login(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;

    final authState = ref.read(authControllerProvider);
    if (authState.failure?.hasFieldErrors ?? false) {
      _formKey.currentState?.validate();
    }
  }

  void _onFieldChanged(String _) {
    if (ref.read(authControllerProvider).hasLoginError) {
      ref.read(authControllerProvider.notifier).clearLoginError();
    }
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'L’email est requis.';
    }

    if (!_emailPattern.hasMatch(email)) {
      return 'L’adresse email est invalide.';
    }

    return ref.read(authControllerProvider).failure?.firstFieldError('email');
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le mot de passe est requis.';
    }

    return ref
        .read(authControllerProvider)
        .failure
        ?.firstFieldError('password');
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isAuthenticating;
    final failure = authState.hasLoginError ? authState.failure : null;
    final notice = authState.notice;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceXL,
                  AppDimensions.space2XL,
                  AppDimensions.spaceXL,
                  AppDimensions.space2XL,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 48,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: AutofillGroup(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const ParoisseBrandMark(tileSize: 92),
                            const SizedBox(height: AppDimensions.space2XL),
                            ParoisseGlassCard(
                              width: double.infinity,
                              padding: const EdgeInsets.all(
                                AppDimensions.spaceXL,
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Connexion',
                                      style: textTheme.headlineMedium,
                                    ),
                                    const SizedBox(
                                      height: AppDimensions.spaceSM,
                                    ),
                                    Text(
                                      'Accédez à votre espace de gestion paroissiale.',
                                      style: textTheme.bodyLarge?.copyWith(
                                        color: AppColors.textOnDarkSecondary,
                                      ),
                                    ),
                                    if (notice != null) ...[
                                      const SizedBox(
                                        height: AppDimensions.spaceLG,
                                      ),
                                      ParoisseMessageBanner(
                                        key: const Key('login_notice_banner'),
                                        message: notice,
                                        icon: Icons.lock_clock_outlined,
                                      ),
                                    ],
                                    if (failure != null) ...[
                                      const SizedBox(
                                        height: AppDimensions.spaceLG,
                                      ),
                                      ParoisseMessageBanner(
                                        key: LoginPage.errorBannerKey,
                                        message: failure.message,
                                        isError: true,
                                        icon: Icons.error_outline_rounded,
                                      ),
                                    ],
                                    const SizedBox(
                                      height: AppDimensions.spaceXL,
                                    ),
                                    ParoisseDarkTextField(
                                      fieldKey: LoginPage.emailFieldKey,
                                      controller: _emailController,
                                      label: 'Email',
                                      hint: 'vous@paroisse.cd',
                                      prefixIcon: Icons.alternate_email_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.email,
                                      ],
                                      validator: _validateEmail,
                                      onChanged: _onFieldChanged,
                                      onFieldSubmitted: (_) =>
                                          _passwordFocus.requestFocus(),
                                      enabled: !isLoading,
                                    ),
                                    const SizedBox(
                                      height: AppDimensions.spaceLG,
                                    ),
                                    ParoisseDarkTextField(
                                      fieldKey: LoginPage.passwordFieldKey,
                                      controller: _passwordController,
                                      label: 'Mot de passe',
                                      hint: 'Votre mot de passe',
                                      prefixIcon: Icons.lock_outline_rounded,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      validator: _validatePassword,
                                      onChanged: _onFieldChanged,
                                      onFieldSubmitted: (_) => _submit(),
                                      enabled: !isLoading,
                                      suffixIcon: IconButton(
                                        key: LoginPage.passwordToggleKey,
                                        tooltip: _obscurePassword
                                            ? 'Afficher le mot de passe'
                                            : 'Masquer le mot de passe',
                                        onPressed: isLoading
                                            ? null
                                            : () {
                                                setState(() {
                                                  _obscurePassword =
                                                      !_obscurePassword;
                                                });
                                              },
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          size: 20,
                                          color: AppColors.textOnDarkSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(
                                      height: AppDimensions.spaceXL,
                                    ),
                                    ParoissePrimaryButton(
                                      key: LoginPage.submitButtonKey,
                                      label: 'Se connecter',
                                      icon: Icons.login_rounded,
                                      isLoading: isLoading,
                                      onPressed: isLoading ? null : _submit,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceLG),
                            Text(
                              'Accès réservé aux responsables de la paroisse.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textOnDarkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
