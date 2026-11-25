import 'package:flutter/material.dart';

import '../../models/academic/academic_class.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_bottom_sheet.dart';

/// Abre o formulário de turma. Retorna a turma criada ou editada, ou nulo
/// se o professor cancelar.
Future<AcademicClass?> showClassFormSheet(
  BuildContext context, {
  AcademicClass? initial,
  required bool Function(String code) isCodeTaken,
}) {
  return showAppBottomSheet<AcademicClass>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ClassFormSheet(initial: initial, isCodeTaken: isCodeTaken),
  );
}

/// Semestre letivo atual (ex.: "2026/2").
String currentSemester([DateTime? now]) {
  final d = now ?? DateTime.now();
  return '${d.year}/${d.month <= 6 ? 1 : 2}';
}

class _ClassFormSheet extends StatefulWidget {
  const _ClassFormSheet({required this.initial, required this.isCodeTaken});

  final AcademicClass? initial;
  final bool Function(String code) isCodeTaken;

  @override
  State<_ClassFormSheet> createState() => _ClassFormSheetState();
}

class _ClassFormSheetState extends State<_ClassFormSheet> {
  static const _shifts = ['Matutino', 'Vespertino', 'Noturno', 'Integral'];

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _course = TextEditingController(text: widget.initial?.course);
  late final _code = TextEditingController(text: widget.initial?.code);
  late final _room = TextEditingController(text: widget.initial?.room);
  late String _shift = _shifts.contains(widget.initial?.shift)
      ? widget.initial!.shift
      : 'Noturno';
  late final Set<int> _weekdays = {...?widget.initial?.weekdays};
  late TimeOfDay? _start = _parseTime(widget.initial?.startTime);
  bool _showScheduleErrors = false;

  bool get _isEditing => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    _course.dispose();
    _code.dispose();
    _room.dispose();
    super.dispose();
  }

  static TimeOfDay? _parseTime(String? value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value ?? '');
    if (match == null) return null;
    return TimeOfDay(
      hour: int.parse(match.group(1)!),
      minute: int.parse(match.group(2)!),
    );
  }

  static String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Sugere um horário típico do turno quando o professor ainda não escolheu.
  TimeOfDay get _suggestedTime => switch (_shift) {
    'Matutino' => const TimeOfDay(hour: 8, minute: 0),
    'Vespertino' => const TimeOfDay(hour: 14, minute: 0),
    'Integral' => const TimeOfDay(hour: 8, minute: 0),
    _ => const TimeOfDay(hour: 19, minute: 0),
  };

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _start ?? _suggestedTime,
      helpText: 'Horário de início da aula',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _start = picked);
  }

  void _submit() {
    setState(() => _showScheduleErrors = true);
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _weekdays.isEmpty || _start == null) return;

    final days = _weekdays.toList()..sort();
    final room = _room.text.trim();
    final base =
        widget.initial ??
        AcademicClass(
          id: 'turma-${DateTime.now().millisecondsSinceEpoch}',
          name: '',
          course: '',
          code: '',
          studentsCount: 0,
          semester: currentSemester(),
          shift: _shift,
          room: '',
        );

    Navigator.of(context).pop(
      base.copyWith(
        name: _name.text.trim(),
        course: _course.text.trim(),
        code: _code.text.trim().toUpperCase(),
        shift: _shift,
        room: room.isEmpty ? 'Sala a definir' : room,
        weekdays: days,
        startTime: _formatTime(_start!),
      ),
    );
  }

  String? _required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dayError = _showScheduleErrors && _weekdays.isEmpty;
    final timeError = _showScheduleErrors && _start == null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetHeader(
                title: _isEditing ? 'Editar turma' : 'Nova turma',
                subtitle: _isEditing
                    ? 'As alterações valem para as próximas aulas.'
                    : 'O horário define sua agenda e as chamadas do dia.',
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Disciplina',
                  hintText: 'Ex.: Programação Orientada a Objetos',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                validator: (v) => _required(v, 'Informe o nome da disciplina'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _course,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Curso',
                  hintText: 'Ex.: Ciência da Computação',
                  prefixIcon: Icon(Icons.school_outlined),
                ),
                validator: (v) => _required(v, 'Informe o curso'),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _code,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Código',
                        hintText: 'Ex.: CC-202',
                      ),
                      validator: (v) {
                        final empty = _required(v, 'Informe o código');
                        if (empty != null) return empty;
                        if (widget.isCodeTaken(v!)) return 'Código já usado';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _shift,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(labelText: 'Turno'),
                      items: [
                        for (final s in _shifts)
                          DropdownMenuItem(value: s, child: Text(s)),
                      ],
                      onChanged: (v) => setState(() => _shift = v ?? _shift),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _room,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Sala ou laboratório (opcional)',
                  hintText: 'Ex.: Sala 204 - Bloco A',
                  prefixIcon: Icon(Icons.meeting_room_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Dias de aula
              Text('Dias de aula', style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (var day = 1; day <= 6; day++)
                    FilterChip(
                      label: Text(AcademicClass.weekdayShortNames[day - 1]),
                      selected: _weekdays.contains(day),
                      onSelected: (selected) => setState(() {
                        selected ? _weekdays.add(day) : _weekdays.remove(day);
                      }),
                    ),
                ],
              ),
              if (dayError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    'Selecione ao menos um dia',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              // Horário
              OutlinedButton.icon(
                onPressed: _pickTime,
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  side: BorderSide(
                    color: timeError
                        ? AppColors.danger.withValues(alpha: 0.7)
                        : AppColors.borderStrong,
                  ),
                ),
                icon: const Icon(Icons.schedule_rounded, size: AppSizes.iconMd),
                label: Text(
                  _start == null
                      ? 'Definir horário de início'
                      : 'Início às ${_formatTime(_start!)}',
                ),
              ),
              if (timeError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    'Defina o horário de início',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.xxl),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                ),
                child: Text(_isEditing ? 'Salvar alterações' : 'Criar turma'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
