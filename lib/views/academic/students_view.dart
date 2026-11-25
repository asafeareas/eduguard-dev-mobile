import 'package:flutter/material.dart';

import '../../models/academic/student.dart';
import '../../models/academic/student_performance.dart';
import '../../services/academic_data_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/academic_format.dart';
import '../../viewmodels/academic/students_view_model.dart';
import '../../viewmodels/attendance/attendance_view_model.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_bottom_sheet.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_search_field.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/loading_state_view.dart';
import '../../widgets/page_header.dart';
import '../../widgets/status_badge.dart';
import '../attendance/attendance_view.dart';
import 'student_detail_view.dart';

/// Estudantes de uma turma, com frequência e média de cada um.
class StudentsView extends StatefulWidget {
  const StudentsView({super.key, required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  State<StudentsView> createState() => _StudentsViewState();
}

class _StudentsViewState extends State<StudentsView> {
  final TextEditingController _searchController = TextEditingController();
  bool _onlyAtRisk = false;

  StudentsViewModel get _vm => widget.viewModel;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAttendance() async {
    final scope = context.getInheritedWidgetOfExactType<AcademicScope>()?.scope;
    if (scope == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AttendanceView(
          viewModel: AttendanceViewModel(
            academicClass: _vm.academicClass,
            students: _vm.students,
            repository: scope.attendance,
          ),
        ),
      ),
    );
    await _vm.refreshPerformance();
  }

  void _openDetail(Student student) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentDetailView(
          student: student,
          academicClass: _vm.academicClass,
          viewModel: _vm,
          onEdit: () => _editStudent(student),
          onDelete: () => _removeStudent(student),
        ),
      ),
    );
  }

  Future<void> _addStudent() async {
    final result = await _showStudentForm();
    if (result == null || !mounted) return;
    await _vm.addStudent(
      name: result.name,
      registration: result.registration,
      email: result.email,
    );
    if (!mounted) return;
    showAppSnackBar(
      context,
      '${result.name} adicionado(a) à turma.',
      tone: AppTone.success,
    );
  }

  Future<void> _editStudent(Student student) async {
    final result = await _showStudentForm(initial: student);
    if (result == null || !mounted) return;
    await _vm.updateStudent(
      student.copyWith(
        name: result.name,
        registration: result.registration,
        email: result.email,
      ),
    );
    if (!mounted) return;
    showAppSnackBar(context, 'Dados de ${result.name} atualizados.');
  }

  Future<void> _removeStudent(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover da turma?'),
        content: Text(
          '${student.name} deixa de aparecer nas próximas chamadas e no '
          'lançamento de notas desta turma.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _vm.removeStudent(student.id);
    if (!mounted) return;
    showAppSnackBar(
      context,
      '${student.name} removido(a) da turma.',
      actionLabel: 'Desfazer',
      onAction: () => _vm.restoreStudent(student),
    );
  }

  Future<({String name, String registration, String email})?> _showStudentForm({
    Student? initial,
  }) {
    return showAppBottomSheet<
      ({String name, String registration, String email})
    >(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StudentFormSheet(
        initial: initial,
        isRegistrationTaken: (value) => _vm.students.any(
          (s) =>
              s.id != initial?.id &&
              s.registration.trim().toLowerCase() == value.trim().toLowerCase(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        if (_vm.isLoading) {
          return Scaffold(
            appBar: AppBar(title: const Text('Estudantes')),
            body: const LoadingStateView(message: 'Carregando estudantes...'),
          );
        }

        final totalCount = _vm.totalStudentsCount;
        final atRiskCount = _vm.atRiskCount;
        final showRiskFilter = _vm.hasPerformance && atRiskCount > 0;
        final onlyAtRisk = _onlyAtRisk && showRiskFilter;
        final students = onlyAtRisk
            ? _vm.students
                  .where(
                    (s) =>
                        _vm.performanceOf(s.id).standing ==
                        AcademicStanding.atRisk,
                  )
                  .toList()
            : _vm.students;
        final hasScope =
            context.getInheritedWidgetOfExactType<AcademicScope>() != null;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Estudantes'),
            actions: [
              if (totalCount > 0 && hasScope)
                IconButton(
                  icon: const Icon(Icons.fact_check_outlined),
                  tooltip: 'Fazer chamada',
                  onPressed: _openAttendance,
                ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
          floatingActionButton: totalCount == 0
              ? null
              : FloatingActionButton.extended(
                  onPressed: _addStudent,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Adicionar estudante'),
                ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: _vm.academicClass.name,
                subtitle: '${_vm.academicClass.code} • $totalCount estudantes',
              ),
              if (totalCount > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.md,
                  ),
                  child: AppSearchField(
                    controller: _searchController,
                    hintText: 'Buscar por nome, matrícula ou e-mail',
                    onChanged: _vm.updateSearchQuery,
                    onClear: _vm.clearSearch,
                  ),
                ),
              if (showRiskFilter)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.md,
                  ),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: !onlyAtRisk,
                        onSelected: (_) => setState(() => _onlyAtRisk = false),
                      ),
                      ChoiceChip(
                        label: Text('Em risco ($atRiskCount)'),
                        selected: onlyAtRisk,
                        onSelected: (_) => setState(() => _onlyAtRisk = true),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: totalCount == 0
                    ? EmptyStateView(
                        icon: Icons.group_add_outlined,
                        title: 'Nenhum estudante nesta turma',
                        message: 'Adicione os estudantes para fazer chamadas e lançar notas.',
                        actionLabel: 'Adicionar primeiro estudante',
                        onActionPressed: _addStudent,
                      )
                    : students.isEmpty
                    ? EmptyStateView(
                        icon: Icons.search_off_rounded,
                        title: 'Nenhum estudante encontrado',
                        message:
                            'Nenhum nome, matrícula ou e-mail contém "${_vm.searchQuery}".',
                        actionLabel: 'Limpar busca',
                        actionIcon: Icons.close_rounded,
                        onActionPressed: () {
                          _searchController.clear();
                          _vm.clearSearch();
                        },
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          96,
                        ),
                        itemCount: students.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final student = students[index];
                          return _StudentTile(
                            student: student,
                            performance: _vm.hasPerformance
                                ? _vm.performanceOf(student.id)
                                : null,
                            onTap: () => _openDetail(student),
                            onEdit: () => _editStudent(student),
                            onDelete: () => _removeStudent(student),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StudentTile extends StatelessWidget {
  const _StudentTile({
    required this.student,
    required this.performance,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Student student;
  final StudentPerformance? performance;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = performance;
    final atRisk = p?.standing == AcademicStanding.atRisk;

    return AppCard(
      onTap: onTap,
      borderColor: atRisk
          ? AppColors.danger.withValues(alpha: 0.35)
          : AppColors.border,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          AppAvatar(
            initials: student.initials,
            tone: atRisk ? AppTone.danger : AppTone.neutral,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.name,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Matrícula ${student.registration}',
                  style: textTheme.bodySmall,
                ),
                if (p != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusBadge(
                        label: p.attendanceRate == null
                            ? 'Freq. —'
                            : 'Freq. ${formatPercent(p.attendanceRate!)}',
                        tone: p.hasLowAttendance
                            ? AppTone.danger
                            : AppTone.neutral,
                      ),
                      StatusBadge(
                        label: p.average == null
                            ? 'Média —'
                            : 'Média ${formatGrade(p.average!)}',
                        tone: p.hasLowGrade ? AppTone.danger : AppTone.neutral,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Mais opções',
            icon: const Icon(
              Icons.more_vert,
              size: AppSizes.iconMd,
              color: AppColors.textTertiary,
            ),
            onSelected: (val) {
              if (val == 'edit') onEdit();
              if (val == 'delete') onDelete();
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: AppSpacing.md),
                    Text('Editar dados'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.person_remove_outlined,
                      size: 20,
                      color: AppColors.danger,
                    ),
                    SizedBox(width: AppSpacing.md),
                    Text(
                      'Remover da turma',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Formulário de cadastro e edição de estudante.
class _StudentFormSheet extends StatefulWidget {
  const _StudentFormSheet({
    required this.initial,
    required this.isRegistrationTaken,
  });

  final Student? initial;
  final bool Function(String registration) isRegistrationTaken;

  @override
  State<_StudentFormSheet> createState() => _StudentFormSheetState();
}

class _StudentFormSheetState extends State<_StudentFormSheet> {
  static final _emailPattern = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$');

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _registration = TextEditingController(
    text: widget.initial?.registration,
  );
  late final _email = TextEditingController(text: widget.initial?.email);

  @override
  void dispose() {
    _name.dispose();
    _registration.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop((
      name: _name.text.trim(),
      registration: _registration.text.trim(),
      email: _email.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initial != null;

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
                title: isEditing ? 'Editar estudante' : 'Novo estudante',
                subtitle: isEditing ? null : 'Ele passa a aparecer nas chamadas e no lançamento de notas.',
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                controller: _name,
                autofocus: !isEditing,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nome completo',
                  hintText: 'Ex.: Mariana Silva Souza',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o nome do estudante'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _registration,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Matrícula',
                  hintText: 'Ex.: 202610045',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Informe a matrícula';
                  }
                  if (widget.isRegistrationTaken(v)) {
                    return 'Já existe um estudante com esta matrícula';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'E-mail',
                  hintText: 'aluno@instituicao.edu.br',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Informe o e-mail';
                  if (!_emailPattern.hasMatch(v.trim())) {
                    return 'E-mail inválido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.xxl),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                ),
                child: Text(
                  isEditing ? 'Salvar alterações' : 'Adicionar estudante',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
