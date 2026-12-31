import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';
import 'theme/school_theme.dart';
import 'widgets/school_widgets.dart';

class ParentPortalPage extends StatefulWidget {
  const ParentPortalPage({super.key});

  @override
  State<ParentPortalPage> createState() => _ParentPortalPageState();
}

class _ParentPortalPageState extends State<ParentPortalPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signedIn = false;
  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _children = [];
  String? _selectedStudent;
  List<Map<String, dynamic>> _marks = [];
  List<Map<String, dynamic>> _attendance = [];
  bool _recordsLoading = false;
  String _section = 'Results';

  List<Map<String, dynamic>> _maps(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your parent account email and password.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await AppwriteService.loginParent(email: _email.text, password: _password.text);
      final response = await AppwriteService.parentRequest(action: 'parent.children.list');
      _children = _maps(response['rows']);
      if (_children.isEmpty) throw Exception('No active children are linked to this parent account.');
      _selectedStudent = _children.first['StudentId']?.toString();
      _signedIn = true;
      await _loadRecords();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      try { await AppwriteService.logout(); } catch (_) {}
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadRecords() async {
    final id = _selectedStudent;
    if (id == null) return;
    setState(() => _recordsLoading = true);
    try {
      final results = await Future.wait([
        AppwriteService.parentRequest(action: 'parent.marks.list', studentId: id),
        AppwriteService.parentRequest(action: 'parent.attendance.list', studentId: id),
      ]);
      _marks = _maps(results[0]['rows']);
      _attendance = _maps(results[1]['rows']);
    } catch (e) {
      if (mounted) showMessage(context, e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _recordsLoading = false);
    }
  }

  Future<void> _signOut() async {
    try { await AppwriteService.logout(); } catch (_) {}
    if (!mounted) return;
    setState(() {
      _signedIn = false;
      _children = [];
      _marks = [];
      _attendance = [];
      _selectedStudent = null;
      _password.clear();
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_signedIn) return _loginView(context);
    final child = _children.firstWhere(
      (item) => item['StudentId']?.toString() == _selectedStudent,
      orElse: () => _children.first,
    );
    final records = _section == 'Results' ? _marks : _attendance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent Portal'),
        actions: [IconButton(tooltip: 'Sign out', onPressed: _signOut, icon: const Icon(Icons.logout_rounded))],
      ),
      body: ResponsiveContainer(
        child: ListView(
          padding: const EdgeInsets.all(SchoolSpace.page),
          children: [
            HeroBanner(
              icon: Icons.family_restroom_rounded,
              title: 'Family dashboard',
              subtitle: 'Secure access to your linked children’s school records.',
              trailing: const SchoolTag('PARENT'),
            ),
            const SizedBox(height: 18),
            SectionHeader('Your children'),
            if (_children.length > 1)
              DropdownButtonFormField<String>(
                initialValue: _selectedStudent,
                decoration: const InputDecoration(labelText: 'Select child', prefixIcon: Icon(Icons.child_care_rounded)),
                items: _children.map((item) => DropdownMenuItem(
                  value: item['StudentId']?.toString(),
                  child: Text(item['studentName']?.toString().isNotEmpty == true
                      ? item['studentName'].toString()
                      : item['StudentId'].toString()),
                )).toList(),
                onChanged: (value) {
                  setState(() => _selectedStudent = value);
                  _loadRecords();
                },
              )
            else
              SchoolCard(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  InitialsAvatar(child['studentName']?.toString() ?? 'Student', size: 48),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(child['studentName']?.toString() ?? 'Student', style: SchoolText.subtitle),
                    Text('Admission: ${child['StudentId'] ?? '-'}', style: SchoolText.caption),
                    Text('Class: ${child['Class'] ?? '-'} • ${child['Section'] ?? '-'}', style: SchoolText.bodySmall),
                  ])),
                ]),
              ),
            if (_children.length > 1) ...[
              const SizedBox(height: 10),
              SchoolCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(child['studentName']?.toString() ?? 'Selected child', style: SchoolText.subtitle),
                Text('Admission: ${child['StudentId'] ?? '-'} • Class ${child['Class'] ?? '-'}-${child['Section'] ?? '-'}', style: SchoolText.caption),
              ])),
            ],
            const SizedBox(height: 20),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Results', label: Text('Results'), icon: Icon(Icons.assessment_outlined)),
                ButtonSegment(value: 'Attendance', label: Text('Attendance'), icon: Icon(Icons.fact_check_outlined)),
              ],
              selected: {_section},
              onSelectionChanged: (value) => setState(() => _section = value.first),
            ),
            const SizedBox(height: 14),
            if (_recordsLoading)
              const LoadingState(message: 'Loading school records…')
            else if (records.isEmpty)
              EmptyState(
                icon: _section == 'Results' ? Icons.assessment_outlined : Icons.event_busy_outlined,
                title: 'No ${_section.toLowerCase()} available',
                message: _section == 'Results'
                    ? 'Published examination results will appear here.'
                    : 'Attendance records will appear here when available.',
                action: OutlinedButton.icon(
                  onPressed: _loadRecords,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Refresh'),
                ),
              )
            else
              ...records.map((record) => SchoolCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                child: _section == 'Results'
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(record['Subject']?.toString() ?? 'Subject', style: SchoolText.subtitle),
                        const SizedBox(height: 5),
                        Text('${record['ExamName'] ?? '-'} • ${record['Term'] ?? '-'} • ${record['AcademicYear'] ?? '-'}', style: SchoolText.caption),
                        const SizedBox(height: 5),
                        Text('Score: ${record['Score'] ?? '-'}  •  Grade: ${record['Grade'] ?? '-'}', style: SchoolText.body),
                      ])
                    : Row(children: [
                        const Icon(Icons.event_available_outlined, color: SchoolColors.gold),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(record['AttendanceDate']?.toString() ?? 'Date unavailable', style: SchoolText.subtitle),
                          Text(record['Remarks']?.toString() ?? '', style: SchoolText.caption),
                        ])),
                        SchoolTag(record['Status']?.toString() ?? 'Unknown'),
                      ]),
              )),
            const SizedBox(height: 10),
            Text('Only records belonging to your verified parent account are accessible.',
              textAlign: TextAlign.center, style: SchoolText.caption.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  Widget _loginView(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Parent Login')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SchoolSpace.page),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SchoolCrest(size: 76, glow: true),
            const SizedBox(height: 18),
            Text('Parent Portal', textAlign: TextAlign.center, style: SchoolText.headline),
            const SizedBox(height: 6),
            Text('Sign in to view your children’s school information.',
              textAlign: TextAlign.center, style: SchoolText.bodySmall),
            const SizedBox(height: 22),
            SchoolCard(padding: const EdgeInsets.all(20), child: Column(children: [
              TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Parent email', prefixIcon: Icon(Icons.email_outlined))),
              const SizedBox(height: 14),
              TextField(controller: _password, obscureText: true,
                decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _login,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.login_rounded),
                label: Text(_busy ? 'Signing in…' : 'Sign in'),
              ),
            ])),
          ]),
        ),
      ),
    ),
  );
}
