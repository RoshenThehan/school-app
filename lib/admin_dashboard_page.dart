import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';
import 'teacher_management_page.dart';
import 'theme/school_theme.dart';
import 'widgets/school_widgets.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  Future<void> _signOut(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to access the administration portal.',
      confirmLabel: 'Sign out',
      icon: Icons.logout_rounded,
    );
    if (!ok || !context.mounted) return;
    try {
      await AppwriteService.logout();
    } finally {
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const SchoolCrest(size: 34),
              const SizedBox(width: 10),
              const Expanded(child: Text('School Administration')),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => _signOut(context),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.people_outline_rounded), text: 'Students'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Attendance'),
              Tab(icon: Icon(Icons.assessment_outlined), text: 'Results'),
              Tab(icon: Icon(Icons.admin_panel_settings_outlined), text: 'Admins'),
              Tab(icon: Icon(Icons.co_present_outlined), text: 'Teachers'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _AdminRecordsTab(kind: _RecordKind.students),
            _AdminRecordsTab(kind: _RecordKind.attendance),
            _AdminRecordsTab(kind: _RecordKind.results),
            _AdminRecordsTab(kind: _RecordKind.admins),
            TeacherManagementPage(),
          ],
        ),
      ),
    );
  }
}

enum _RecordKind { students, attendance, results, admins }

class _AdminRecordsTab extends StatefulWidget {
  final _RecordKind kind;
  const _AdminRecordsTab({required this.kind});

  @override
  State<_AdminRecordsTab> createState() => _AdminRecordsTabState();
}

class _AdminRecordsTabState extends State<_AdminRecordsTab> {
  bool loading = true;
  String? failure;
  List<Map<String, dynamic>> rows = [];
  String _searchQuery = '';

