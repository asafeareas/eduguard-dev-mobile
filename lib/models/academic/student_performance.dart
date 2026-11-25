import '../attendance/attendance_session.dart';
import '../grades/assessment.dart';
import '../grades/grade_record.dart';

/// Frequência mínima exigida para aprovação (em %).
const double kMinimumAttendance = 75;

/// Média mínima para aprovação (escala 0 a 10).
const double kMinimumGrade = 6;

/// Situação acadêmica do estudante na turma.
enum AcademicStanding { noData, regular, atRisk }

/// Nota de um estudante em uma avaliação.
class AssessmentScore {
  const AssessmentScore({required this.assessment, required this.score});

  final Assessment assessment;

  /// Nota lançada, ou nulo quando ainda não lançada.
  final double? score;

  /// Nota convertida para a escala 0 a 10.
  double? get normalized =>
      score == null ? null : score! / assessment.maxScore * 10;
}

/// Desempenho calculado a partir das chamadas e notas registradas.
class StudentPerformance {
  const StudentPerformance({
    required this.studentId,
    required this.sessionsCount,
    required this.presences,
    required this.average,
    required this.scores,
    this.absenceDates = const [],
  });

  final String studentId;

  /// Chamadas em que o estudante constava na lista.
  final int sessionsCount;
  final int presences;

  /// Média ponderada (0 a 10) das avaliações com nota lançada.
  final double? average;

  /// Todas as avaliações da turma, com a nota do estudante quando houver.
  final List<AssessmentScore> scores;

  /// Datas das faltas, da mais recente para a mais antiga.
  final List<DateTime> absenceDates;

  static const empty = StudentPerformance(
    studentId: '',
    sessionsCount: 0,
    presences: 0,
    average: null,
    scores: [],
  );

  int get absences => sessionsCount - presences;

  /// Percentual de presença (0 a 100), ou nulo sem chamadas.
  double? get attendanceRate =>
      sessionsCount == 0 ? null : presences / sessionsCount * 100;

  bool get hasLowAttendance =>
      attendanceRate != null && attendanceRate! < kMinimumAttendance;

  bool get hasLowGrade => average != null && average! < kMinimumGrade;

  AcademicStanding get standing {
    if (attendanceRate == null && average == null) {
      return AcademicStanding.noData;
    }
    return hasLowAttendance || hasLowGrade
        ? AcademicStanding.atRisk
        : AcademicStanding.regular;
  }

  /// Quanto maior, mais urgente (usado para ordenar listas de risco).
  double get severity =>
      (hasLowAttendance ? (kMinimumAttendance - attendanceRate!) / 10 : 0) +
      (hasLowGrade ? kMinimumGrade - average! : 0);

  /// Calcula o desempenho de cada estudante de uma turma.
  static Map<String, StudentPerformance> compute({
    required Iterable<String> studentIds,
    required List<AttendanceSession> sessions,
    required List<Assessment> assessments,
    required List<GradeRecord> grades,
  }) {
    final scoresByAssessment = <String, Map<String, double>>{};
    for (final g in grades) {
      scoresByAssessment.putIfAbsent(g.assessmentId, () => {})[g.studentId] =
          g.score;
    }
    final orderedSessions = List.of(sessions)
      ..sort((a, b) => b.date.compareTo(a.date));
    final orderedAssessments = List.of(assessments)
      ..sort((a, b) => a.date.compareTo(b.date));

    final result = <String, StudentPerformance>{};
    for (final id in studentIds) {
      var count = 0;
      var present = 0;
      final absences = <DateTime>[];
      for (final session in orderedSessions) {
        final record = session.recordForStudent(id);
        if (record == null) continue;
        count++;
        if (record.isPresent) {
          present++;
        } else {
          absences.add(session.date);
        }
      }

      var weighted = 0.0;
      var totalWeight = 0.0;
      final scores = <AssessmentScore>[];
      for (final a in orderedAssessments) {
        final score = scoresByAssessment[a.id]?[id];
        scores.add(AssessmentScore(assessment: a, score: score));
        if (score == null) continue;
        weighted += score / a.maxScore * 10 * a.weight;
        totalWeight += a.weight;
      }

      result[id] = StudentPerformance(
        studentId: id,
        sessionsCount: count,
        presences: present,
        average: totalWeight == 0 ? null : weighted / totalWeight,
        scores: scores,
        absenceDates: absences,
      );
    }
    return result;
  }
}
