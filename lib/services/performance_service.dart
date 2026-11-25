import '../models/academic/academic_class.dart';
import '../models/academic/student.dart';
import '../models/academic/student_performance.dart';
import 'attendance_repository.dart';
import 'grades_repository.dart';
import 'students_repository.dart';

/// Estudantes de uma turma com o desempenho calculado de cada um.
class ClassPerformance {
  const ClassPerformance({required this.students, required this.byStudent});

  final List<Student> students;
  final Map<String, StudentPerformance> byStudent;

  StudentPerformance of(String studentId) =>
      byStudent[studentId] ?? StudentPerformance.empty;
}

/// Calcula frequência e médias a partir das chamadas e notas registradas.
class PerformanceService {
  const PerformanceService({
    required this.students,
    required this.attendance,
    required this.grades,
  });

  final StudentsRepository students;
  final AttendanceRepository attendance;
  final GradesRepository grades;

  Future<ClassPerformance> forClass(
    AcademicClass academicClass, {
    List<Student>? studentList,
  }) async {
    final list =
        studentList ?? await students.getStudentsForClass(academicClass.id);
    final sessions = await attendance.getSessionsForClass(academicClass.id);
    final assessments = await grades.getAssessmentsForClass(academicClass.id);
    final classGrades = await grades.getGradesForClass(academicClass.id);

    return ClassPerformance(
      students: list,
      byStudent: StudentPerformance.compute(
        studentIds: list.map((s) => s.id),
        sessions: sessions,
        assessments: assessments,
        grades: classGrades,
      ),
    );
  }
}
