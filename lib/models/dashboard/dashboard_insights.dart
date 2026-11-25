import '../academic/academic_class.dart';
import '../academic/student.dart';
import '../academic/student_performance.dart';
import '../grades/assessment.dart';

export '../academic/student_performance.dart';

/// Frequência consolidada de uma turma, a partir das chamadas registradas.
class ClassAttendanceSummary {
  const ClassAttendanceSummary({
    required this.academicClass,
    required this.rate,
    required this.sessionsCount,
  });

  final AcademicClass academicClass;

  /// Percentual médio de presença (0 a 100), ou nulo sem chamadas.
  final double? rate;
  final int sessionsCount;
}

/// Avaliação acompanhada no painel (pendente de notas ou próxima).
class AssessmentInsight {
  const AssessmentInsight({
    required this.assessment,
    required this.academicClass,
  });

  final Assessment assessment;
  final AcademicClass academicClass;
}

/// Motivo pelo qual um estudante está em situação de risco.
enum RiskReason { lowAttendance, lowGrade, both }

/// Estudante abaixo da frequência ou da média mínimas.
class AtRiskStudent {
  const AtRiskStudent({
    required this.student,
    required this.academicClass,
    required this.performance,
  });

  final Student student;
  final AcademicClass academicClass;
  final StudentPerformance performance;

  bool get hasLowAttendance => performance.hasLowAttendance;
  bool get hasLowGrade => performance.hasLowGrade;

  RiskReason get reason => hasLowAttendance && hasLowGrade
      ? RiskReason.both
      : (hasLowAttendance ? RiskReason.lowAttendance : RiskReason.lowGrade);

  double get severity => performance.severity;
}

/// Indicadores que o professor acompanha logo após o login.
class DashboardInsights {
  const DashboardInsights({
    this.classAttendance = const [],
    this.pendingAttendance = const [],
    this.recordedToday = const {},
    this.pendingGrades = const [],
    this.upcomingAssessments = const [],
    this.atRiskStudents = const [],
    this.averageGrade,
  });

  static const empty = DashboardInsights();

  final List<ClassAttendanceSummary> classAttendance;

  /// Turmas com aula hoje e sem chamada registrada.
  final List<AcademicClass> pendingAttendance;

  /// Ids das turmas com chamada de hoje já registrada.
  final Set<String> recordedToday;

  /// Avaliações já aplicadas sem nenhuma nota lançada.
  final List<AssessmentInsight> pendingGrades;

  /// Próximas avaliações, da mais próxima para a mais distante.
  final List<AssessmentInsight> upcomingAssessments;

  /// Estudantes em risco, do mais crítico para o menos crítico.
  final List<AtRiskStudent> atRiskStudents;

  /// Média geral dos estudantes com nota lançada, em todas as turmas.
  final double? averageGrade;

  /// Frequência média entre as turmas com chamadas registradas.
  double? get overallAttendanceRate {
    final rates = classAttendance
        .map((c) => c.rate)
        .whereType<double>()
        .toList();
    if (rates.isEmpty) return null;
    return rates.reduce((a, b) => a + b) / rates.length;
  }

  int get pendingTasksCount => pendingAttendance.length + pendingGrades.length;
}
