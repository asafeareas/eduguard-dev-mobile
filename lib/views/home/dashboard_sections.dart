import 'package:flutter/material.dart';

export '../../utils/academic_format.dart';

import '../../models/academic/academic_class.dart';
import '../../models/dashboard/dashboard_insights.dart';
import '../../models/grades/assessment.dart';
import '../../theme/app_theme.dart';
import '../../utils/academic_format.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_tile.dart';
import '../../widgets/status_badge.dart';

// ---------------------------------------------------------------------------
// Cabeçalho de boas-vindas
// ---------------------------------------------------------------------------

class DashboardGreeting extends StatelessWidget {
  const DashboardGreeting({
    super.key,
    required this.greeting,
    required this.firstName,
    required this.dateLabel,
    required this.semester,
    required this.todayClassesCount,
  });

  final String greeting;
  final String firstName;
  final String dateLabel;
  final String semester;
  final int todayClassesCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final classesLabel = switch (todayClassesCount) {
      0 => 'Sem aulas hoje',
      1 => '1 aula hoje',
      _ => '$todayClassesCount aulas hoje',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(dateLabel.toUpperCase(), style: AppTypography.overline),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$greeting, $firstName',
          style: textTheme.headlineMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            StatusBadge(
              label: 'Semestre $semester',
              icon: Icons.event_note_outlined,
              tone: AppTone.accent,
            ),
            StatusBadge(label: classesLabel, icon: Icons.today_outlined),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Próxima aula
// ---------------------------------------------------------------------------

class NextClassCard extends StatelessWidget {
  const NextClassCard({
    super.key,
    required this.academicClass,
    required this.label,
    required this.onAttendanceTap,
    required this.onGradesTap,
    required this.onTap,
  });

  final AcademicClass academicClass;

  /// Quando é a aula (ex.: "Hoje às 19:00").
  final String label;
  final VoidCallback onAttendanceTap;
  final VoidCallback onGradesTap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.accent.withValues(alpha: 0.28),
              AppColors.accentMuted.withValues(alpha: 0.55),
              AppColors.surface,
            ],
          ),
        ),
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.circle, size: 8, color: AppColors.success),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      label == 'Em andamento' ? 'AULA AGORA' : 'PRÓXIMA AULA',
                      style: AppTypography.overline.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: StatusBadge(
                          label: label,
                          icon: Icons.schedule_rounded,
                          tone: AppTone.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  academicClass.name,
                  style: textTheme.titleLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${academicClass.code} • ${academicClass.course}',
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _InlineMeta(
                      icon: Icons.meeting_room_outlined,
                      label: academicClass.room,
                    ),
                    _InlineMeta(
                      icon: Icons.people_alt_outlined,
                      label: '${academicClass.studentsCount} estudantes',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onAttendanceTap,
                        icon: const Icon(
                          Icons.fact_check_outlined,
                          size: AppSizes.iconMd,
                        ),
                        label: const FittedBox(child: Text('Fazer chamada')),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onGradesTap,
                        icon: const Icon(
                          Icons.grade_outlined,
                          size: AppSizes.iconMd,
                        ),
                        label: const FittedBox(child: Text('Lançar notas')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineMeta extends StatelessWidget {
  const _InlineMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconSm, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Indicadores (KPIs)
// ---------------------------------------------------------------------------

class KpiData {
  const KpiData({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    this.tone = AppTone.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final AppTone tone;
  final VoidCallback? onTap;
}

/// Grade 2x2 (ou 4 colunas em telas largas) de indicadores.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.items});

  final List<KpiData> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 4 : 2;
        const gap = AppSpacing.sm;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _KpiTile(data: item),
              ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.data});

  final KpiData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: data.onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(icon: data.icon, tone: data.tone, size: 32),
              const Spacer(),
              if (data.onTap != null)
                const Icon(
                  Icons.arrow_outward_rounded,
                  size: AppSizes.iconSm,
                  color: AppColors.textTertiary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              style: textTheme.headlineSmall?.copyWith(
                color:
                    data.tone == AppTone.neutral ||
                        data.tone == AppTone.accent ||
                        data.tone == AppTone.info
                    ? AppColors.textPrimary
                    : data.tone.color,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            data.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            data.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Acesso rápido (menu de atalhos)
// ---------------------------------------------------------------------------

class QuickAccessItem {
  const QuickAccessItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.tone = AppTone.accent,
    this.badge,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final AppTone tone;
  final int? badge;
}

class QuickAccessGrid extends StatelessWidget {
  const QuickAccessGrid({super.key, required this.items});

  final List<QuickAccessItem> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items)
            Expanded(child: _QuickAccessButton(item: item)),
        ],
      ),
    );
  }
}

class _QuickAccessButton extends StatelessWidget {
  const _QuickAccessButton({required this.item});

  final QuickAccessItem item;

  @override
  Widget build(BuildContext context) {
    final badge = item.badge ?? 0;

    return Semantics(
      button: true,
      label: item.label,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxs,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                backgroundColor: AppColors.warning,
                textColor: AppColors.background,
                child: IconTile(icon: item.icon, tone: item.tone, size: 48),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                item.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pendências
// ---------------------------------------------------------------------------

class PendingTasksCard extends StatelessWidget {
  const PendingTasksCard({
    super.key,
    required this.insights,
    required this.now,
    required this.onAttendanceTap,
    required this.onGradesTap,
    this.maxItems,
  });

  final DashboardInsights insights;
  final DateTime now;
  final ValueChanged<AcademicClass> onAttendanceTap;
  final ValueChanged<AcademicClass> onGradesTap;
  final int? maxItems;

  @override
  Widget build(BuildContext context) {
    final tasks = <Widget>[
      for (final item in insights.pendingAttendance)
        _TaskRow(
          icon: Icons.fact_check_outlined,
          tone: AppTone.danger,
          title: 'Chamada de hoje não registrada',
          subtitle: '${item.code} • ${item.name}',
          actionLabel: 'Registrar',
          onTap: () => onAttendanceTap(item),
        ),
      for (final pending in insights.pendingGrades)
        _TaskRow(
          icon: Icons.edit_note_rounded,
          tone: AppTone.warning,
          title: 'Notas de ${pending.assessment.title}',
          subtitle:
              '${pending.academicClass.code} • aplicada ${relativeDays(pending.assessment.date, now).toLowerCase()}',
          actionLabel: 'Lançar',
          onTap: () => onGradesTap(pending.academicClass),
        ),
    ];

    if (tasks.isEmpty) {
      return const _EmptyCard(
        icon: Icons.task_alt_rounded,
        tone: AppTone.success,
        title: 'Tudo em dia',
        message: 'Nenhuma chamada ou lançamento de notas pendente.',
      );
    }

    final visible = maxItems == null ? tasks : tasks.take(maxItems!).toList();
    return _ListCard(children: visible);
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  final IconData icon;
  final AppTone tone;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            IconTile(icon: icon, tone: tone, size: 36),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              actionLabel,
              style: textTheme.labelLarge?.copyWith(color: AppColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Agenda do dia
// ---------------------------------------------------------------------------

class TodayAgendaCard extends StatelessWidget {
  const TodayAgendaCard({
    super.key,
    required this.classes,
    required this.pendingAttendance,
    required this.recordedToday,
    required this.onClassTap,
  });

  final List<AcademicClass> classes;
  final Set<String> recordedToday;
  final List<AcademicClass> pendingAttendance;
  final ValueChanged<AcademicClass> onClassTap;

  @override
  Widget build(BuildContext context) {
    if (classes.isEmpty) {
      return const _EmptyCard(
        icon: Icons.free_breakfast_outlined,
        tone: AppTone.info,
        title: 'Sem aulas hoje',
        message: 'Nenhuma das suas turmas tem aula marcada para hoje.',
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final pendingIds = pendingAttendance.map((c) => c.id).toSet();

    return _ListCard(
      children: [
        for (final item in classes)
          InkWell(
            onTap: () => onClassTap(item),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 52,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.startTime ?? '--:--',
                            style: AppTypography.numeric(textTheme.titleSmall),
                          ),
                          Text(item.shift, style: textTheme.labelSmall),
                        ],
                      ),
                    ),
                    Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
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
                            item.name,
                            style: textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${item.code} • ${item.room}',
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          recordedToday.contains(item.id)
                              ? const StatusBadge(
                                  label: 'Chamada registrada',
                                  tone: AppTone.success,
                                )
                              : pendingIds.contains(item.id)
                              ? const StatusBadge(
                                  label: 'Chamada pendente',
                                  tone: AppTone.warning,
                                )
                              : const StatusBadge(label: 'Ainda não começou'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Frequência por turma
// ---------------------------------------------------------------------------

class AttendanceOverviewCard extends StatelessWidget {
  const AttendanceOverviewCard({
    super.key,
    required this.summaries,
    required this.onClassTap,
  });

  final List<ClassAttendanceSummary> summaries;
  final ValueChanged<AcademicClass> onClassTap;

  @override
  Widget build(BuildContext context) {
    if (summaries.isEmpty) {
      return const _EmptyCard(
        icon: Icons.insights_outlined,
        tone: AppTone.neutral,
        title: 'Sem dados de frequência',
        message: 'As porcentagens aparecem depois da primeira chamada salva.',
      );
    }

    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final summary in summaries)
            InkWell(
              onTap: () => onClassTap(summary.academicClass),
              borderRadius: AppRadius.smAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            summary.academicClass.name,
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          summary.rate == null
                              ? 'Sem chamadas'
                              : formatPercent(summary.rate!),
                          style: AppTypography.numeric(
                            textTheme.labelMedium,
                          ).copyWith(color: attendanceTone(summary.rate).color),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: AppRadius.pillAll,
                      child: LinearProgressIndicator(
                        value: (summary.rate ?? 0) / 100,
                        minHeight: 6,
                        color: attendanceTone(summary.rate).color,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${summary.academicClass.code} • ${summary.sessionsCount} chamada(s) registrada(s)',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: AppSizes.iconXs,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Frequência mínima para aprovação: ${kMinimumAttendance.round()}%',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Estudantes em risco
// ---------------------------------------------------------------------------

class AtRiskStudentsCard extends StatelessWidget {
  const AtRiskStudentsCard({
    super.key,
    required this.students,
    required this.onStudentTap,
    this.maxItems,
  });

  final List<AtRiskStudent> students;
  final ValueChanged<AtRiskStudent> onStudentTap;
  final int? maxItems;

  @override
  Widget build(BuildContext context) {
    if (students.isEmpty) {
      return const _EmptyCard(
        icon: Icons.verified_outlined,
        tone: AppTone.success,
        title: 'Nenhum estudante em risco',
        message: 'Todos estão acima da frequência e da média mínimas.',
      );
    }

    final visible = maxItems == null
        ? students
        : students.take(maxItems!).toList();

    return _ListCard(
      children: [
        for (final item in visible)
          AtRiskStudentRow(item: item, onTap: () => onStudentTap(item)),
      ],
    );
  }
}

class AtRiskStudentRow extends StatelessWidget {
  const AtRiskStudentRow({super.key, required this.item, required this.onTap});

  final AtRiskStudent item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final student = item.student;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            AppAvatar(
              initials: student.initials,
              tone: item.reason == RiskReason.both
                  ? AppTone.danger
                  : AppTone.warning,
              size: AppSizes.avatarSm,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    style: textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    item.academicClass.code,
                    style: textTheme.bodySmall,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge(
                  label: item.performance.attendanceRate == null
                      ? 'Freq. —'
                      : 'Freq. ${formatPercent(item.performance.attendanceRate!)}',
                  tone: item.hasLowAttendance
                      ? AppTone.danger
                      : AppTone.neutral,
                ),
                const SizedBox(height: AppSpacing.xs),
                StatusBadge(
                  label: item.performance.average == null
                      ? 'Média —'
                      : 'Média ${formatGrade(item.performance.average!)}',
                  tone: item.hasLowGrade ? AppTone.danger : AppTone.neutral,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Próximas avaliações
// ---------------------------------------------------------------------------

class UpcomingAssessmentsCard extends StatelessWidget {
  const UpcomingAssessmentsCard({
    super.key,
    required this.assessments,
    required this.now,
    required this.onTap,
  });

  final List<AssessmentInsight> assessments;
  final DateTime now;
  final ValueChanged<AcademicClass> onTap;

  @override
  Widget build(BuildContext context) {
    if (assessments.isEmpty) {
      return const _EmptyCard(
        icon: Icons.event_available_outlined,
        tone: AppTone.neutral,
        title: 'Nenhuma avaliação agendada',
        message: 'Avaliações com data futura aparecem aqui.',
      );
    }

    final textTheme = Theme.of(context).textTheme;

    return _ListCard(
      children: [
        for (final item in assessments)
          InkWell(
            onTap: () => onTap(item.academicClass),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  _DateBlock(date: item.assessment.date),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.assessment.title,
                          style: textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${item.assessment.type.label} • ${item.academicClass.code} • ${item.academicClass.name}',
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(
                    label: relativeDays(item.assessment.date, now),
                    tone: AppTone.info,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final parts = formatShortDate(date).split(' ');
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      decoration: const BoxDecoration(
        color: AppColors.surfaceHighest,
        borderRadius: AppRadius.smAll,
      ),
      child: Column(
        children: [
          Text(parts.first, style: AppTypography.numeric(textTheme.titleSmall)),
          Text(
            parts.last.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Auxiliares
// ---------------------------------------------------------------------------

/// Card com linhas separadas por divisores.
class _ListCard extends StatelessWidget {
  const _ListCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: AppSpacing.lg),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final AppTone tone;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Row(
        children: [
          IconTile(icon: icon, tone: tone),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                Text(message, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Primeiros passos
// ---------------------------------------------------------------------------

class OnboardingStepData {
  const OnboardingStepData({
    required this.title,
    required this.description,
    required this.done,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool done;
  final VoidCallback? onTap;
}

/// Guia de configuração inicial com progresso visível.
class OnboardingCard extends StatelessWidget {
  const OnboardingCard({
    super.key,
    required this.steps,
    this.onLoadSamples,
    this.isLoadingSamples = false,
  });

  final List<OnboardingStepData> steps;
  final VoidCallback? onLoadSamples;
  final bool isLoadingSamples;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final done = steps.where((s) => s.done).length;
    final nextIndex = steps.indexWhere((s) => !s.done);

    return AppCard(
      borderColor: AppColors.accent.withValues(alpha: 0.35),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Configure sua primeira turma',
                        style: textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '$done de ${steps.length}',
                      style: AppTypography.numeric(textTheme.labelMedium),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Com esses passos, o painel passa a mostrar frequência, '
                  'pendências e estudantes em risco.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: AppRadius.pillAll,
                  child: LinearProgressIndicator(
                    value: done / steps.length,
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < steps.length; i++) ...[
            const Divider(indent: AppSpacing.lg),
            _OnboardingRow(
              index: i + 1,
              step: steps[i],
              isNext: i == nextIndex,
            ),
          ],
          if (onLoadSamples != null) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: TextButton.icon(
                onPressed: isLoadingSamples ? null : onLoadSamples,
                icon: isLoadingSamples
                    ? const SizedBox(
                        width: AppSizes.iconSm,
                        height: AppSizes.iconSm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.auto_awesome_outlined,
                        size: AppSizes.iconMd,
                      ),
                label: const Text('Explorar com dados de exemplo'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OnboardingRow extends StatelessWidget {
  const _OnboardingRow({
    required this.index,
    required this.step,
    required this.isNext,
  });

  final int index;
  final OnboardingStepData step;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enabled = !step.done && step.onTap != null;

    return InkWell(
      onTap: enabled ? step.onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: step.done
                    ? AppColors.success
                    : (isNext ? AppColors.accent : AppColors.surfaceHighest),
              ),
              child: step.done
                  ? const Icon(
                      Icons.check_rounded,
                      size: AppSizes.iconSm,
                      color: AppColors.onAccent,
                    )
                  : Text(
                      '$index',
                      style: textTheme.labelMedium?.copyWith(
                        color: isNext
                            ? AppColors.onAccent
                            : AppColors.textSecondary,
                      ),
                    ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: textTheme.titleSmall?.copyWith(
                      color: step.done
                          ? AppColors.textTertiary
                          : AppColors.textPrimary,
                      decoration: step.done ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.textTertiary,
                    ),
                  ),
                  if (!step.done)
                    Text(step.description, style: textTheme.bodySmall),
                ],
              ),
            ),
            if (enabled)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
          ],
        ),
      ),
    );
  }
}