  List<Map<String, dynamic>> get filteredRows {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return rows;
    return rows.where((row) => row.values.any(
      (value) => value.toString().toLowerCase().contains(query),
    )).toList();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String get title {
    switch (widget.kind) {
      case _RecordKind.students: return 'Student directory and class lists';
      case _RecordKind.attendance: return 'Daily attendance';
      case _RecordKind.results: return 'Examination results';
      case _RecordKind.admins: return 'Administrator accounts';
    }
  }

  String get listAction {
    switch (widget.kind) {
      case _RecordKind.students: return 'students.list';
      case _RecordKind.attendance: return 'attendance.list';
      case _RecordKind.results: return 'marks.list';
      case _RecordKind.admins: return 'admins.list';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { loading = true; failure = null; });
    try {
      final result = await AppwriteService.adminRequest(action: listAction);
      final raw = result['rows'];
      rows = raw is List
          ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : [];
    } catch (e) {
      failure = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _recordTitle(Map<String, dynamic> row) {
    switch (widget.kind) {
      case _RecordKind.students:
        return '${row['StudentId'] ?? ''}  •  ${row['studentName'] ?? 'Student'}';
      case _RecordKind.attendance:
        return '${row['StudentId'] ?? ''}  •  ${row['Status'] ?? ''}';
      case _RecordKind.results:
        return '${row['StudentId'] ?? ''}  •  ${row['Subject'] ?? ''}  •  ${row['Score'] ?? ''}';
      case _RecordKind.admins:
        return row['Email']?.toString() ?? 'Administrator';
    }
  }

  String _recordSubtitle(Map<String, dynamic> row) {
    switch (widget.kind) {
      case _RecordKind.students:
        return 'Class: ${row['Class'] ?? '-'}${(row['Section'] ?? '').toString().isEmpty ? '' : '-${row['Section']}'}  •  ${row['IsActive'] == false ? 'Inactive' : 'Active'}';
      case _RecordKind.attendance:
        return '${row['AttendanceDate'] ?? ''}  •  ${row['Class'] ?? ''}';
      case _RecordKind.results:
        return '${row['ExamName'] ?? ''}  •  ${row['Term'] ?? ''}  •  ${row['IsPublished'] == true ? 'Published' : 'Unpublished'}';
      case _RecordKind.admins:
        return '${row['Role'] ?? 'admin'}  •  ${row['IsActive'] == false ? 'Inactive' : 'Active'}';
    }
  }

  bool _hasSwitch(Map<String, dynamic> row) =>
      widget.kind != _RecordKind.attendance;

  bool _switchValue(Map<String, dynamic> row) {
    if (widget.kind == _RecordKind.results) return row['IsPublished'] == true;
    return row['IsActive'] != false;
  }

  Future<void> _toggle(Map<String, dynamic> row, bool value) async {
    final id = row['\$id']?.toString() ?? '';
    try {
      switch (widget.kind) {
        case _RecordKind.students:
          await AppwriteService.adminRequest(action: 'students.update', rowId: id, data: {'IsActive': value});
          break;
        case _RecordKind.results:
          await AppwriteService.adminRequest(action: 'marks.update', rowId: id, data: {'IsPublished': value});
          break;
        case _RecordKind.admins:
          await AppwriteService.adminRequest(action: 'admins.setActive', rowId: id, isActive: value);
          break;
        case _RecordKind.attendance:
          break;
      }
      await _load();
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _addAdmin() async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.person_add_alt_1_rounded, color: SchoolColors.gold),
        title: const Text('Add administrator'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Existing Appwrite user email',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Add')),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty) return;
    try {
      await AppwriteService.adminRequest(action: 'admins.add', email: email);
      _message('Administrator added.');
      await _load();
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  List<MapEntry<String, String>> _fields(Map<String, dynamic>? row) {
    switch (widget.kind) {
      case _RecordKind.students:
        return [
          if (row == null) const MapEntry('StudentId', 'Admission number'),
          const MapEntry('studentName', 'Student full name'),
          const MapEntry('parentUid', 'Parent UID (required)'),
          const MapEntry('Class', 'Class / Grade'),
          const MapEntry('Section', 'Section'),
          const MapEntry('AcademicYear', 'Academic year (e.g. 2026)'),
          const MapEntry('Pin', 'Results PIN (6–12 digits; optional)'),
        ];
      case _RecordKind.results:
        return [
          if (row == null) const MapEntry('StudentId', 'Admission number'),
          const MapEntry('Subject', 'Subject'),
          const MapEntry('Score', 'Score (0–100)'),
          const MapEntry('ExamName', 'Examination name'),
          const MapEntry('AcademicYear', 'Academic year'),
          const MapEntry('Term', 'Term (1st Term / 2nd Term / 3rd Term)'),
          const MapEntry('Grade', 'Grade (1–13)'),
          const MapEntry('Class', 'Class / Section'),
        ];
      case _RecordKind.attendance:
        return [
          if (row == null) const MapEntry('StudentId', 'Admission number'),
          if (row == null) const MapEntry('AttendanceDate', 'Date (YYYY-MM-DD)'),
          const MapEntry('Status', 'Status (Present / Absent / Late / Leave)'),
          if (row == null) const MapEntry('Class', 'Class / Grade'),
          if (row == null) const MapEntry('Section', 'Section'),
          if (row == null) const MapEntry('AcademicYear', 'Academic year'),
          const MapEntry('Remarks', 'Remarks (optional)'),
        ];
      case _RecordKind.admins:
        return [];
    }
  }

  Future<Map<String, dynamic>?> _showRecordForm(Map<String, dynamic>? row) async {
    final fields = _fields(row);
    final controllers = <String, TextEditingController>{};
    for (final field in fields) {
      var initial = row?[field.key]?.toString() ?? '';
      if (field.key == 'AttendanceDate' && initial.isEmpty) initial = DateTime.now().toIso8601String().split('T').first;
      if (field.key == 'AttendanceDate' && initial.isNotEmpty) initial = initial.split('T').first;
      controllers[field.key] = TextEditingController(text: initial);
    }
    String attendanceStatus = row?['Status']?.toString() ?? 'Present';
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          icon: Icon(
            row == null ? Icons.add_circle_outline_rounded : Icons.edit_outlined,
            color: SchoolColors.gold,
          ),
          title: Text(row == null ? 'Add record' : 'Edit record'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in fields)
                  if (field.key == 'Status' && widget.kind == _RecordKind.attendance)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<String>(
                        initialValue: attendanceStatus,
                        decoration: const InputDecoration(labelText: 'Attendance status', prefixIcon: Icon(Icons.fact_check_outlined)),
                        items: const ['Present', 'Absent', 'Late', 'Leave']
                            .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                        onChanged: (v) => setDialogState(() => attendanceStatus = v ?? 'Present'),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        controller: controllers[field.key],
                        keyboardType: ['Score', 'Grade', 'AcademicYear'].contains(field.key)
                            ? TextInputType.number
                            : TextInputType.text,
                        obscureText: field.key == 'Pin',
                        decoration: InputDecoration(labelText: field.value),
                      ),
                    ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final data = <String, dynamic>{};
                for (final field in fields) {
                  if (field.key == 'Status' && widget.kind == _RecordKind.attendance) {
                    data['Status'] = attendanceStatus;
                    continue;
                  }
                  final value = controllers[field.key]!.text.trim();
                  if (value.isNotEmpty || field.key == 'Remarks') data[field.key] = value;
                }
                for (final key in ['Score', 'Grade', 'AcademicYear']) {
                  if (data[key] is String && (data[key] as String).isNotEmpty) {
                    data[key] = int.tryParse(data[key] as String) ?? data[key];
                  }
                }
                if (data.containsKey('AttendanceDate')) {
                  final date = DateTime.tryParse(data['AttendanceDate'].toString());
                  if (date == null) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(content: Text('Enter the date as YYYY-MM-DD.')),
                    );
                    return;
                  }
                  data['AttendanceDate'] = DateTime.utc(date.year, date.month, date.day).toIso8601String();
                }
                Navigator.pop(dialogContext, data);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    for (final controller in controllers.values) {
      controller.dispose();
    }
    return result;
  }

  Future<void> _saveRecord(Map<String, dynamic>? row) async {
    final data = await _showRecordForm(row);
    if (data == null) return;
    try {
      String action;
      switch (widget.kind) {
        case _RecordKind.students:
          action = row == null ? 'students.create' : 'students.update';
          break;
        case _RecordKind.results:
          action = row == null ? 'marks.create' : 'marks.update';
          break;
        case _RecordKind.attendance:
          action = row == null ? 'attendance.mark' : 'attendance.update';
          break;
        case _RecordKind.admins:
          return;
      }
      await AppwriteService.adminRequest(action: action, rowId: row?['\$id']?.toString(), data: data);
      _message('Saved successfully.');
      await _load();
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 14, SchoolSpace.page, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: SchoolText.subtitle),
                      const SizedBox(height: 2),
                      Text(
                        '${filteredRows.length} of ${rows.length} records',
                        style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 4, SchoolSpace.page, 10),
            child: SearchField(
              hint: widget.kind == _RecordKind.results
                  ? 'Search admission number, subject, exam, term…'
                  : 'Search records…',
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Expanded(
            child: loading
                ? const LoadingState(message: 'Loading records…')
                : failure != null
                    ? ErrorState(message: failure!, onRetry: _load)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: filteredRows.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  const SizedBox(height: 40),
                                  EmptyState(
                                    icon: widget.kind == _RecordKind.attendance
                                        ? Icons.fact_check_outlined
                                        : widget.kind == _RecordKind.results
                                            ? Icons.assessment_outlined
                                            : Icons.people_outline_rounded,
                                    title: rows.isEmpty ? 'No records yet' : 'No matching records',
                                    message: rows.isEmpty
                                        ? 'Add your first record with the button below.'
                                        : 'Try a different search term.',
                                  ),
                                ],
                              )
                            : ResponsiveContainer(
                                maxWidth: 820,
                                child: ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 4, SchoolSpace.page, 96),
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  itemCount: filteredRows.length,
                                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final row = filteredRows[index];
                                    return SchoolCard(
                                      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                                      child: ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        minVerticalPadding: 10,
                                        title: Text(_recordTitle(row), style: SchoolText.subtitle),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 3),
                                          child: Text(
                                            _recordSubtitle(row),
                                            style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                          ),
                                        ),
                                        onTap: widget.kind == _RecordKind.admins ? null : () => _saveRecord(row),
                                        trailing: _hasSwitch(row)
                                            ? Switch(
                                                value: _switchValue(row),
                                                onChanged: (value) => _toggle(row, value),
                                              )
                                            : IconButton(
                                                tooltip: 'Edit attendance',
                                                icon: const Icon(Icons.edit_outlined),
                                                onPressed: () => _saveRecord(row),
                                              ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
          ),
        ],
      ),
      floatingActionButton: widget.kind == _RecordKind.admins
          ? FloatingActionButton.extended(
              onPressed: _addAdmin,
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Add admin'),
            )
          : FloatingActionButton.extended(
              onPressed: () => _saveRecord(null),
              icon: const Icon(Icons.add_rounded),
              label: Text(widget.kind == _RecordKind.attendance ? 'Mark attendance' : 'Add record'),
            ),
    );
  }
}
