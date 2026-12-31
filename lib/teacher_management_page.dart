import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';
import 'theme/school_theme.dart';
import 'widgets/school_widgets.dart';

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
    if (!mounted) return;
    showMessage(context, message, error: false);
  }

  void _errorMessage(Object error) {
    if (!mounted) return;
    showMessage(context, error.toString().replaceFirst('Exception: ', ''), error: true);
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
        icon: const Icon(Icons.person_add_alt_1_rounded, color: SchoolColors.gold),
        title: const Text('Create teacher account'),
        content: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Teacher full name', prefixIcon: Icon(Icons.person_outline))),
            const SizedBox(height: 12),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.email_outlined))),
            const SizedBox(height: 12),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Temporary password (8+ characters)', prefixIcon: Icon(Icons.lock_outline))),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: SchoolTag('Initial class assignment', color: SchoolColors.navy),
            ),
            const SizedBox(height: 12),
            TextField(controller: className, decoration: const InputDecoration(labelText: 'Class / Grade (e.g. 6)')),
            const SizedBox(height: 12),
            TextField(controller: section, decoration: const InputDecoration(labelText: 'Section (e.g. A)')),
            const SizedBox(height: 12),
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
      _errorMessage(e);
    } finally {
      for (final c in [name,email,password,className,section,subject]) { c.dispose(); }
    }
  }

  Future<void> _addAssignment() async {
    final activeTeachers = teachers.where((t) => t['IsActive'] != false).toList();
    if (activeTeachers.isEmpty) {
      showMessage(context, 'Create an active teacher account first.', error: true);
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
          icon: const Icon(Icons.class_outlined, color: SchoolColors.gold),
          title: const Text('Assign class and subject'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              initialValue: teacherEmail,
              decoration: const InputDecoration(labelText: 'Teacher', prefixIcon: Icon(Icons.person_outline)),
              items: activeTeachers.map((t) => DropdownMenuItem(
                value: t['Email'].toString(),
                child: Text(t['Name']?.toString() ?? t['Email'].toString()),
              )).toList(),
              onChanged: (v) => setDialogState(() => teacherEmail = v ?? teacherEmail),
            ),
            const SizedBox(height: 12),
            TextField(controller: className, decoration: const InputDecoration(labelText: 'Class / Grade')),
            const SizedBox(height: 12),
            TextField(controller: section, decoration: const InputDecoration(labelText: 'Section')),
            const SizedBox(height: 12),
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
      } catch (e) { _errorMessage(e); }
    }
    for (final c in [className,section,subject]) { c.dispose(); }
  }

  Future<void> _toggleTeacher(Map<String, dynamic> row, bool active) async {
    try {
      await AppwriteService.adminRequest(action: 'teachers.setActive', rowId: row['\$id'].toString(), isActive: active);
      await _load();
    } catch (e) { _errorMessage(e); }
  }

  Future<void> _toggleAssignment(Map<String, dynamic> row, bool active) async {
    try {
      await AppwriteService.adminRequest(action: 'assignments.setActive', rowId: row['\$id'].toString(), isActive: active);
      await _load();
    } catch (e) { _errorMessage(e); }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeTeachers = teachers.where((t) => t['IsActive'] != false).length;
    final activeAssignments = assignments.where((a) => a['IsActive'] != false).length;

    return Scaffold(
      body: loading
          ? const LoadingState(message: 'Loading teachers…')
          : failure != null
              ? ErrorState(message: failure!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ResponsiveContainer(
                    maxWidth: 820,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 14, SchoolSpace.page, 96),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: StatCard(
                                label: 'Active teachers',
                                value: '$activeTeachers',
                                icon: Icons.co_present_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: StatCard(
                                label: 'Class assignments',
                                value: '$activeAssignments',
                                icon: Icons.class_rounded,
                                tint: SchoolColors.navy,
                              ),
                            ),
                          ],
                        ),
                        SectionHeader(
                          'Teacher accounts',
                          trailing: Text(
                            '${teachers.length} total',
                            style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                        if (teachers.isEmpty)
                          SchoolCard(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                const Icon(Icons.person_off_outlined, color: SchoolColors.grey500),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('No teachers created yet', style: SchoolText.subtitle),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Use "Create teacher" to add the first account.',
                                        style: SchoolText.bodySmall.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        for (final teacher in teachers)
                          SchoolCard(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              minVerticalPadding: 8,
                              leading: InitialsAvatar(
                                teacher['Name']?.toString() ?? 'Teacher',
                                inactive: teacher['IsActive'] == false,
                              ),
                              title: Text(teacher['Name']?.toString() ?? 'Teacher', style: SchoolText.subtitle),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  teacher['Email']?.toString() ?? '',
                                  style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  StatusPill(teacher['IsActive'] == false ? 'Inactive' : 'Active'),
                                  const SizedBox(width: 10),
                                  Switch(
                                    value: teacher['IsActive'] != false,
                                    onChanged: (v) => _toggleTeacher(teacher, v),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        SectionHeader(
                          'Class and subject assignments',
                          trailing: IconButton(
                            onPressed: _addAssignment,
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            tooltip: 'Add assignment',
                          ),
                        ),
                        if (assignments.isEmpty)
                          SchoolCard(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                const Icon(Icons.class_outlined, color: SchoolColors.grey500),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('No assignments yet', style: SchoolText.subtitle),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Assign a class and subject to a teacher.',
                                        style: SchoolText.bodySmall.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        for (final a in assignments)
                          SchoolCard(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient: SchoolColors.heroGradient,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.class_rounded, size: 22, color: SchoolColors.goldLight),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${a['Class'] ?? ''} - ${a['Section'] ?? ''}  •  ${a['Subject'] ?? ''}',
                                        style: SchoolText.subtitle,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        a['TeacherEmail']?.toString() ?? '',
                                        style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusPill(a['IsActive'] == false ? 'Inactive' : 'Active'),
                                const SizedBox(width: 10),
                                Switch(
                                  value: a['IsActive'] != false,
                                  onChanged: (v) => _toggleAssignment(a, v),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createTeacher,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Create teacher'),
      ),
    );
  }
}
