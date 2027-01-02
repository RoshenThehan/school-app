import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';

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
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _attendance(Map<String, dynamic> student) async {
    final a = selectedAssignment;
    if (a == null) return;
    String status = 'Present';
    final date = DateTime.now().toIso8601String().split('T').first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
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
        title: Text('Add result • ${student['studentName'] ?? student['StudentId']}'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Subject: ${a['Subject']}'),
          TextField(controller: score, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Score (0–100)')),
          TextField(controller: exam, decoration: const InputDecoration(labelText: 'Examination name')),
          TextField(controller: year, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Academic year')),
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
    try { await AppwriteService.logout(); } finally {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Teacher Portal'),
      actions: [
        IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        IconButton(tooltip: 'Sign out', onPressed: _signOut, icon: const Icon(Icons.logout_rounded)),
      ],
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : failure != null
            ? Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(failure!, textAlign: TextAlign.center),
              ))
            : assignments.isEmpty
                ? Center(child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.assignment_ind_outlined, size: 52, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 14),
                      const Text('No classes assigned yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      const Text('Please contact the school administrator to receive your class and subject assignments.', textAlign: TextAlign.center),
                    ]),
                  ))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF25212D), Color(0xFF18283B)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('TEACHER WORKSPACE', style: TextStyle(color: Color(0xFFEC82B2), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                            const SizedBox(height: 9),
                            const Text('Your classroom,\nyour impact.', style: TextStyle(color: Colors.white, fontSize: 25, height: 1.15, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 16),
                            Row(children: [
                              _summaryPill(Icons.class_outlined, '${assignments.length} classes'),
                              const SizedBox(width: 8),
                              _summaryPill(Icons.people_alt_outlined, '${visibleStudents.length} students'),
                            ]),
                          ]),
                        ),
                        const SizedBox(height: 22),
                        const Text('CLASS & SUBJECT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                        const SizedBox(height: 9),
                        DropdownButtonFormField<String>(
                          initialValue: selectedAssignmentId,
                          decoration: const InputDecoration(
                            labelText: 'Select your assigned class',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                          items: assignments.map((a) => DropdownMenuItem(
                            value: a['\$id'].toString(),
                            child: Text('${a['Class']} - ${a['Section']} • ${a['Subject']}'),
                          )).toList(),
                          onChanged: (v) => setState(() => selectedAssignmentId = v),
                        ),
                        const SizedBox(height: 22),
                        Row(children: [
                          const Expanded(child: Text('Your students', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
                            child: Text('${visibleStudents.length} students', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        if (visibleStudents.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(child: Text('No active students found in this class and section.')),
                          )
                        else
                          for (final student in visibleStudents)
                            Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFF579BFA).withValues(alpha: .15),
                                    child: const Icon(Icons.person_outline_rounded, color: Color(0xFF579BFA)),
                                  ),
                                  title: Text(student['studentName']?.toString() ?? 'Student', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text('Admission: ${student['StudentId'] ?? '-'}\nClass ${student['Class']}-${student['Section']}'),
                                  ),
                                  isThreeLine: true,
                                  trailing: PopupMenuButton<String>(
                                    tooltip: 'Student actions',
                                    icon: const Icon(Icons.more_horiz_rounded),
                                    onSelected: (v) => v == 'attendance' ? _attendance(student) : _addMark(student),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'attendance', child: Text('Mark attendance')),
                                      PopupMenuItem(value: 'result', child: Text('Enter examination result')),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
  );

  Widget _summaryPill(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(30)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: Colors.white, size: 15),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
    ]),
  );
}
