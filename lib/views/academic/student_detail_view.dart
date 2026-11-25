import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/academic/academic_class.dart';
import '../../models/academic/student.dart';
import '../../models/academic/student_performance.dart';
import '../../models/grades/assessment.dart';
import '../../services/academic_data_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/academic_format.dart';
import '../../viewmodels/academic/students_view_model.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/metric_tile.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

/// Ficha do estudante na turma: situação, frequência, notas e cadastro.
class StudentDetailView extends StatefulWidget {
  const StudentDetailView({
    super.key,
    required this.student,
    required this.academicClass,
    this.viewModel,
    this.onEdit,
    this.onDelete,
  });

  final Student student;
  final AcademicClass academicClass;

  /// Quando informado, a ficha acompanha edições e o desempenho da turma.
  final StudentsViewModel? viewModel;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  State<StudentDetailView> createState() => _StudentDetailViewState();
}

class _StudentDetailViewState extends State<StudentDetailView> {
  StudentPerformance? _loaded;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested || widget.viewModel?.hasPerformance == true) return;
    _requested = true;
    final scope = context.getInheritedWidgetOfExactType<AcademicScope>()?.scope;
    if (scope == null) return;
    scope.performance
        .forClass(widget.academicClass, studentList: [widget.student])
        .then((result) {
          if (mounted) setState(() => _loaded = result.of(widget.student.id));
        });
  }

  Student get _student {
    final vm = widget.viewModel;
    return vm?.studentById(widget.student.id) ?? widget.student;
  }

  StudentPerformance? get _performance {
    final vm = widget.viewModel;
    if (vm != null && vm.hasPerformance) return vm.performanceOf(_student.id);
    return _loaded;
  }

  void _copyEmail(String email) {
    Clipboard.setData(ClipboardData(text: email));
    showAppSnackBar(context, 'E-mail copiado.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    if (vm == null) return _build(context);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final student = _student;
    final performance = _performance;
    final academicClass = widget.academicClass;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes do estudante'),
        actions: [
          if (widget.onEdit != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Editar dados',
              onPressed: widget.onEdit,
            ),
          if (widget.onDelete != null)
            IconButton(
              icon: const Icon(Icons.person_remove_outlined),
              tooltip: 'Remover da turma',
              onPressed: () {
                Navigator.of(context).pop();
                widget.onDelete!.call();
              },
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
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
              initials: student.initials,
              tone: AppTone.accent,
              size: 80,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            student.name,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            academicClass.name,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          if (performance != null) ...[
            const SizedBox(height: AppSpacing.md),
            Center(child: _StandingBadge(performance: performance)),
          ],
          const SizedBox(height: AppSpacing.xxl),

          if (performance != null) ...[
            _MetricsCard(performance: performance),
            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(
              title: 'Notas',
              subtitle: performance.scores.isEmpty
                  ? null
                  : 'Média ponderada na escala de 0 a 10',
            ),
            _ScoresCard(scores: performance.scores),
            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(
              title: 'Faltas',
              subtitle: performance.sessionsCount == 0
                  ? null
                  : '${performance.absences} de ${performance.sessionsCount} aulas registradas',
            ),
            _AbsencesCard(performance: performance),
            const SizedBox(height: AppSpacing.xxl),
          ],

          const SectionHeader(title: 'Dados cadastrais'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.badge_outlined,
                  label: 'Matrícula',
                  value: student.registration,
                ),
                const Divider(indent: 52),
                _DetailRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'E-mail',
                  value: student.email,
                  trailing: const Icon(
                    Icons.copy_rounded,
                    size: AppSizes.iconSm,
                    color: AppColors.textTertiary,
                  ),
                  onTap: () => _copyEmail(student.email),
                ),
                const Divider(indent: 52),
                _DetailRow(
                  icon: Icons.school_outlined,
                  label: 'Turma',
                  value: '${academicClass.code} • ${academicClass.semester}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StandingBadge extends StatelessWidget {
  const _StandingBadge({required this.performance});

  final StudentPerformance performance;

  @override
  Widget build(BuildContext context) {
    return switch (performance.standing) {
      AcademicStanding.noData => const StatusBadge(
        label: 'Sem chamadas ou notas registradas',
        icon: Icons.hourglass_empty_rounded,
      ),
      AcademicStanding.regular => const StatusBadge(
        label: 'Situação regular',
        icon: Icons.check_circle_rounded,
        tone: AppTone.success,
      ),
      AcademicStanding.atRisk => StatusBadge(
        label: performance.hasLowAttendance && performance.hasLowGrade
            ? 'Em risco: frequência e média'
            : performance.hasLowAttendance
            ? 'Em risco: frequência abaixo de ${kMinimumAttendance.round()}%'
            : 'Em risco: média abaixo de ${formatGrade(kMinimumGrade)}',
        icon: Icons.warning_amber_rounded,
        tone: AppTone.danger,
      ),
    };
  }
}

class _MetricsCard extends StatelessWidget {
  const _MetricsCard({required this.performance});

  final StudentPerformance performance;

  @override
  Widget build(BuildContext context) {
    final rate = performance.attendanceRate;
    final average = performance.average;

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: MetricTile(
                value: rate == null ? '—' : formatPercent(rate),
                label: 'Frequência',
                tone: attendanceTone(rate),
                alignment: CrossAxisAlignment.center,
              ),
            ),
            const VerticalDivider(width: 1, color: AppColors.divider),
            Expanded(
              child: MetricTile(
                value: '${performance.absences}',
                label: 'Faltas',
                tone: performance.absences == 0
                    ? AppTone.neutral
                    : AppTone.warning,
                alignment: CrossAxisAlignment.center,
              ),
            ),
            const VerticalDivider(width: 1, color: AppColors.divider),
            Expanded(
              child: MetricTile(
                value: average == null ? '—' : formatGrade(average),
                label: 'Média',
                tone: gradeTone(average),
                alignment: CrossAxisAlignment.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoresCard extends StatelessWidget {
  const _ScoresCard({required this.scores});

  final List<AssessmentScore> scores;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (scores.isEmpty) {
      return AppCard(
        child: Text(
          'Nenhuma avaliação cadastrada nesta turma.',
          style: textTheme.bodySmall,
        ),
      );
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < scores.length; i++) ...[
            if (i > 0) const Divider(indent: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          scores[i].assessment.title,
                          style: textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${scores[i].assessment.type.label} • peso '
                          '${Assessment.formatScore(scores[i].assessment.weight)} • '
                          '${formatDate(scores[i].assessment.date)}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  scores[i].score == null
                      ? const StatusBadge(label: 'Não lançada')
                      : Text(
                          '${Assessment.formatScore(scores[i].score!)} / '
                          '${Assessment.formatScore(scores[i].assessment.maxScore)}',
                          style: AppTypography.numeric(textTheme.titleSmall)
                              .copyWith(
                                color: gradeTone(scores[i].normalized).color,
                              ),
                        ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AbsencesCard extends StatelessWidget {
  const _AbsencesCard({required this.performance});

  final StudentPerformance performance;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dates = performance.absenceDates;

    if (performance.sessionsCount == 0) {
      return AppCard(
        child: Text(
          'Nenhuma chamada registrada nesta turma ainda.',
          style: textTheme.bodySmall,
        ),
      );
    }
    if (dates.isEmpty) {
      return AppCard(
        child: Text(
          'Presente em todas as aulas registradas.',
          style: textTheme.bodySmall,
        ),
      );
    }

    return AppCard(
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final date in dates)
            StatusBadge(
              label: formatDate(date),
              icon: Icons.event_busy_outlined,
              tone: AppTone.warning,
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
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
            ?trailing,
          ],
        ),
      ),
    );
  }
}
