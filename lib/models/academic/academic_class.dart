/// Turma (disciplina) ministrada pelo professor.
///
/// O horário é estruturado em dias da semana ([weekdays], 1 = segunda a
/// 7 = domingo, como em [DateTime.weekday]) e horário de início
/// ([startTime], "HH:mm"). A partir dele são calculadas a próxima aula, a
/// agenda do dia e as chamadas pendentes.
class AcademicClass {
  const AcademicClass({
    required this.id,
    required this.name,
    required this.course,
    required this.code,
    required this.studentsCount,
    required this.semester,
    required this.shift,
    required this.room,
    this.weekdays = const [],
    this.startTime,
    this.nextClass = '',
  });

  final String id;
  final String name;
  final String course;
  final String code;
  final int studentsCount;
  final String semester;
  final String shift;
  final String room;

  /// Dias de aula (1 = segunda ... 7 = domingo), em ordem crescente.
  final List<int> weekdays;

  /// Horário de início no formato "HH:mm".
  final String? startTime;

  /// Texto livre de versões anteriores; usado apenas sem [weekdays].
  final String nextClass;

  /// Duração considerada para saber se uma aula ainda está em andamento.
  static const Duration lessonDuration = Duration(minutes: 100);

  static const List<String> weekdayShortNames = [
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  static const List<String> weekdayNames = [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
    'Sábado',
    'Domingo',
  ];

  bool get hasSchedule => weekdays.isNotEmpty;

  /// Minutos desde a meia-noite do horário de início (ou nulo).
  int? get startMinutes {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(startTime ?? '');
    if (match == null) return null;
    return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
  }

  /// Indica se há aula desta turma no dia de [date].
  bool meetsOn(DateTime date) => weekdays.contains(date.weekday);

  /// Data e hora da próxima aula. Uma aula em andamento ainda conta como
  /// a próxima até terminar.
  DateTime? nextOccurrence(DateTime now) {
    if (!hasSchedule) return null;
    final minutes = startMinutes ?? 0;
    for (var offset = 0; offset <= 7; offset++) {
      final day = DateTime(now.year, now.month, now.day + offset);
      if (!meetsOn(day)) continue;
      final start = day.add(Duration(minutes: minutes));
      if (start.add(lessonDuration).isAfter(now)) return start;
    }
    return null;
  }

  /// Resumo do horário (ex.: "Seg e Qua • 19:00").
  String get scheduleLabel {
    if (!hasSchedule) return 'Horário a definir';
    final days = weekdays.map((d) => weekdayShortNames[d - 1]).toList();
    final joined = days.length == 1
        ? days.first
        : '${days.sublist(0, days.length - 1).join(', ')} e ${days.last}';
    return startTime == null ? joined : '$joined • $startTime';
  }

  /// Próxima aula em linguagem natural (ex.: "Hoje às 19:00").
  String nextClassLabel(DateTime now) {
    final next = nextOccurrence(now);
    if (next == null) {
      return hasSchedule || nextClass.isEmpty ? 'Horário a definir' : nextClass;
    }
    final today = DateTime(now.year, now.month, now.day);
    final days = DateTime(
      next.year,
      next.month,
      next.day,
    ).difference(today).inDays;
    final time = startTime == null ? '' : ' às $startTime';
    if (days == 0) {
      return next.isAfter(now) ? 'Hoje$time' : 'Em andamento';
    }
    if (days == 1) return 'Amanhã$time';
    return '${weekdayNames[next.weekday - 1]}$time';
  }

  AcademicClass copyWith({
    String? id,
    String? name,
    String? course,
    String? code,
    int? studentsCount,
    String? semester,
    String? shift,
    String? room,
    List<int>? weekdays,
    String? startTime,
    String? nextClass,
  }) {
    return AcademicClass(
      id: id ?? this.id,
      name: name ?? this.name,
      course: course ?? this.course,
      code: code ?? this.code,
      studentsCount: studentsCount ?? this.studentsCount,
      semester: semester ?? this.semester,
      shift: shift ?? this.shift,
      room: room ?? this.room,
      weekdays: weekdays ?? this.weekdays,
      startTime: startTime ?? this.startTime,
      nextClass: nextClass ?? this.nextClass,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'course': course,
    'code': code,
    'studentsCount': studentsCount,
    'semester': semester,
    'shift': shift,
    'room': room,
    'weekdays': weekdays,
    'startTime': ?startTime,
    'nextClass': nextClass,
  };

  factory AcademicClass.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    var weekdays = (json['weekdays'] as List<dynamic>?)
        ?.map((d) => d as int)
        .toList();
    var startTime = json['startTime'] as String?;

    // Turmas de exemplo salvas antes do horário estruturado recebem o
    // horário padrão do exemplo correspondente.
    if (weekdays == null) {
      for (final sample in sampleClasses) {
        if (sample.id == id) {
          weekdays = sample.weekdays;
          startTime ??= sample.startTime;
        }
      }
    }

    return AcademicClass(
      id: id,
      name: json['name'] as String,
      course: json['course'] as String,
      code: json['code'] as String,
      studentsCount: json['studentsCount'] as int,
      semester: json['semester'] as String,
      shift: json['shift'] as String,
      room: json['room'] as String,
      weekdays: weekdays ?? const [],
      startTime: startTime,
      nextClass: json['nextClass'] as String? ?? '',
    );
  }

  /// Turmas de exemplo, usadas na demonstração do app.
  static const List<AcademicClass> sampleClasses = [
    AcademicClass(
      id: 'turma-01',
      name: 'Engenharia de Software II',
      course: 'Ciência da Computação',
      code: 'CC-401',
      studentsCount: 38,
      semester: '2026/2',
      shift: 'Noturno',
      room: 'Laboratório 04 - Bloco C',
      weekdays: [1, 3],
      startTime: '19:00',
    ),
    AcademicClass(
      id: 'turma-02',
      name: 'Desenvolvimento Mobile com Flutter',
      course: 'Sistemas de Informação',
      code: 'SI-305',
      studentsCount: 42,
      semester: '2026/2',
      shift: 'Noturno',
      room: 'Laboratório Maker',
      weekdays: [2, 4],
      startTime: '20:50',
    ),
    AcademicClass(
      id: 'turma-03',
      name: 'Algoritmos e Estrutura de Dados',
      course: 'Engenharia de Software',
      code: 'ES-102',
      studentsCount: 35,
      semester: '2026/2',
      shift: 'Matutino',
      room: 'Sala 204 - Bloco A',
      weekdays: [3, 5],
      startTime: '08:00',
    ),
    AcademicClass(
      id: 'turma-04',
      name: 'Banco de Dados Relacional',
      course: 'Análise e Des. de Sistemas',
      code: 'ADS-201',
      studentsCount: 29,
      semester: '2026/2',
      shift: 'Vespertino',
      room: 'Laboratório 02 - Bloco B',
      weekdays: [5],
      startTime: '14:00',
    ),
  ];
}
