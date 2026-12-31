import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';
import 'theme/school_theme.dart';
import 'widgets/school_widgets.dart';

class TeacherDashboardPage extends StatefulWidget {
  const TeacherDashboardPage({super.key});

  @override
  State<TeacherDashboardPage> createState() => _TeacherDashboardPageState();
}

class _TeacherDashboardPageState extends State<TeacherDashboardPage> {
  bool loading = true;
  String? failure;
  List<Map<String, dynamic>> assignments = [];
  List<Map<String, dynamic>> students = [];
  String? selectedAssignmentId;

  Map<String, dynamic>? get selectedAssignment {
    for (final a in assignments) {
      if (a['\$id'] == selectedAssignmentId) return a;
    }
    return assignments.isEmpty ? null : assignments.first;
  }

  List<Map<String, dynamic>> get visibleStudents {
    final a = selectedAssignment;
    if (a == null) return [];
    return students.where((s) => s['Class'].toString() == a['Class'].toString() &&
      s['Section'].toString() == a['Section'].toString()).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _rows(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  Future<void> _load() async {
    setState(() { loading = true; failure = null; });
    try {
      final result = await Future.wait([
        AppwriteService.teacherRequest(action: 'teacher.assignments.list'),
        AppwriteService.teacherRequest(action: 'teacher.students.list'),
      ]);
      assignments = _rows(result[0]['rows']);
      students = _rows(result[1]['rows']);
      if (selectedAssignmentId == null || !assignments.any((a) => a['\$id'] == selectedAssignmentId)) {
        selectedAssignmentId = assignments.isEmpty ? null : assignments.first['\$id'].toString();
      }
    } catch (e) {
      failure = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _message(String message) {
    if (mounted) showMessage(context, message);
  }

  Future<void> _attendance(Map<String, dynamic> student) async {
    final a = selectedAssignment;
    if (a == null) return;
    String status = 'Present';
    final date = DateTime.now().toIso8601String().split('T').first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        icon: const Icon(Icons.fact_check_outlined, color: SchoolColors.gold),
        title: Text('Attendance • ${student['studentName'] ?? student['StudentId']}'),
        content: DropdownButtonFormField<String>(
          initialValue: status,
          decoration: const InputDecoration(labelText: 'Attendance status'),
          items: const ['Present','Absent','Late','Leave'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (v) => setDialogState(() => status = v ?? 'Present'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
        ],
      )),
    );
    if (ok != true) return;
    try {
      await AppwriteService.teacherRequest(action: 'teacher.attendance.mark', data: {
        'StudentId': student['StudentId'],
        'AttendanceDate': DateTime.parse(date).toUtc().toIso8601String(),
        'Status': status,
        'Class': a['Class'],
        'Section': a['Section'],
      });
      _message('Attendance saved.');
    } catch (e) { _message(e.toString().replaceFirst('Exception: ', '')); }
  }

  Future<void> _addMark(Map<String, dynamic> student) async {
    final a = selectedAssignment;
    if (a == null) return;
    final score = TextEditingController();
    final exam = TextEditingController();
    final year = TextEditingController(text: DateTime.now().year.toString());
    String term = '1st Term';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        icon: const Icon(Icons.edit_note_rounded, color: SchoolColors.gold),
        title: Text('Add result • ${student['studentName'] ?? student['StudentId']}'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SchoolTag('Subject: ${a['Subject']}', color: SchoolColors.navy),
          ),
          const SizedBox(height: 14),
          TextField(controller: score, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Score (0–100)', prefixIcon: Icon(Icons.percent_rounded))),
          const SizedBox(height: 12),
          TextField(controller: exam, decoration: const InputDecoration(labelText: 'Examination name', prefixIcon: Icon(Icons.assignment_outlined))),
          const SizedBox(height: 12),
          TextField(controller: year, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Academic year', prefixIcon: Icon(Icons.calendar_today_outlined))),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(initialValue: term, decoration: const InputDecoration(labelText: 'Term'),
            items: const ['1st Term','2nd Term','3rd Term'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setDialogState(() => term = v ?? '1st Term')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save result')),
        ],
      )),
    );
    if (ok != true) { score.dispose(); exam.dispose(); year.dispose(); return; }
    try {
      await AppwriteService.teacherRequest(action: 'teacher.marks.create', data: {
        'StudentId': student['StudentId'],
        'Subject': a['Subject'],
        'Score': int.tryParse(score.text.trim()),
        'ExamName': exam.text.trim(),
        'AcademicYear': int.tryParse(year.text.trim()),
        'Term': term,
        'Class': a['Class'],
        'Section': a['Section'],
      });
      _message('Result saved as unpublished. An administrator can review and publish it.');
    } catch (e) { _message(e.toString().replaceFirst('Exception: ', '')); }
    finally { score.dispose(); exam.dispose(); year.dispose(); }
  }

  Future<void> _signOut() async {
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to access the teacher portal.',
      confirmLabel: 'Sign out',
      icon: Icons.logout_rounded,
    );
    if (!ok) return;
    try { await AppwriteService.logout(); } finally {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const SchoolCrest(size: 34),
            const SizedBox(width: 10),
            const Expanded(child: Text('Teacher Portal')),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
          IconButton(tooltip: 'Sign out', onPressed: _signOut, icon: const Icon(Icons.logout_rounded)),
        ],
      ),
      body: loading
          ? const LoadingState(message: 'Loading your classes…')
          : failure != null
              ? ErrorState(message: failure!, onRetry: _load)
              : assignments.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: EmptyState(
                          icon: Icons.co_present_rounded,
                          title: 'No classes assigned',
                          message: 'No active classes have been assigned to your account. '
                              'Please contact the administrator.',
                          action: OutlinedButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Refresh'),
                          ),
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 14, SchoolSpace.page, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: selectedAssignmentId,
                                decoration: const InputDecoration(
                                  labelText: 'Assigned class and subject',
                                  prefixIcon: Icon(Icons.class_rounded),
                                ),
                                items: assignments.map((a) => DropdownMenuItem(
                                  value: a['\$id'].toString(),
                                  child: Text('${a['Class']} - ${a['Section']} • ${a['Subject']}'),
                                )).toList(),
                                onChanged: (v) => setState(() => selectedAssignmentId = v),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: StatCard(
                                      label: 'Students in class',
                                      value: '${visibleStudents.length}',
                                      icon: Icons.groups_rounded,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: StatCard(
                                      label: 'Your assignments',
                                      value: '${assignments.length}',
                                      icon: Icons.assignment_rounded,
                                      tint: SchoolColors.navy,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SectionHeader('Student list'),
                            ],
                          ),
                        ),
                        Expanded(
                          child: visibleStudents.isEmpty
                              ? SingleChildScrollView(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  child: EmptyState(
                                    icon: Icons.people_outline_rounded,
                                    title: 'No students here yet',
                                    message: 'No active students found in this class and section.',
                                  ),
                                )
                              : RefreshIndicator(
                                  onRefresh: _load,
                                  child: ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 0, SchoolSpace.page, 24),
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    itemCount: visibleStudents.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      final student = visibleStudents[index];
                                      final name = student['studentName']?.toString() ?? 'Student';
                                      return SchoolCard(
                                        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                                        child: Row(
                                          children: [
                                            InitialsAvatar(name),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(name, style: SchoolText.subtitle),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Admission: ${student['StudentId'] ?? '-'}  •  ${student['Class']}-${student['Section']}',
                                                    style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              tooltip: 'Student actions',
                                              icon: const Icon(Icons.more_horiz_rounded),
                                              onSelected: (v) => v == 'attendance' ? _attendance(student) : _addMark(student),
                                              itemBuilder: (_) => const [
                                                PopupMenuItem(
                                                  value: 'attendance',
                                                  height: 44,
                                                  child: _MenuItemRow(icon: Icons.fact_check_outlined, label: 'Mark attendance'),
                                                ),
                                                PopupMenuItem(
                                                  value: 'result',
                                                  height: 44,
                                                  child: _MenuItemRow(icon: Icons.edit_note_rounded, label: 'Enter examination result'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                        ),
                      ],
                    ),
    );
  }
}

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: SchoolColors.gold),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }
}
