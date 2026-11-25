import 'package:flutter/material.dart';

import '../../models/academic/academic_class.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/status_badge.dart';

/// Grade horária semanal, montada a partir dos dias e horários das turmas.
class TimetableView extends StatelessWidget {
  const TimetableView({
    super.key,
    required this.classes,
    required this.semester,
    this.now,
    this.onClassTap,
    this.onCreateClass,
  });

  final List<AcademicClass> classes;
  final String semester;
  final DateTime? now;
  final ValueChanged<AcademicClass>? onClassTap;
  final VoidCallback? onCreateClass;

  @override
  Widget build(BuildContext context) {
    final today = now ?? DateTime.now();
    final scheduled = classes.where((c) => c.hasSchedule).toList();
    final unscheduled = classes.where((c) => !c.hasSchedule).toList();
    final lastDay = scheduled.any((c) => c.weekdays.contains(7))
        ? 7
        : (scheduled.any((c) => c.weekdays.contains(6)) ? 6 : 5);

    return Scaffold(
      appBar: AppBar(title: const Text('Grade de horários')),
      body: classes.isEmpty
          ? EmptyStateView(
              icon: Icons.calendar_month_outlined,
              title: 'Sua grade está vazia',
              message: 'Ao cadastrar uma turma com dias e horário, ela aparece aqui.',
              actionLabel: onCreateClass == null ? null : 'Cadastrar turma',
              onActionPressed: onCreateClass,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              children: [
                Text(
                  'Semestre $semester • ${classes.length} turma(s)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                for (var day = 1; day <= lastDay; day++)
                  _DaySection(
                    weekday: day,
                    isToday: today.weekday == day,
                    classes:
                        scheduled
                            .where((c) => c.weekdays.contains(day))
                            .toList()
                          ..sort(
                            (a, b) => (a.startMinutes ?? 0).compareTo(
                              b.startMinutes ?? 0,
                            ),
                          ),
                    onClassTap: onClassTap,
                  ),
                if (unscheduled.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('SEM HORÁRIO DEFINIDO', style: AppTypography.overline),
                  const SizedBox(height: AppSpacing.sm),
                  for (final item in unscheduled)
                    _ClassEntry(academicClass: item, onTap: onClassTap),
                ],
              ],
            ),
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.weekday,
    required this.isToday,
    required this.classes,
    required this.onClassTap,
  });

  final int weekday;
  final bool isToday;
  final List<AcademicClass> classes;
  final ValueChanged<AcademicClass>? onClassTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                AcademicClass.weekdayNames[weekday - 1],
                style: textTheme.titleSmall?.copyWith(
                  color: isToday ? AppColors.accent : AppColors.textPrimary,
                ),
              ),
              if (isToday) ...[
                const SizedBox(width: AppSpacing.sm),
                const StatusBadge(label: 'Hoje', tone: AppTone.accent),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (classes.isEmpty)
            Text(
              'Sem aulas',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textTertiary,
              ),
            )
          else
            for (final item in classes)
              _ClassEntry(academicClass: item, onTap: onClassTap),
        ],
      ),
    );
  }
}

class _ClassEntry extends StatelessWidget {
  const _ClassEntry({required this.academicClass, required this.onTap});

  final AcademicClass academicClass;
  final ValueChanged<AcademicClass>? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: onTap == null ? null : () => onTap!(academicClass),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              academicClass.startTime ?? '--:--',
              style: AppTypography.numeric(textTheme.titleSmall),
            ),
          ),
          Container(
            width: 3,
            height: 36,
            margin: const EdgeInsets.only(right: AppSpacing.md),
            decoration: const BoxDecoration(
              color: AppColors.accent,
              borderRadius: AppRadius.pillAll,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  academicClass.name,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${academicClass.code} • ${academicClass.room}',
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
