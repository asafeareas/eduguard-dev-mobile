import 'package:flutter/material.dart';

import '../models/academic/academic_class.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';
import 'status_badge.dart';

/// Card reutilizável para exibição de turma cadastrada.
class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.academicClass,
    this.onTap,
    this.onAttendanceTap,
    this.onGradesTap,
    this.onEditTap,
    this.onDeleteTap,
  });

  final AcademicClass academicClass;
  final VoidCallback? onTap;
  final VoidCallback? onAttendanceTap;
  final VoidCallback? onGradesTap;
  final VoidCallback? onEditTap;
  final VoidCallback? onDeleteTap;
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Código e semestre
          Row(
            children: [
              StatusBadge(label: academicClass.code, tone: AppTone.accent),
              const Spacer(),
              Text(academicClass.semester, style: textTheme.labelMedium),
              if (onEditTap != null || onDeleteTap != null) ...[
                const SizedBox(width: AppSpacing.xs),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert,
                    size: AppSizes.iconSm,
                    color: AppColors.textSecondary,
                  ),
                  onSelected: (val) {
                    if (val == 'edit') onEditTap?.call();
                    if (val == 'delete') onDeleteTap?.call();
                  },
                  itemBuilder: (ctx) => [
                    if (onEditTap != null)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 20),
                            SizedBox(width: AppSpacing.md),
                            Text('Editar turma'),
                          ],
                        ),
                      ),
                    if (onDeleteTap != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: AppColors.danger,
                            ),
                            SizedBox(width: AppSpacing.md),
                            Text(
                              'Excluir turma',
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Nome da turma e curso
          Text(
            academicClass.name,
            style: textTheme.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            academicClass.course,
            style: textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.md),

          // Metadados: alunos, turno, sala
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              _MetaItem(
                icon: Icons.people_alt_outlined,
                label: '${academicClass.studentsCount} alunos',
              ),
              _MetaItem(
                icon: Icons.event_repeat_rounded,
                label: academicClass.scheduleLabel,
              ),
              _MetaItem(
                icon: Icons.meeting_room_outlined,
                label: academicClass.room,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),

          // Rodapé: próxima aula + ações rápidas
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 7,
                color: academicClass.hasSchedule
                    ? AppColors.success
                    : AppColors.textTertiary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  academicClass.hasSchedule
                      ? 'Próxima aula: ${academicClass.nextClassLabel(DateTime.now())}'
                      : academicClass.nextClassLabel(DateTime.now()),
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onAttendanceTap != null)
                _QuickAction(
                  tooltip: 'Fazer chamada',
                  icon: Icons.fact_check_outlined,
                  onPressed: onAttendanceTap!,
                ),
              if (onGradesTap != null) ...[
                const SizedBox(width: AppSpacing.xs),
                _QuickAction(
                  tooltip: 'Lançar notas',
                  icon: Icons.grade_outlined,
                  onPressed: onGradesTap!,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 200),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconXs, color: AppColors.textTertiary),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: AppSizes.iconMd),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceHighest,
        foregroundColor: AppColors.textPrimary,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
      ),
    );
  }
}
