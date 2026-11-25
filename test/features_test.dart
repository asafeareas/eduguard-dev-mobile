import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eduguard/models/academic/academic_class.dart';
import 'package:eduguard/models/academic/student.dart';
import 'package:eduguard/models/academic/student_performance.dart';
import 'package:eduguard/models/attendance/attendance_record.dart';
import 'package:eduguard/models/attendance/attendance_session.dart';
import 'package:eduguard/models/grades/assessment.dart';
import 'package:eduguard/models/grades/grade_record.dart';
import 'package:eduguard/services/attendance_repository.dart';
import 'package:eduguard/services/grades_repository.dart';
import 'package:eduguard/services/students_repository.dart';
import 'package:eduguard/viewmodels/academic/classes_view_model.dart';
import 'package:eduguard/viewmodels/attendance/attendance_view_model.dart';
import 'package:eduguard/viewmodels/grades/grades_view_model.dart';
import 'package:eduguard/views/auth/login_view.dart';

import 'support/fake_auth_repository.dart';

const _class = AcademicClass(
  id: 'turma-x',
  name: 'Turma X',
  course: 'Curso',
  code: 'X-01',
  studentsCount: 2,
  semester: '2026/2',
  shift: 'Noturno',
  room: 'Sala 1',
  weekdays: [1, 3],
  startTime: '19:00',
);

Student _student(String id, String name) => Student(
  id: id,
  classId: _class.id,
  name: name,
  registration: id,
  email: '$id@escola.edu.br',
  attendance: 100,
  averageGrade: 0,
);

void main() {
  group('StudentPerformance', () {
    test('calcula frequência, faltas e média ponderada dos registros', () {
      AttendanceSession session(int day, bool present) => AttendanceSession(
        id: 's$day',
        classId: _class.id,
        date: DateTime(2026, 11, day),
        updatedAt: DateTime(2026, 11, day),
        records: [
          AttendanceRecord(studentId: 'a', studentName: 'A', isPresent: present),
        ],
      );
      final p1 = Assessment(
        id: 'p1',
        classId: _class.id,
        title: 'P1',
        type: AssessmentType.exam,
        maxScore: 10,
        weight: 2,
        date: DateTime(2026, 11, 1),
      );
      final t1 = Assessment(
        id: 't1',
        classId: _class.id,
        title: 'T1',
        type: AssessmentType.assignment,
        maxScore: 5,
        weight: 1,
        date: DateTime(2026, 11, 2),
      );
      GradeRecord grade(String assessmentId, double score) => GradeRecord(
        studentId: 'a',
        studentName: 'A',
        classId: _class.id,
        assessmentId: assessmentId,
        score: score,
        updatedAt: DateTime(2026, 11, 3),
      );

      final result = StudentPerformance.compute(
        studentIds: ['a', 'b'],
        sessions: [
          session(2, true),
          session(4, false),
          session(9, true),
          session(11, false),
        ],
        assessments: [p1, t1],
        grades: [grade('p1', 5), grade('t1', 5)],
      );

      final a = result['a']!;
      expect(a.sessionsCount, 4);
      expect(a.absences, 2);
      expect(a.attendanceRate, 50);
      expect(a.absenceDates.first, DateTime(2026, 11, 11));
      // (5/10*10*2 + 5/5*10*1) / 3 = (10 + 10) / 3
      expect(a.average, closeTo(6.67, 0.01));
      expect(a.hasLowAttendance, isTrue);
      expect(a.standing, AcademicStanding.atRisk);

      // Estudante sem registros não é marcado em risco.
      expect(result['b']!.standing, AcademicStanding.noData);
    });
  });

  group('Chamada com estudantes cadastrados', () {
    test('usa a lista da turma e não permite data futura', () async {
      final students = StudentsRepository(populateSamples: false);
      await students.saveStudent(_student('b', 'Bruno'));
      await students.saveStudent(_student('a', 'Ana'));

      final vm = AttendanceViewModel(
        academicClass: _class,
        repository: AttendanceRepository(populateSamples: false),
        studentsRepository: students,
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(vm.allStudents.map((s) => s.name), ['Ana', 'Bruno']);
      expect(vm.isToday, isTrue);
      expect(vm.canGoToNextDay, isFalse);

      await vm.loadForDate(DateTime.now().add(const Duration(days: 3)));
      expect(vm.isToday, isTrue);

      expect(vm.hasUnsavedChanges, isFalse);
      vm.setStudentPresence('a', false);
      expect(vm.hasUnsavedChanges, isTrue);
      await vm.saveAttendance();
      expect(vm.hasUnsavedChanges, isFalse);
    });
  });

  group('Avaliações', () {
    Future<GradesViewModel> setUpVm(GradesRepository repo) async {
      await repo.saveAssessment(
        Assessment(
          id: 'p1',
          classId: _class.id,
          title: 'Prova 1',
          type: AssessmentType.exam,
          maxScore: 10,
          weight: 1,
          date: DateTime(2026, 11, 1),
        ),
      );
      final vm = GradesViewModel(
        academicClass: _class,
        students: [_student('a', 'Ana')],
        repository: repo,
      );
      await Future<void>.delayed(Duration.zero);
      vm.setScoreInput('a', '8');
      await vm.saveGrades();
      return vm;
    }

    test('não reduz a escala abaixo de uma nota lançada', () async {
      final repo = GradesRepository(populateSamples: false);
      final vm = await setUpVm(repo);

      final error = await vm.updateAssessment(
        vm.selectedAssessment!.copyWith(maxScore: 5),
      );
      expect(error, isNotNull);

      final ok = await vm.updateAssessment(
        vm.selectedAssessment!.copyWith(title: 'P1 revisada', weight: 3),
      );
      expect(ok, isNull);
      expect(vm.selectedAssessment!.title, 'P1 revisada');
    });

    test('excluir avaliação remove as notas lançadas nela', () async {
      final repo = GradesRepository(populateSamples: false);
      final vm = await setUpVm(repo);

      expect(await vm.deleteAssessment('p1'), isTrue);
      expect(vm.assessments, isEmpty);
      expect(await repo.getGradesForClass(_class.id), isEmpty);
    });
  });

  group('Turmas', () {
    test('desfaz exclusão e impede código repetido', () {
      final vm = ClassesViewModel(initialClasses: [_class]);
      expect(vm.isCodeTaken('x-01'), isTrue);
      expect(vm.isCodeTaken('x-01', exceptId: _class.id), isFalse);

      final index = vm.removeClass(_class.id);
      expect(vm.classes, isEmpty);
      vm.restoreClass(_class, index);
      expect(vm.classes.single.id, _class.id);
    });
  });

  group('Recuperação de senha', () {
    testWidgets('envia link pelo "Esqueci minha senha"', (tester) async {
      final auth = FakeAuthRepository();
      await tester.pumpWidget(
        MaterialApp(home: LoginView(authRepository: auth)),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'E-mail'),
        'ana@escola.edu.br',
      );
      await tester.tap(find.text('Esqueci minha senha'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Enviar link de redefinição'));
      await tester.pumpAndSettle();

      expect(auth.passwordResets, ['ana@escola.edu.br']);
      expect(find.text('Confira seu e-mail'), findsOneWidget);
    });
  });
}
