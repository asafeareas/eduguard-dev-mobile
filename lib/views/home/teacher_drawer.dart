import 'package:flutter/material.dart';

import '../../models/teacher/teacher_profile.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/status_badge.dart';

/// Destinos do menu principal do docente.
enum TeacherMenuItem {
  dashboard,
  classes,
  attendance,
  grades,
  timetable,
  profile,
  signOut,
}

extension TeacherMenuItemInfo on TeacherMenuItem {
  String get label => switch (this) {
    TeacherMenuItem.dashboard => 'Painel',
    TeacherMenuItem.classes => 'Minhas turmas',
    TeacherMenuItem.attendance => 'Chamada',
    TeacherMenuItem.grades => 'Lançar notas',
    TeacherMenuItem.timetable => 'Grade de horários',
    TeacherMenuItem.profile => 'Meu perfil',
    TeacherMenuItem.signOut => 'Sair da conta',
  };

  IconData get icon => switch (this) {
    TeacherMenuItem.dashboard => Icons.space_dashboard_outlined,
    TeacherMenuItem.classes => Icons.groups_outlined,
    TeacherMenuItem.attendance => Icons.fact_check_outlined,
    TeacherMenuItem.grades => Icons.grade_outlined,
    TeacherMenuItem.timetable => Icons.calendar_month_outlined,
    TeacherMenuItem.profile => Icons.person_outline_rounded,
    TeacherMenuItem.signOut => Icons.logout_rounded,
  };
}

/// Menu lateral com as áreas do sistema acadêmico.
class TeacherDrawer extends StatelessWidget {
  const TeacherDrawer({
    super.key,
    required this.teacher,
    required this.semester,
    required this.version,
    required this.onSelected,
    this.badges = const {},
    this.showSignOut = false,
  });

  final TeacherProfile teacher;
  final String semester;
  final String version;
  final ValueChanged<TeacherMenuItem> onSelected;

  /// Contadores exibidos ao lado de cada item (ex.: pendências).
  final Map<TeacherMenuItem, int> badges;

  final bool showSignOut;

  void _select(BuildContext context, TeacherMenuItem item) {
    Navigator.of(context).pop();
    if (item != TeacherMenuItem.dashboard) onSelected(item);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Drawer(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(AppRadius.lg),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Identificação do docente
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppAvatar(
                    initials: teacher.initials,
                    tone: AppTone.accent,
                    size: 52,
                    filled: true,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    teacher.name,
                    style: textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    teacher.email,
                    style: textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusBadge(label: teacher.title, tone: AppTone.accent),
                      StatusBadge(
                        label: 'Semestre $semester',
                        icon: Icons.event_note_outlined,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                children: [
                  const _MenuSectionLabel('ACADÊMICO'),
                  for (final item in const [
                    TeacherMenuItem.dashboard,
                    TeacherMenuItem.classes,
                    TeacherMenuItem.attendance,
                    TeacherMenuItem.grades,
                    TeacherMenuItem.timetable,
                  ])
                    _MenuTile(
                      item: item,
                      selected: item == TeacherMenuItem.dashboard,
                      badge: badges[item],
                      onTap: () => _select(context, item),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  const _MenuSectionLabel('CONTA'),
                  _MenuTile(
                    item: TeacherMenuItem.profile,
                    onTap: () => _select(context, TeacherMenuItem.profile),
                  ),
                  if (showSignOut)
                    _MenuTile(
                      item: TeacherMenuItem.signOut,
                      destructive: true,
                      onTap: () => _select(context, TeacherMenuItem.signOut),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                'EduGuard • Versão $version',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuSectionLabel extends StatelessWidget {
  const _MenuSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Text(label, style: AppTypography.overline),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.item,
    required this.onTap,
    this.selected = false,
    this.destructive = false,
    this.badge,
  });

  final TeacherMenuItem item;
  final VoidCallback onTap;
  final bool selected;
  final bool destructive;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? AppColors.danger
        : (selected ? AppColors.accent : AppColors.textPrimary);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: ListTile(
        selected: selected,
        selectedTileColor: AppColors.accent.withValues(alpha: 0.12),
        leading: Icon(
          item.icon,
          color: destructive
              ? AppColors.danger
              : (selected ? AppColors.accent : AppColors.textSecondary),
        ),
        title: Text(
          item.label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color),
        ),
        trailing: (badge ?? 0) > 0
            ? StatusBadge(label: '$badge', tone: AppTone.warning)
            : null,
        minVerticalPadding: AppSpacing.sm,
        onTap: onTap,
      ),
    );
  }
}
