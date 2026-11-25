import 'package:flutter/material.dart';

import '../../models/academic/academic_class.dart';
import '../../services/academic_data_scope.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/academic/classes_view_model.dart';
import '../../viewmodels/academic/students_view_model.dart';
import '../../viewmodels/attendance/attendance_view_model.dart';
import '../../viewmodels/grades/grades_view_model.dart';
import '../../widgets/app_search_field.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/class_card.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/loading_state_view.dart';
import '../../widgets/status_badge.dart';
import '../attendance/attendance_view.dart';
import '../grades/grades_view.dart';
import 'class_form_sheet.dart';
import 'students_view.dart';

/// Turmas do professor: consulta, cadastro, edição e exclusão.
class ClassesView extends StatefulWidget {
  const ClassesView({super.key, required this.viewModel});

  final ClassesViewModel viewModel;

  @override
  State<ClassesView> createState() => _ClassesViewState();
}

class _ClassesViewState extends State<ClassesView> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoadingSamples = false;

  ClassesViewModel get _vm => widget.viewModel;

  /// Nulo fora de um professor autenticado (ex.: testes isolados).
  AcademicDataScope? get _scope =>
      context.getInheritedWidgetOfExactType<AcademicScope>()?.scope;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createClass() async {
    final created = await showClassFormSheet(
      context,
      isCodeTaken: (code) => _vm.isCodeTaken(code),
    );
    if (created == null || !mounted) return;
    _vm.addClass(created);
    showAppSnackBar(
      context,
      'Turma ${created.code} criada. Agora adicione os estudantes.',
      tone: AppTone.success,
      actionLabel: 'Adicionar',
      onAction: () => _openStudents(created),
    );
  }

  Future<void> _editClass(AcademicClass item) async {
    final updated = await showClassFormSheet(
      context,
      initial: item,
      isCodeTaken: (code) => _vm.isCodeTaken(code, exceptId: item.id),
    );
    if (updated == null || !mounted) return;
    _vm.updateClass(updated);
    showAppSnackBar(context, 'Turma ${updated.code} atualizada.');
  }

  Future<void> _deleteClass(AcademicClass item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir turma?'),
        content: Text(
          '${item.code} • ${item.name} sai da sua lista. As chamadas e notas '
          'registradas continuam salvas e voltam se você desfizer a exclusão.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final index = _vm.removeClass(item.id);
    showAppSnackBar(
      context,
      'Turma ${item.code} excluída.',
      actionLabel: 'Desfazer',
      onAction: () => _vm.restoreClass(item, index),
    );
  }

  Future<void> _loadSamples() async {
    final scope = _scope;
    if (scope == null) return;
    setState(() => _isLoadingSamples = true);
    await scope.loadSampleData();
    await _vm.loadClasses();
    if (mounted) setState(() => _isLoadingSamples = false);
  }

  void _openStudents(AcademicClass item) {
    final scope = _scope;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentsView(
          viewModel: StudentsViewModel(
            academicClass: item,
            repository: scope?.students,
            performance: scope?.performance,
            onStudentsCountChanged: (count) {
              final current = _vm.classes.where((c) => c.id == item.id);
              if (current.isEmpty) return;
              _vm.updateClass(current.first.copyWith(studentsCount: count));
            },
          ),
        ),
      ),
    );
  }

  void _openAttendance(AcademicClass item) {
    final scope = _scope;
    if (scope == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AttendanceView(
          viewModel: AttendanceViewModel(
            academicClass: item,
            repository: scope.attendance,
            studentsRepository: scope.students,
          ),
        ),
      ),
    );
  }

  void _openGrades(AcademicClass item) {
    final scope = _scope;
    if (scope == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GradesView(
          viewModel: GradesViewModel(
            academicClass: item,
            repository: scope.grades,
            studentsRepository: scope.students,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final status = _vm.status;

        return Scaffold(
          appBar: AppBar(title: const Text('Minhas turmas')),
          floatingActionButton: status == ClassesStatus.success
              ? FloatingActionButton.extended(
                  onPressed: _createClass,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nova turma'),
                )
              : null,
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: _vm.loadClasses,
              child: _buildBody(context, status),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ClassesStatus status) {
    if (status == ClassesStatus.loading || _isLoadingSamples) {
      return const LoadingStateView(message: 'Carregando turmas...');
    }

    if (status == ClassesStatus.error) {
      return ErrorStateView(
        title: 'Não foi possível carregar suas turmas',
        message:
            _vm.errorMessage ??
            'Os dados salvos neste aparelho não puderam ser lidos.',
        retryLabel: 'Tentar novamente',
        onRetry: _vm.loadClasses,
      );
    }

    if (status == ClassesStatus.empty) {
      return EmptyStateView(
        icon: Icons.school_outlined,
        title: 'Nenhuma turma cadastrada',
        message:
            'Cadastre sua primeira turma com os dias e o horário das aulas. '
            'A partir dela você faz chamadas e lança notas.',
        actionLabel: 'Cadastrar primeira turma',
        onActionPressed: _createClass,
        secondaryActionLabel: _scope == null
            ? null
            : 'Explorar com dados de exemplo',
        onSecondaryActionPressed: _scope == null ? null : _loadSamples,
      );
    }

    final filtered = _vm.filteredClasses;
    final isSearching = _vm.searchQuery.trim().isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = AppSpacing.pagePadding(constraints.maxWidth);

        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  padding,
                  AppSpacing.sm,
                  padding,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSearchField(
                      controller: _searchController,
                      hintText: 'Buscar por disciplina, curso ou código',
                      onChanged: _vm.updateSearchQuery,
                      onClear: _vm.clearSearch,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        StatusBadge(
                          label: isSearching
                              ? '${filtered.length} de ${_vm.totalClassesCount} turmas'
                              : '${_vm.totalClassesCount} turmas',
                          icon: Icons.school_outlined,
                        ),
                        StatusBadge(
                          label: '${_vm.totalStudentsCount} estudantes',
                          icon: Icons.people_alt_outlined,
                          tone: AppTone.accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateView(
                  icon: Icons.search_off_rounded,
                  title: 'Nenhuma turma encontrada',
                  message:
                      'Nenhuma disciplina, curso ou código contém "${_vm.searchQuery}".',
                  actionLabel: 'Limpar busca',
                  actionIcon: Icons.close_rounded,
                  onActionPressed: () {
                    _searchController.clear();
                    _vm.clearSearch();
                  },
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(padding, 0, padding, 96),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return ClassCard(
                      academicClass: item,
                      onTap: () => _openStudents(item),
                      onAttendanceTap: _scope == null
                          ? null
                          : () => _openAttendance(item),
                      onGradesTap: _scope == null
                          ? null
                          : () => _openGrades(item),
                      onEditTap: () => _editClass(item),
                      onDeleteTap: () => _deleteClass(item),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
