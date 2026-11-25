import 'dart:convert';

import '../models/academic/academic_class.dart';
import '../models/attendance/attendance_record.dart';
import '../models/attendance/attendance_session.dart';
import '../viewmodels/academic/students_view_model.dart';
import 'storage/key_value_store.dart';

/// Repositório de Frequência.
///
/// Armazena chamadas e previne duplicações na mesma data. Com um [KeyValueStore]
/// (escopado ao professor), persiste os dados localmente entre sessões; sem ele,
/// mantém tudo apenas em memória (útil em testes).
class AttendanceRepository {
  AttendanceRepository({
    bool populateSamples = true,
    KeyValueStore? store,
    this.storageKey = 'attendance',
  }) : _store = store {
    if (store == null) {
      if (populateSamples) _populateDefaultSamples();
      _ready = Future.value();
    } else {
      _ready = _restore(populateSamples);
    }
  }

  final KeyValueStore? _store;
  final String storageKey;
  late final Future<void> _ready;

  /// Cache em memória: session.id -> AttendanceSession
  final Map<String, AttendanceSession> _sessions = {};

  /// Salva ou atualiza uma sessão de chamada.
  /// Previne duplicidade: se já existir chamada para a mesma turma e data, ela é atualizada.
  Future<void> saveSession(AttendanceSession session) async {
    await _ready;
    final normalizedDate = AttendanceSession.normalizeDate(session.date);
    final key = AttendanceSession.generateId(session.classId, normalizedDate);

    final cleanSession = session.copyWith(
      id: key,
      date: normalizedDate,
      updatedAt: DateTime.now(),
    );

    _sessions[key] = cleanSession;
    await _persist();
  }

  /// Recupera a chamada de uma turma em uma data específica
  Future<AttendanceSession?> getSession(String classId, DateTime date) async {
    await _ready;
    final key = AttendanceSession.generateId(classId, date);
    return _sessions[key];
  }

  /// Retorna todas as chamadas salvas de uma turma específica, ordenadas da mais recente para a mais antiga
  Future<List<AttendanceSession>> getSessionsForClass(String classId) async {
    await _ready;
    final list = _sessions.values.where((s) => s.classId == classId).toList();

    list.sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(list);
  }

  /// Remove uma sessão de chamada
  Future<bool> deleteSession(String classId, DateTime date) async {
    await _ready;
    final key = AttendanceSession.generateId(classId, date);
    final removed = _sessions.remove(key);
    if (removed != null) await _persist();
    return removed != null;
  }

  /// Limpa todos os registros (útil para testes unitários)
  void clear() {
    _sessions.clear();
    _store?.delete(storageKey);
  }

  Future<void> _restore(bool populateSamples) async {
    final raw = await _store!.read(storageKey);
    if (raw != null) {
      for (final item in jsonDecode(raw) as List<dynamic>) {
        final session = AttendanceSession.fromJson(
          item as Map<String, dynamic>,
        );
        _sessions[session.id] = session;
      }
      return;
    }
    // Primeiro acesso do professor: cria uma cópia própria dos exemplos.
    if (populateSamples) {
      _populateDefaultSamples();
      await _persist();
    }
  }

  Future<void> _persist() async {
    await _store?.write(
      storageKey,
      jsonEncode(_sessions.values.map((s) => s.toJson()).toList()),
    );
  }

  /// Adiciona as chamadas de exemplo (demonstração) e persiste.
  Future<void> loadSamples() async {
    await _ready;
    _populateDefaultSamples();
    await _persist();
  }

  static const _sampleTopics = [
    'Apresentação da disciplina e plano de ensino',
    'Conceitos fundamentais',
    'Exercícios em sala',
    'Estudo de caso',
    'Atividade prática em laboratório',
    'Revisão para a avaliação',
  ];

  /// Gera chamadas das últimas cinco semanas, nos dias de aula de cada turma,
  /// até ontem. A chamada de hoje fica pendente para o professor registrar.
  void _populateDefaultSamples() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final classes = AcademicClass.sampleClasses;

    for (var c = 0; c < classes.length; c++) {
      final ac = classes[c];
      final students = SampleStudents.forClass(ac.id);
      if (students.isEmpty) continue;

      var k = 0;
      for (var offset = 35; offset >= 1; offset--) {
        final day = DateTime(today.year, today.month, today.day - offset);
        if (!ac.meetsOn(day)) continue;

        final records = <AttendanceRecord>[];
        for (var i = 0; i < students.length; i++) {
          // Alguns estudantes faltam com frequência, para o painel de risco.
          final frequentAbsent = i % 9 == 4;
          final roll = (i * 37 + k * 53 + c * 11) % 100;
          final isPresent = roll >= (frequentAbsent ? 40 : 7);
          records.add(
            AttendanceRecord(
              studentId: students[i].id,
              studentName: students[i].name,
              isPresent: isPresent,
              observation: !isPresent && roll % 5 == 0
                  ? 'Atestado médico'
                  : null,
            ),
          );
        }

        final session = AttendanceSession(
          id: AttendanceSession.generateId(ac.id, day),
          classId: ac.id,
          date: day,
          records: records,
          updatedAt: day.add(const Duration(hours: 22)),
          topic: _sampleTopics[k % _sampleTopics.length],
        );
        _sessions[session.id] = session;
        k++;
      }
    }
  }
}
