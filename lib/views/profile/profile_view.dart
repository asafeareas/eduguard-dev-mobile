import 'package:flutter/material.dart';

import '../../models/app_identity.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/auth/auth_validators.dart';
import '../../viewmodels/auth/auth_view_model.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/inline_message.dart';
import '../../widgets/section_header.dart';

/// Perfil do professor autenticado: dados da conta, senha e sessão.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.authViewModel});

  final AuthViewModel authViewModel;

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Suas turmas, chamadas e notas continuam salvas neste aparelho '
          'e voltam no próximo login.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await authViewModel.signOut();
    }
  }

  Future<void> _editName(BuildContext context, String current) async {
    final controller = TextEditingController(text: current);
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Seu nome'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              helperText: 'É assim que você aparece no painel.',
            ),
            validator: AuthValidators.name,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(controller.text.trim());
              }
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (name == null || name == current || !context.mounted) return;
    final error = await authViewModel.updateName(name);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      error ?? 'Nome atualizado.',
      tone: error == null ? AppTone.success : AppTone.danger,
    );
  }

  Future<void> _changePassword(BuildContext context, String email) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Trocar senha'),
        content: Text(
          'Vamos enviar para $email um link para você criar uma nova senha.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Enviar link'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await authViewModel.sendPasswordReset();
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      error ?? 'Link enviado para $email. Confira também o spam.',
      tone: error == null ? AppTone.success : AppTone.danger,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authViewModel,
      builder: (context, _) {
        final teacher = authViewModel.teacher;
        final textTheme = Theme.of(context).textTheme;
        if (teacher == null) {
          return const Scaffold(body: SizedBox.shrink());
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Meu perfil')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              Center(
                child: AppAvatar(
                  initials: teacher.initials,
                  tone: AppTone.accent,
                  size: 80,
                  filled: true,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                teacher.name,
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                teacher.title,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xxl),

              const SectionHeader(title: 'Conta'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _ProfileRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Nome',
                      value: teacher.name,
                      actionIcon: Icons.edit_outlined,
                      onTap: () => _editName(context, teacher.name),
                    ),
                    const Divider(indent: 52),
                    _ProfileRow(
                      icon: Icons.mail_outline_rounded,
                      label: 'E-mail',
                      value: teacher.email,
                    ),
                    const Divider(indent: 52),
                    _ProfileRow(
                      icon: Icons.lock_outline_rounded,
                      label: 'Senha',
                      value: 'Trocar por um link no e-mail',
                      actionIcon: Icons.chevron_right_rounded,
                      onTap: () => _changePassword(context, teacher.email),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const InlineMessage(
                tone: AppTone.info,
                message:
                    'Turmas, chamadas e notas ficam salvas neste aparelho. '
                    'Se você entrar em outro celular, elas não aparecem lá.',
              ),
              const SizedBox(height: AppSpacing.xxxl),

              OutlinedButton.icon(
                onPressed: authViewModel.isSigningOut
                    ? null
                    : () => _confirmSignOut(context),
                icon: const Icon(Icons.logout_rounded, size: AppSizes.iconMd),
                label: const Text('Sair da conta'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  side: BorderSide(
                    color: AppColors.danger.withValues(alpha: 0.4),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                '${AppIdentity.current.name} • Versão ${AppIdentity.current.version}',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
    this.actionIcon,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final IconData? actionIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        child: Row(
          children: [
            Icon(icon, size: AppSizes.iconMd, color: AppColors.textTertiary),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.bodySmall),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(value, style: textTheme.bodyLarge),
                ],
              ),
            ),
            if (actionIcon != null)
              Icon(
                actionIcon,
                size: AppSizes.iconMd,
                color: AppColors.textTertiary,
              ),
          ],
        ),
      ),
    );
  }
}
