import 'package:flutter/material.dart';

import '../../models/academic/academic_class.dart';
import '../../models/dashboard/dashboard_insights.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/attendance/attendance_view_model.dart';
import '../../viewmodels/grades/grades_view_model.dart';
import '../../viewmodels/home_view_model.dart';
import '../../widgets/app_bottom_sheet.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_tile.dart';
import '../../widgets/section_header.dart';
import '../academic/classes_view.dart';
import '../academic/student_detail_view.dart';
import '../academic/timetable_view.dart';
import '../attendance/attendance_view.dart';
import '../grades/grades_view.dart';
import 'dashboard_sections.dart';
import 'teacher_drawer.dart';

/// Painel do Docente: primeira tela após o login.
///
/// Reúne o que o professor precisa acompanhar no dia (próxima aula, agenda,
/// pendências de chamada e notas, estudantes em risco e indicadores do
/// semestre) e um menu lateral com todas as áreas acadêmicas.
class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    required this.viewModel,
    this.onProfileTap,
    this.onSignOut,
  });

  final HomeViewModel viewModel;

  /// Abre o perfil do professor autenticado.
  final VoidCallback? onProfileTap;

  /// Encerra a sessão (exibido no menu lateral quando informado).
  final Future<void> Function()? onSignOut;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  HomeViewModel get _vm => widget.viewModel;

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Navegação
  // -------------------------------------------------------------------------

  /// Abre uma tela e, ao voltar, atualiza os indicadores do painel.
  Future<void> _open(WidgetBuilder builder) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
    if (mounted) await _vm.refreshInsights();
  }

  void _openClasses() =>
      _open((_) => ClassesView(viewModel: _vm.classesViewModel));

  void _openAttendance(AcademicClass item) => _open(
    (_) => AttendanceView(
      viewModel: AttendanceViewModel(
        academicClass: item,
        repository: _vm.attendanceRepository,
        studentsRepository: _vm.studentsRepository,
      ),
    ),
  );

  void _openGrades(AcademicClass item) => _open(
    (_) => GradesView(
      viewModel: GradesViewModel(
        academicClass: item,
        repository: _vm.gradesRepository,
        studentsRepository: _vm.studentsRepository,
      ),
    ),
  );

  void _openStudent(AtRiskStudent item) => _open(
    (_) => StudentDetailView(
      student: item.student,
      academicClass: item.academicClass,
    ),
  );

  void _onMenuSelected(TeacherMenuItem item) {
    switch (item) {
      case TeacherMenuItem.dashboard:
        break;
      case TeacherMenuItem.classes:
        _openClasses();
      case TeacherMenuItem.attendance:
        _selectClassFor(
          sheetTitle: 'Chamada de qual turma?',
          onSelected: _openAttendance,
        );
      case TeacherMenuItem.grades:
        _selectClassFor(
          sheetTitle: 'Notas de qual turma?',
          onSelected: _openGrades,
        );
      case TeacherMenuItem.timetable:
        _openTimetable();
      case TeacherMenuItem.profile:
        widget.onProfileTap?.call();
      case TeacherMenuItem.signOut:
        _confirmSignOut();
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Suas turmas, frequências e notas continuam salvas neste dispositivo '
          'e estarão disponíveis no próximo login.',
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
    if (confirmed == true) await widget.onSignOut?.call();
  }

  // -------------------------------------------------------------------------
  // Folhas modais
  // -------------------------------------------------------------------------

  void _selectClassFor({
    required String sheetTitle,
    required ValueChanged<AcademicClass> onSelected,
  }) {
    final classes = _vm.classesViewModel.classes;
    if (classes.isEmpty) {
      _openClasses();
      return;
    }
    if (classes.length == 1) {
      onSelected(classes.first);
      return;
    }

    // Turmas com aula hoje aparecem primeiro.
    final today = _vm.now;
    final ordered = [
      ...classes.where((c) => c.meetsOn(today)),
      ...classes.where((c) => !c.meetsOn(today)),
    ];

    _showListSheet(
      title: sheetTitle,
      subtitle: 'Turmas com aula hoje aparecem primeiro.',
      builder: (ctx) => [
        for (final item in ordered)
          AppCard(
            color: AppColors.surfaceHighest.withValues(alpha: 0.6),
            padding: const EdgeInsets.all(AppSpacing.md),
            onTap: () {
              Navigator.of(ctx).pop();
              onSelected(item);
            },
            child: Row(
              children: [
                const IconTile(icon: Icons.school_outlined),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(ctx).textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${item.code} • ${item.nextClassLabel(today)}',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _openTimetable() => _open(
    (_) => TimetableView(
      classes: _vm.classesViewModel.classes,
      semester: _vm.currentSemester,
      now: _vm.now,
      onClassTap: _openAttendance,
      onCreateClass: _openClasses,
    ),
  );

  void _showPendingTasks() {
    final insights = _vm.insights;
    _showListSheet(
      title: 'Pendências',
      subtitle: insights.pendingTasksCount == 0
          ? 'Nenhuma pendência no momento'
          : '${insights.pendingTasksCount} item(ns) aguardando ação',
      builder: (ctx) => [
        PendingTasksCard(
          insights: insights,
          now: _vm.now,
          onAttendanceTap: (item) {
            Navigator.of(ctx).pop();
            _openAttendance(item);
          },
          onGradesTap: (item) {
            Navigator.of(ctx).pop();
            _openGrades(item);
          },
        ),
      ],
    );
  }

  void _showAllAtRisk() {
    final students = _vm.insights.atRiskStudents;
    _showListSheet(
      title: 'Estudantes em risco',
      subtitle:
          '${students.length} estudante(s) com frequência < ${kMinimumAttendance.round()}% ou média < ${formatGrade(kMinimumGrade)}',
      builder: (ctx) => [
        AtRiskStudentsCard(
          students: students,
          onStudentTap: (item) {
            Navigator.of(ctx).pop();
            _openStudent(item);
          },
        ),
      ],
    );
  }

  void _showListSheet({
    required String title,
    required String subtitle,
    required List<Widget> Function(BuildContext ctx) builder,
  }) {
    showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final children = builder(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SheetHeader(title: title, subtitle: subtitle),
              const SizedBox(height: AppSpacing.lg),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: children.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (_, index) => children[index],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // Layout
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final identity = _vm.identity;
        final teacher = _vm.teacher;
        final insights = _vm.insights;
        final pendingCount = insights.pendingTasksCount;

        return Scaffold(
          drawer: TeacherDrawer(
            teacher: teacher,
            semester: _vm.currentSemester,
            version: identity.version,
            showSignOut: widget.onSignOut != null,
            badges: {
              TeacherMenuItem.attendance: insights.pendingAttendance.length,
              TeacherMenuItem.grades: insights.pendingGrades.length,
            },
            onSelected: _onMenuSelected,
          ),
          appBar: AppBar(
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Abrir menu',
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
            title: Text(identity.name),
            actions: [
              IconButton(
                tooltip: 'Notificações',
                onPressed: _showPendingTasks,
                icon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
              if (widget.onProfileTap != null)
                IconButton(
                  tooltip: 'Perfil do professor',
                  onPressed: widget.onProfileTap,
                  style: IconButton.styleFrom(shape: const CircleBorder()),
                  icon: AppAvatar(
                    initials: teacher.initials,
                    tone: AppTone.accent,
                    size: 32,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final padding = AppSpacing.pagePadding(constraints.maxWidth);

                return RefreshIndicator(
                  onRefresh: _vm.refreshInsights,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      padding,
                      AppSpacing.md,
                      padding,
                      AppSpacing.xxl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppSpacing.maxContentWidth,
                        ),
                        child: _buildContent(context),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  List<OnboardingStepData> _onboardingSteps() {
    final done = _vm.completedSteps;
    final firstClass = _vm.classesViewModel.classes.firstOrNull;
    return [
      OnboardingStepData(
        title: 'Cadastre uma turma',
        description: 'Disciplina, dias e horário das aulas.',
        done: done.contains(OnboardingStep.createClass),
        onTap: _openClasses,
      ),
      OnboardingStepData(
        title: 'Adicione os estudantes',
        description: 'Nome, matrícula e e-mail de cada um.',
        done: done.contains(OnboardingStep.addStudents),
        onTap: firstClass == null ? null : _openClasses,
      ),
      OnboardingStepData(
        title: 'Faça a primeira chamada',
        description: 'Todos começam presentes. Marque só as faltas.',
        done: done.contains(OnboardingStep.takeAttendance),
        onTap: firstClass == null
            ? null
            : () => _onMenuSelected(TeacherMenuItem.attendance),
      ),
      OnboardingStepData(
        title: 'Cadastre uma avaliação',
        description: 'Defina a escala e o peso para lançar notas.',
        done: done.contains(OnboardingStep.addAssessment),
        onTap: firstClass == null
            ? null
            : () => _onMenuSelected(TeacherMenuItem.grades),
      ),
    ];
  }

  Widget _buildContent(BuildContext context) {
    final insights = _vm.insights;
    final loading = _vm.isLoadingInsights;
    final next = _vm.nextClass;
    final attendance = insights.overallAttendanceRate;
    final average = insights.averageGrade;
    const sectionGap = SizedBox(height: AppSpacing.xxxl);

    final greeting = DashboardGreeting(
      greeting: _vm.greeting,
      firstName: _vm.teacherFirstName,
      dateLabel: _vm.formattedToday,
      semester: _vm.currentSemester,
      todayClassesCount: _vm.todayClassesCount,
    );

    final onboarding = OnboardingCard(
      steps: _onboardingSteps(),
      isLoadingSamples: _vm.isLoadingSamples,
      onLoadSamples: _vm.canLoadSampleData ? _vm.loadSampleData : null,
    );

    // Primeiro acesso: só o guia de configuração, sem indicadores vazios.
    if (!_vm.hasClasses) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          greeting,
          const SizedBox(height: AppSpacing.xl),
          if (_vm.isLoadingClasses || loading)
            const _LoadingCard()
          else
            onboarding,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        greeting,
        const SizedBox(height: AppSpacing.xl),

        if (_vm.showOnboarding) ...[onboarding, sectionGap],

        // Próxima aula
        if (next != null) ...[
          NextClassCard(
            academicClass: next,
            label: next.nextClassLabel(_vm.now),
            onTap: _openClasses,
            onAttendanceTap: () => _openAttendance(next),
            onGradesTap: () => _openGrades(next),
          ),
          sectionGap,
        ],

        // Atalhos
        const SectionHeader(title: 'Acesso rápido'),
        QuickAccessGrid(
          items: [
            QuickAccessItem(
              label: 'Turmas',
              icon: Icons.groups_outlined,
              onTap: () => _onMenuSelected(TeacherMenuItem.classes),
            ),
            QuickAccessItem(
              label: 'Chamada',
              icon: Icons.fact_check_outlined,
              tone: AppTone.success,
              badge: insights.pendingAttendance.length,
              onTap: () => _onMenuSelected(TeacherMenuItem.attendance),
            ),
            QuickAccessItem(
              label: 'Notas',
              icon: Icons.grade_outlined,
              tone: AppTone.warning,
              badge: insights.pendingGrades.length,
              onTap: () => _onMenuSelected(TeacherMenuItem.grades),
            ),
            QuickAccessItem(
              label: 'Horários',
              icon: Icons.calendar_month_outlined,
              tone: AppTone.info,
              onTap: () => _onMenuSelected(TeacherMenuItem.timetable),
            ),
          ],
        ),
        sectionGap,

        // Pendências
        SectionHeader(
          title: 'Pendências',
          subtitle: 'Chamadas e notas que ainda faltam registrar',
          actionLabel: insights.pendingTasksCount > 3 ? 'Ver todas' : null,
          onActionPressed: _showPendingTasks,
        ),
        if (loading)
          const _LoadingCard()
        else
          PendingTasksCard(
            insights: insights,
            now: _vm.now,
            maxItems: 3,
            onAttendanceTap: _openAttendance,
            onGradesTap: _openGrades,
          ),
        sectionGap,

        // Agenda do dia
        SectionHeader(
          title: 'Agenda de hoje',
          actionLabel: 'Ver semana',
          onActionPressed: _openTimetable,
        ),
        TodayAgendaCard(
          classes: _vm.todayClasses,
          pendingAttendance: insights.pendingAttendance,
          recordedToday: insights.recordedToday,
          onClassTap: _openAttendance,
        ),
        sectionGap,

        // Indicadores
        SectionHeader(
          title: 'Indicadores do semestre',
          subtitle: 'Calculados a partir das chamadas e notas lançadas',
        ),
        KpiGrid(
          items: [
            KpiData(
              label: 'Turmas',
              value: '${_vm.totalClassesCount}',
              caption: 'Semestre ${_vm.currentSemester}',
              icon: Icons.groups_outlined,
              onTap: _openClasses,
            ),
            KpiData(
              label: 'Estudantes',
              value: '${_vm.totalStudentsCount}',
              caption: 'Em todas as turmas',
              icon: Icons.people_alt_outlined,
              tone: AppTone.info,
            ),
            KpiData(
              label: 'Frequência média',
              value: attendance == null ? '—' : formatPercent(attendance),
              caption: 'Mínimo ${kMinimumAttendance.round()}%',
              icon: Icons.how_to_reg_outlined,
              tone: attendance == null
                  ? AppTone.neutral
                  : attendanceTone(attendance),
            ),
            KpiData(
              label: 'Média geral',
              value: average == null ? '—' : formatGrade(average),
              caption: 'Mínimo ${formatGrade(kMinimumGrade)}',
              icon: Icons.school_outlined,
              tone: average == null ? AppTone.neutral : gradeTone(average),
            ),
          ],
        ),
        sectionGap,

        // Estudantes em risco
        SectionHeader(
          title: 'Estudantes em risco',
          subtitle:
              'Frequência abaixo de ${kMinimumAttendance.round()}% ou média abaixo de ${formatGrade(kMinimumGrade)}',
          actionLabel: insights.atRiskStudents.length > 4 ? 'Ver todos' : null,
          onActionPressed: _showAllAtRisk,
        ),
        if (loading)
          const _LoadingCard()
        else
          AtRiskStudentsCard(
            students: insights.atRiskStudents,
            maxItems: 4,
            onStudentTap: _openStudent,
          ),
        sectionGap,

        // Frequência por turma
        const SectionHeader(
          title: 'Frequência por turma',
          subtitle: 'Média das chamadas registradas no semestre',
        ),
        if (loading)
          const _LoadingCard()
        else
          AttendanceOverviewCard(
            summaries: insights.classAttendance,
            onClassTap: _openAttendance,
          ),
        sectionGap,

        // Próximas avaliações
        const SectionHeader(title: 'Próximas avaliações'),
        if (loading)
          const _LoadingCard()
        else
          UpcomingAssessmentsCard(
            assessments: insights.upcomingAssessments.take(3).toList(),
            now: _vm.now,
            onTap: _openGrades,
          ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: SizedBox(
        height: 48,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      ),
    );
  }
}
