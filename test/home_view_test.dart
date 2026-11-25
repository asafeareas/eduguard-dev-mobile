import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eduguard/models/academic/academic_class.dart';
import 'package:eduguard/models/academic/student_performance.dart';
import 'package:eduguard/services/attendance_repository.dart';
import 'package:eduguard/services/classes_repository.dart';
import 'package:eduguard/services/grades_repository.dart';
import 'package:eduguard/services/storage/key_value_store.dart';
import 'package:eduguard/services/students_repository.dart';
import 'package:eduguard/viewmodels/home_view_model.dart';
import 'package:eduguard/views/academic/classes_view.dart';
import 'package:eduguard/views/attendance/attendance_view.dart';
import 'package:eduguard/views/home/dashboard_sections.dart';
import 'package:eduguard/views/home/home_view.dart';
import 'package:eduguard/views/home/teacher_drawer.dart';

import 'support/fake_auth_repository.dart';

/// Hoje às 10h: os dados de exemplo são gerados em relação à data atual.
DateTime _todayAt10() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, 10);
}

void main() {
  group('AcademicClass (horário)', () {
    const item = AcademicClass(
      id: 'x',
      name: 'Turma',
      course: 'Curso',
      code: 'X-1',
      studentsCount: 0,
      semester: '2026/2',
      shift: 'Noturno',
      room: 'Sala 1',
      weekdays: [1, 3],
      startTime: '19:00',
    );

    test('calcula a próxima aula em linguagem natural', () {
      // Quarta-feira, 25/11/2026
      expect(item.nextClassLabel(DateTime(2026, 11, 25, 10)), 'Hoje às 19:00');
      expect(
        item.nextClassLabel(DateTime(2026, 11, 25, 19, 30)),
        'Em andamento',
      );
      expect(
        item.nextClassLabel(DateTime(2026, 11, 25, 22)),
        'Segunda às 19:00',
      );
      expect(item.nextClassLabel(DateTime(2026, 11, 29, 10)), 'Amanhã às 19:00');
      expect(item.scheduleLabel, 'Seg e Qua • 19:00');
    });

    test('turmas antigas sem horário recebem o horário do exemplo', () {
      final json = AcademicClass.sampleClasses.first.toJson()
        ..remove('weekdays')
        ..remove('startTime');
      final restored = AcademicClass.fromJson(json);
      expect(restored.weekdays, AcademicClass.sampleClasses.first.weekdays);
      expect(restored.startTime, AcademicClass.sampleClasses.first.startTime);
    });
  });

  group('HomeViewModel (indicadores do painel)', () {
    test('calcula agenda, pendências, avaliações e estudantes em risco', () async {
      final now = _todayAt10();
      final vm = HomeViewModel(clock: _todayAt10);
      await vm.refreshInsights();
      final insights = vm.insights;

      final expectedToday = AcademicClass.sampleClasses
          .where((c) => c.meetsOn(now))
          .map((c) => c.code)
          .toSet();
      expect(vm.todayClasses.map((c) => c.code).toSet(), expectedToday);

      // Só aulas que já começaram (antes das 10h) ficam pendentes.
      final expectedPending = AcademicClass.sampleClasses
          .where((c) => c.meetsOn(now) && c.startMinutes! <= 600)
          .map((c) => c.code)
          .toSet();
      expect(
        insights.pendingAttendance.map((c) => c.code).toSet(),
        expectedPending,
      );

      // O "Trabalho Prático" (aplicado há 3 dias) não tem notas lançadas.
      expect(insights.pendingGrades, hasLength(4));
      expect(insights.upcomingAssessments, hasLength(4));

      expect(insights.overallAttendanceRate, isNotNull);
      expect(insights.averageGrade, isNotNull);

      // Risco calculado a partir das chamadas e notas, não de campos fixos.
      expect(insights.atRiskStudents, isNotEmpty);
      expect(
        insights.atRiskStudents.every(
          (r) => r.performance.standing == AcademicStanding.atRisk,
        ),
        isTrue,
      );
      expect(vm.showOnboarding, isFalse);
      vm.dispose();
    });

    test('conta nova sem dados mostra o guia e carrega exemplos', () async {
      final store = InMemoryKeyValueStore();
      final classes = ClassesRepository(store: store, populateSamples: false);
      final students = StudentsRepository(store: store, populateSamples: false);
      final attendance = AttendanceRepository(
        store: store,
        populateSamples: false,
      );
      final grades = GradesRepository(store: store, populateSamples: false);
      final vm = HomeViewModel(
        classesRepository: classes,
        studentsRepository: students,
        attendanceRepository: attendance,
        gradesRepository: grades,
        sampleDataLoader: () async {
          await classes.loadSamples();
          await students.loadSamples();
          await attendance.loadSamples();
          await grades.loadSamples();
        },
        clock: _todayAt10,
      );
      await Future<void>.delayed(Duration.zero);
      await vm.refreshInsights();

      expect(vm.hasClasses, isFalse);
      expect(vm.showOnboarding, isTrue);
      expect(vm.completedSteps, isEmpty);
      expect(vm.canLoadSampleData, isTrue);

      await vm.loadSampleData();
      await vm.refreshInsights();

      expect(vm.totalClassesCount, AcademicClass.sampleClasses.length);
      expect(vm.completedSteps, OnboardingStep.values.toSet());
      expect(vm.showOnboarding, isFalse);
      vm.dispose();
    });

    test('saudação e data por extenso', () {
      final vm = HomeViewModel(clock: () => DateTime(2026, 11, 25, 10));
      expect(vm.greeting, 'Bom dia');
      expect(vm.formattedToday, 'Quarta-feira, 25 de novembro');
      expect(vm.teacherFirstName, 'Carlos');
      vm.dispose();
    });
  });

  group('HomeView (Painel do Docente)', () {
    testWidgets('exibe saudação, próxima aula, atalhos e indicadores', (
      tester,
    ) async {
      final viewModel = HomeViewModel(clock: _todayAt10);

      await tester.pumpWidget(MaterialApp(home: HomeView(viewModel: viewModel)));
      await tester.pumpAndSettle();

      expect(find.text('Bom dia, Carlos'), findsOneWidget);
      expect(find.byType(NextClassCard), findsOneWidget);

      final quickAccess = find.byType(QuickAccessGrid);
      expect(quickAccess, findsOneWidget);
      for (final label in ['Turmas', 'Chamada', 'Notas', 'Horários']) {
        expect(
          find.descendant(of: quickAccess, matching: find.text(label)),
          findsOneWidget,
        );
      }

      await tester.scrollUntilVisible(find.byType(KpiGrid), 300);
      expect(find.text('Frequência média'), findsOneWidget);
      expect(find.text('Média geral'), findsOneWidget);
      expect(find.byType(PendingTasksCard), findsOneWidget);
    });

    testWidgets('conta nova vê o guia de primeiros passos', (tester) async {
      await tester.pumpWidget(
        buildSignedInApp(store: InMemoryKeyValueStore(), populateSamples: false),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingCard), findsOneWidget);
      expect(find.text('Cadastre uma turma'), findsOneWidget);
      expect(find.text('Explorar com dados de exemplo'), findsOneWidget);
      expect(find.byType(KpiGrid), findsNothing);

      await tester.tap(find.text('Explorar com dados de exemplo'));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingCard), findsNothing);
      expect(find.byType(NextClassCard), findsOneWidget);
    });

    testWidgets('menu lateral lista as áreas acadêmicas', (tester) async {
      await tester.pumpWidget(buildSignedInApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Abrir menu'));
      await tester.pumpAndSettle();

      final drawer = find.byType(TeacherDrawer);
      expect(drawer, findsOneWidget);
      Finder inDrawer(String text) =>
          find.descendant(of: drawer, matching: find.text(text));
      final drawerScroll = find.descendant(
        of: drawer,
        matching: find.byType(Scrollable),
      );
      for (final item in TeacherMenuItem.values) {
        await tester.scrollUntilVisible(
          inDrawer(item.label),
          80,
          scrollable: drawerScroll,
        );
        expect(inDrawer(item.label), findsOneWidget);
      }
      // Volta ao topo do menu antes de tocar.
      await tester.drag(drawerScroll, const Offset(0, 1000));
      await tester.pumpAndSettle();

      await tester.tap(inDrawer(TeacherMenuItem.classes.label));
      await tester.pumpAndSettle();

      expect(find.byType(ClassesView), findsOneWidget);
      expect(find.text('Minhas turmas'), findsOneWidget);
    });

    testWidgets('atalho "Turmas" abre a tela de turmas', (tester) async {
      await tester.pumpWidget(buildSignedInApp());
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(QuickAccessGrid),
          matching: find.text('Turmas'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ClassesView), findsOneWidget);
    });

    testWidgets('"Fazer chamada" na próxima aula abre a chamada', (
      tester,
    ) async {
      await tester.pumpWidget(buildSignedInApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fazer chamada'));
      await tester.pumpAndSettle();

      expect(find.byType(AttendanceView), findsOneWidget);
    });

    testWidgets('renderiza sem overflow em múltiplos formatos de tela', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final size in const [
        Size(320, 480),
        Size(412, 915),
        Size(1024, 768),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(buildSignedInApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Percorre o painel inteiro.
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
