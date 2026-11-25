import 'package:flutter/material.dart';

import '../../services/auth/auth_repository.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/auth/auth_validators.dart';
import '../../viewmodels/auth/login_view_model.dart';
import '../../viewmodels/auth/register_view_model.dart';
import '../../widgets/app_bottom_sheet.dart';
import '../../widgets/inline_message.dart';
import '../../widgets/password_field.dart';
import 'auth_layout.dart';
import 'register_view.dart';

/// Tela de login do professor (e-mail e senha).
class LoginView extends StatefulWidget {
  const LoginView({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final LoginViewModel _viewModel = LoginViewModel(
    authRepository: widget.authRepository,
  );

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await _viewModel.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    // Em caso de sucesso, o AuthViewModel redireciona ao dashboard.
  }

  void _openRegister() {
    _viewModel.clearError();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterView(
          viewModel: RegisterViewModel(authRepository: widget.authRepository),
        ),
      ),
    );
  }

  void _openPasswordReset() {
    _viewModel.clearError();
    showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PasswordResetSheet(
        authRepository: widget.authRepository,
        initialEmail: _emailController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final isSubmitting = _viewModel.isSubmitting;

        return AuthLayout(
          title: 'Entre na sua conta',
          subtitle: 'Chamadas, notas e turmas do semestre em um só lugar.',
          form: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_viewModel.errorMessage != null) ...[
                    InlineMessage(message: _viewModel.errorMessage!),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  TextFormField(
                    controller: _emailController,
                    enabled: !isSubmitting,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    onChanged: (_) => _viewModel.clearError(),
                    validator: AuthValidators.email,
                    decoration: const InputDecoration(
                      labelText: 'E-mail',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PasswordField(
                    controller: _passwordController,
                    label: 'Senha',
                    enabled: !isSubmitting,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _viewModel.clearError(),
                    onFieldSubmitted: (_) => _submit(),
                    validator: AuthValidators.loginPassword,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: isSubmitting ? null : _openPasswordReset,
                      child: const Text('Esqueci minha senha'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: isSubmitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                    ),
                    child: SubmitButtonChild(
                      label: 'Entrar',
                      isLoading: isSubmitting,
                    ),
                  ),
                ],
              ),
            ),
          ),
          footer: AuthFooterLink(
            question: 'Ainda não tem conta?',
            actionLabel: 'Criar conta',
            onPressed: isSubmitting ? null : _openRegister,
          ),
        );
      },
    );
  }
}

/// Folha para solicitar o link de redefinição de senha.
class _PasswordResetSheet extends StatefulWidget {
  const _PasswordResetSheet({
    required this.authRepository,
    required this.initialEmail,
  });

  final AuthRepository authRepository;
  final String initialEmail;

  @override
  State<_PasswordResetSheet> createState() => _PasswordResetSheetState();
}

class _PasswordResetSheetState extends State<_PasswordResetSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  bool _isSending = false;
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final email = _emailController.text.trim();
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      await widget.authRepository.sendPasswordReset(email);
      if (mounted) setState(() => _sentTo = email);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Não foi possível enviar o link. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sentTo = _sentTo;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: sentTo != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHeader(title: 'Confira seu e-mail'),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Se houver uma conta para $sentTo, você vai receber um '
                    'link para criar uma nova senha. Se não encontrar, '
                    'olhe também a pasta de spam.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Voltar ao login'),
                  ),
                  TextButton(
                    onPressed: _isSending ? null : _send,
                    child: const Text('Reenviar link'),
                  ),
                ],
              )
            : Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetHeader(
                      title: 'Redefinir senha',
                      subtitle:
                          'Informe o e-mail da sua conta e enviaremos um link '
                          'para criar uma nova senha.',
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (_error != null) ...[
                      InlineMessage(message: _error!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    TextFormField(
                      controller: _emailController,
                      enabled: !_isSending,
                      autofocus: widget.initialEmail.isEmpty,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.send,
                      onFieldSubmitted: (_) => _send(),
                      validator: AuthValidators.email,
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    FilledButton(
                      onPressed: _isSending ? null : _send,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSizes.buttonHeight,
                        ),
                      ),
                      child: SubmitButtonChild(
                        label: 'Enviar link de redefinição',
                        isLoading: _isSending,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
