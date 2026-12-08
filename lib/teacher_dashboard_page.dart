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
      backgroundColor: const Color(0xFF12336B),
      foregroundColor: Colors.white,
      actions: [
        IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh)),
        IconButton(tooltip: 'Sign out', onPressed: _signOut, icon: const Icon(Icons.logout)),
      ],
    ),
    body: loading ? const Center(child: CircularProgressIndicator()) : failure != null
      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(failure!, textAlign: TextAlign.center)))
      : assignments.isEmpty
        ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No active classes have been assigned to your account. Please contact the administrator.')))
        : Column(children: [
            Padding(padding: const EdgeInsets.all(16), child: DropdownButtonFormField<String>(
              initialValue: selectedAssignmentId,
              decoration: const InputDecoration(labelText: 'Assigned class and subject', border: OutlineInputBorder()),
              items: assignments.map((a) => DropdownMenuItem(
                value: a['\$id'].toString(),
                child: Text('${a['Class']} - ${a['Section']} • ${a['Subject']}'),
              )).toList(),
              onChanged: (v) => setState(() => selectedAssignmentId = v),
            )),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Students: ${visibleStudents.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
            )),
            Expanded(child: visibleStudents.isEmpty
              ? const Center(child: Text('No active students found in this class and section.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: visibleStudents.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final student = visibleStudents[index];
                    return Card(child: ListTile(
                      title: Text(student['studentName']?.toString() ?? 'Student'),
                      subtitle: Text('Admission: ${student['StudentId'] ?? '-'}  •  ${student['Class']}-${student['Section']}'),
                      isThreeLine: false,
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Student actions',
                        onSelected: (v) => v == 'attendance' ? _attendance(student) : _addMark(student),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'attendance', child: Text('Mark attendance')),
                          PopupMenuItem(value: 'result', child: Text('Enter examination result')),
                        ],
                      ),
                    ));
                  },
                )),
          ]),
  );
}
