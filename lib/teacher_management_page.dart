import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';

class TeacherManagementPage extends StatefulWidget {
  const TeacherManagementPage({super.key});

  @override
  State<TeacherManagementPage> createState() => _TeacherManagementPageState();
}

class _TeacherManagementPageState extends State<TeacherManagementPage> {
  bool loading = true;
  String? failure;
  List<Map<String, dynamic>> teachers = [];
  List<Map<String, dynamic>> assignments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { loading = true; failure = null; });
    try {
      final results = await Future.wait([
        AppwriteService.adminRequest(action: 'teachers.list'),
        AppwriteService.adminRequest(action: 'assignments.list'),
      ]);
      teachers = _rows(results[0]['rows']);
      assignments = _rows(results[1]['rows']);
    } catch (e) {
      failure = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> _rows(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  void _message(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createTeacher() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    final className = TextEditingController();
    final section = TextEditingController();
    final subject = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create teacher account'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Teacher full name')),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address')),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Temporary password (8+ characters)')),
            const Divider(height: 24),
            const Align(alignment: Alignment.centerLeft, child: Text('Initial class assignment', style: TextStyle(fontWeight: FontWeight.bold))),
            TextField(controller: className, decoration: const InputDecoration(labelText: 'Class / Grade (e.g. 6)')),
            TextField(controller: section, decoration: const InputDecoration(labelText: 'Section (e.g. A)')),
            TextField(controller: subject, decoration: const InputDecoration(labelText: 'Subject')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Create account')),
        ],
      ),
    );
    if (ok != true) {
      for (final c in [name,email,password,className,section,subject]) { c.dispose(); }
      return;
    }
    try {
      if ([name,email,password,className,section,subject].any((c) => c.text.trim().isEmpty)) {
        _message('Complete all fields to create the teacher and first assignment.');
        return;
      }
      await AppwriteService.adminRequest(action: 'teachers.create', data: {
        'Name': name.text.trim(),
        'Email': email.text.trim().toLowerCase(),
        'Password': password.text,
        'Assignments': [{
          'Class': className.text.trim(),
          'Section': section.text.trim(),
          'Subject': subject.text.trim(),
        }],
      });
      _message('Teacher account created. Share the email and temporary password securely.');
      await _load();
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      for (final c in [name,email,password,className,section,subject]) { c.dispose(); }
    }
  }

  Future<void> _addAssignment() async {
    final activeTeachers = teachers.where((t) => t['IsActive'] != false).toList();
    if (activeTeachers.isEmpty) {
      _message('Create an active teacher account first.');
      return;
    }
    String teacherEmail = activeTeachers.first['Email'].toString();
    final className = TextEditingController();
    final section = TextEditingController();
    final subject = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Assign class and subject'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              initialValue: teacherEmail,
              decoration: const InputDecoration(labelText: 'Teacher'),
              items: activeTeachers.map((t) => DropdownMenuItem(
                value: t['Email'].toString(),
                child: Text(t['Name']?.toString() ?? t['Email'].toString()),
              )).toList(),
              onChanged: (v) => setDialogState(() => teacherEmail = v ?? teacherEmail),
            ),
            TextField(controller: className, decoration: const InputDecoration(labelText: 'Class / Grade')),
            TextField(controller: section, decoration: const InputDecoration(labelText: 'Section')),
            TextField(controller: subject, decoration: const InputDecoration(labelText: 'Subject')),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Assign')),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await AppwriteService.adminRequest(action: 'assignments.create', data: {
          'TeacherEmail': teacherEmail,
          'Class': className.text.trim(),
          'Section': section.text.trim(),
          'Subject': subject.text.trim(),
        });
        _message('Assignment saved.');
        await _load();
      } catch (e) { _message(e.toString().replaceFirst('Exception: ', '')); }
    }
    for (final c in [className,section,subject]) { c.dispose(); }
  }

  Future<void> _toggleTeacher(Map<String, dynamic> row, bool active) async {
    try {
      await AppwriteService.adminRequest(action: 'teachers.setActive', rowId: row['\$id'].toString(), isActive: active);
      await _load();
    } catch (e) { _message(e.toString().replaceFirst('Exception: ', '')); }
  }

  Future<void> _toggleAssignment(Map<String, dynamic> row, bool active) async {
    try {
      await AppwriteService.adminRequest(action: 'assignments.setActive', rowId: row['\$id'].toString(), isActive: active);
      await _load();
    } catch (e) { _message(e.toString().replaceFirst('Exception: ', '')); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : failure != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(failure!, textAlign: TextAlign.center)))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF25212D), Color(0xFF18283B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('SCHOOL TEAM', style: TextStyle(color: Color(0xFFEC82B2), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                          const SizedBox(height: 8),
                          const Text('Teacher management', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text('${teachers.length} teacher accounts • ${assignments.length} class assignments', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ]),
                      ),
                      Row(children: [
                        const Expanded(child: Text('Teacher accounts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                        IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
                      ]),
                      if (teachers.isEmpty) const ListTile(title: Text('No teachers created yet.')),
                      for (final teacher in teachers)
                        Card(margin: const EdgeInsets.only(bottom: 9), child: ListTile(
                          leading: CircleAvatar(backgroundColor: const Color(0xFFEC82B2).withValues(alpha: .14), child: const Icon(Icons.person_outline_rounded, color: Color(0xFFEC82B2))),
                          title: Text(teacher['Name']?.toString() ?? 'Teacher'),
                          subtitle: Text('${teacher['Email'] ?? ''}  •  ${teacher['IsActive'] == false ? 'Inactive' : 'Active'}'),
                          trailing: Switch(value: teacher['IsActive'] != false, onChanged: (v) => _toggleTeacher(teacher, v)),
                        )),
                      const Divider(height: 28),
                      Row(children: [
                        const Expanded(child: Text('Class and subject assignments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                        IconButton(onPressed: _addAssignment, icon: const Icon(Icons.add), tooltip: 'Add assignment'),
                      ]),
                      if (assignments.isEmpty) const ListTile(title: Text('No assignments yet.')),
                      for (final a in assignments)
                        Card(margin: const EdgeInsets.only(bottom: 9), child: ListTile(
                          leading: CircleAvatar(backgroundColor: const Color(0xFF579BFA).withValues(alpha: .14), child: const Icon(Icons.class_outlined, color: Color(0xFF579BFA))),
                          title: Text('${a['Class'] ?? ''} - ${a['Section'] ?? ''}  •  ${a['Subject'] ?? ''}'),
                          subtitle: Text('${a['TeacherEmail'] ?? ''}  •  ${a['IsActive'] == false ? 'Inactive' : 'Active'}'),
                          trailing: Switch(value: a['IsActive'] != false, onChanged: (v) => _toggleAssignment(a, v)),
                        )),
                    ],
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createTeacher,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Create teacher'),
      ),
    );
  }
}
