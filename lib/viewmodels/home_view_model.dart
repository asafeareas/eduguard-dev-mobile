import 'package:flutter/foundation.dart';

import '../models/academic/academic_class.dart';
import '../models/academic/academic_module.dart';
import '../models/app_identity.dart';
import '../models/dashboard/dashboard_insights.dart';
import '../models/teacher/teacher_profile.dart';
import '../services/attendance_repository.dart';
import '../services/classes_repository.dart';
import '../services/grades_repository.dart';
import '../services/performance_service.dart';
import '../services/students_repository.dart';
import 'academic/classes_view_model.dart';

/// Etapas do primeiro uso, exibidas enquanto o professor configura o app.
enum OnboardingStep { createClass, addStudents, takeAttendance, addAssessment }

/// Estado do Painel do Docente: turmas, agenda do dia e indicadores
/// acadêmicos (frequência, notas pendentes e estudantes em risco).
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    this.identity = AppIdentity.current,
    this._teacher = TeacherProfile.defaultTeacher,
    ClassesViewModel? classesViewModel,
    ClassesRepository? classesRepository,
    AttendanceRepository? attendanceRepository,
    GradesRepository? gradesRepository,
    StudentsRepository? studentsRepository,
    Future<void> Function()? sampleDataLoader,
    DateTime Function()? clock,
  }) : classesViewModel =
           classesViewModel ?? ClassesViewModel(repository: classesRepository),
       _attendance = attendanceRepository ?? AttendanceRepository(),
       _grades = gradesRepository ?? GradesRepository(),
       _students = studentsRepository ?? StudentsRepository(),
       _sampleDataLoader = sampleDataLoader,
       _clock = clock ?? DateTime.now {
    this.classesViewModel.addListener(_onClassesChanged);
    refreshInsights();
  }

  final AppIdentity identity;
  final ClassesViewModel classesViewModel;
  final AttendanceRepository _attendance;
  final GradesRepository _grades;
  final StudentsRepository _students;
  final Future<void> Function()? _sampleDataLoader;
  final DateTime Function() _clock;

  AttendanceRepository get attendanceRepository => _attendance;
  GradesRepository get gradesRepository => _grades;
  StudentsRepository get studentsRepository => _students;

  PerformanceService get performanceService => PerformanceService(
    students: _students,
    attendance: _attendance,
    grades: _grades,
  );

  TeacherProfile _teacher;
  TeacherProfile get teacher => _teacher;

  DashboardInsights _insights = DashboardInsights.empty;
  DashboardInsights get insights => _insights;

  bool _isLoadingInsights = true;
  bool get isLoadingInsights => _isLoadingInsights;

  bool _isLoadingSamples = false;
  bool get isLoadingSamples => _isLoadingSamples;

  /// Etapas de configuração já concluídas pelo professor.
  Set<OnboardingStep> _completedSteps = const {};
  Set<OnboardingStep> get completedSteps => _completedSteps;

  bool _isDisposed = false;
  int _generation = 0;

  DateTime get now => _clock();

  /// Atualiza o perfil exibido (ex.: nome alterado no perfil).
  void updateTeacher(TeacherProfile teacher) {
    if (teacher.id == _teacher.id &&
        teacher.name == _teacher.name &&
        teacher.email == _teacher.email) {
      return;
    }
    _teacher = teacher;
    notifyListeners();
  }

  void _onClassesChanged() {
    notifyListeners();
    // Recalcula os indicadores quando as turmas mudam (carga inicial,
    // cadastro, edição ou exclusão).
    if (classesViewModel.status != ClassesStatus.loading) refreshInsights();
  }

  List<AcademicModule> get upcomingModules => AcademicModule.values;

  /// Turmas do professor. A busca da tela de turmas não afeta o painel.
  List<AcademicClass> get _allClasses => classesViewModel.classes;

  bool get hasClasses => _allClasses.isNotEmpty;

  bool get isLoadingClasses =>
      classesViewModel.status == ClassesStatus.loading ||
      classesViewModel.status == ClassesStatus.initial;

  /// Mostra o guia de primeiros passos até o professor concluir a
  /// configuração básica (turma, estudantes, chamada e avaliação).
  bool get showOnboarding =>
      !isLoadingClasses &&
      !_isLoadingInsights &&
      _completedSteps.length < OnboardingStep.values.length;

  bool get canLoadSampleData => _sampleDataLoader != null && !hasClasses;

  int get totalClassesCount => classesViewModel.totalClassesCount;

  int get totalStudentsCount => classesViewModel.totalStudentsCount;

  /// Turmas com aula hoje, em ordem de horário.
  List<AcademicClass> get todayClasses {
    final today = now;
    return _allClasses.where((c) => c.meetsOn(today)).toList()
      ..sort((a, b) => (a.startMinutes ?? 0).compareTo(b.startMinutes ?? 0));
  }

  int get todayClassesCount => todayClasses.length;

  /// Próxima aula do professor (a em andamento conta como próxima).
  AcademicClass? get nextClass {
    AcademicClass? best;
    DateTime? bestTime;
    for (final item in _allClasses) {
      final time = item.nextOccurrence(now);
      if (time == null) continue;
      if (bestTime == null || time.isBefore(bestTime)) {
        best = item;
        bestTime = time;
      }
    }
    return best;
  }

  /// Saudação de acordo com o horário do dispositivo.
  String get greeting {
    final hour = now.hour;
    if (hour < 12) return 'Bom dia';
    if (hour < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  /// Primeiro nome do professor, sem títulos como "Prof.".
  String get teacherFirstName {
    final parts = _teacher.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty && !p.endsWith('.'))
        .toList();
    return parts.isEmpty ? _teacher.name : parts.first;
  }

  /// Semestre letivo vigente (ex.: "2026/2").
  String get currentSemester {
    final classes = _allClasses;
    if (classes.isNotEmpty) return classes.first.semester;
    return '${now.year}/${now.month <= 6 ? 1 : 2}';
  }

  /// Data por extenso (ex.: "Quarta-feira, 25 de novembro").
  String get formattedToday {
    const weekdays = [
      'Segunda-feira',
      'Terça-feira',
      'Quarta-feira',
      'Quinta-feira',
      'Sexta-feira',
      'Sábado',
      'Domingo',
    ];
    const months = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    final d = now;
    return '${weekdays[d.weekday - 1]}, ${d.day} de ${months[d.month - 1]}';
  }

  /// Carrega turmas, estudantes, chamadas e notas de demonstração.
  Future<void> loadSampleData() async {
    final loader = _sampleDataLoader;
    if (loader == null || _isLoadingSamples) return;
    _isLoadingSamples = true;
    notifyListeners();
    try {
      await loader();
      await classesViewModel.loadClasses();
    } finally {
      _isLoadingSamples = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  /// Recalcula os indicadores do painel a partir dos repositórios.
  Future<void> refreshInsights() async {
    final generation = ++_generation;
    final classes = List<AcademicClass>.of(_allClasses);

    try {
      final result = await _computeInsights(classes);
      if (_isDisposed || generation != _generation) return;
      _insights = result.insights;
      _completedSteps = result.steps;
    } catch (_) {
      if (_isDisposed || generation != _generation) return;
      _insights = DashboardInsights.empty;
    }
    _isLoadingInsights = false;
    notifyListeners();
  }

  Future<({DashboardInsights insights, Set<OnboardingStep> steps})>
  _computeInsights(List<AcademicClass> classes) async {
    final today = DateTime(now.year, now.month, now.day);
    final classAttendance = <ClassAttendanceSummary>[];
    final pendingAttendance = <AcademicClass>[];
    final recordedToday = <String>{};
    final pendingGrades = <AssessmentInsight>[];
    final upcoming = <AssessmentInsight>[];
    final atRisk = <AtRiskStudent>[];
    final averages = <double>[];
    final steps = <OnboardingStep>{
      if (classes.isNotEmpty) OnboardingStep.createClass,
    };

    for (final item in classes) {
      // Frequência da turma
      final sessions = await _attendance.getSessionsForClass(item.id);
      final withStudents = sessions.where((s) => s.totalStudents > 0);
      final rate = withStudents.isEmpty
          ? null
          : withStudents.map((s) => s.attendanceRate).reduce((a, b) => a + b) /
                withStudents.length;
      classAttendance.add(
        ClassAttendanceSummary(
          academicClass: item,
          rate: rate,
          sessionsCount: sessions.length,
        ),
      );
      if (sessions.isNotEmpty) steps.add(OnboardingStep.takeAttendance);
      // A chamada só fica pendente depois que a aula começa.
      final started = (item.startMinutes ?? 0) <= now.hour * 60 + now.minute;
      final recorded = sessions.any((s) => _sameDay(s.date, today));
      if (recorded) recordedToday.add(item.id);
      if (item.meetsOn(today) && started && !recorded) {
        pendingAttendance.add(item);
      }

      // Avaliações
      final assessments = await _grades.getAssessmentsForClass(item.id);
      if (assessments.isNotEmpty) steps.add(OnboardingStep.addAssessment);
      final classGrades = await _grades.getGradesForClass(item.id);
      final graded = classGrades.map((g) => g.assessmentId).toSet();
      for (final assessment in assessments) {
        final insight = AssessmentInsight(
          assessment: assessment,
          academicClass: item,
        );
        if (assessment.date.isAfter(today)) {
          upcoming.add(insight);
        } else if (!graded.contains(assessment.id)) {
          pendingGrades.add(insight);
        }
      }

      // Estudantes e desempenho
      final students = await _students.getStudentsForClass(item.id);
      if (students.isNotEmpty) steps.add(OnboardingStep.addStudents);
      final performance = StudentPerformance.compute(
        studentIds: students.map((s) => s.id),
        sessions: sessions,
        assessments: assessments,
        grades: classGrades,
      );
      for (final student in students) {
        final p = performance[student.id]!;
        if (p.average != null) averages.add(p.average!);
        if (p.standing == AcademicStanding.atRisk) {
          atRisk.add(
            AtRiskStudent(
              student: student,
              academicClass: item,
              performance: p,
            ),
          );
        }
      }
    }

    upcoming.sort((a, b) => a.assessment.date.compareTo(b.assessment.date));
    pendingGrades.sort(
      (a, b) => a.assessment.date.compareTo(b.assessment.date),
    );
    atRisk.sort((a, b) => b.severity.compareTo(a.severity));

    return (
      insights: DashboardInsights(
        classAttendance: classAttendance,
        pendingAttendance: pendingAttendance,
        recordedToday: recordedToday,
        pendingGrades: pendingGrades,
        upcomingAssessments: upcoming,
        atRiskStudents: atRisk,
        averageGrade: averages.isEmpty
            ? null
            : averages.reduce((a, b) => a + b) / averages.length,
      ),
      steps: steps,
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void dispose() {
    _isDisposed = true;
    classesViewModel.removeListener(_onClassesChanged);
    classesViewModel.dispose();
    super.dispose();
  }
}
