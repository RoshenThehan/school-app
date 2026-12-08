import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';
import 'teacher_dashboard_page.dart';

class TeacherLoginPage extends StatefulWidget {
  const TeacherLoginPage({super.key});

  @override
  State<TeacherLoginPage> createState() => _TeacherLoginPageState();
}

class _TeacherLoginPageState extends State<TeacherLoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool obscure = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      _message('Enter your teacher email and password.');
      return;
    }
    setState(() => loading = true);
    try {
      await AppwriteService.loginTeacher(email: email.text, password: password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const TeacherDashboardPage()));
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Teacher Login'), backgroundColor: const Color(0xFF12336B), foregroundColor: Colors.white),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.co_present, size: 76, color: Color(0xFF12336B)),
      const SizedBox(height: 16),
      const Text('Teacher Portal', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 28),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Teacher email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email_outlined))),
      const SizedBox(height: 16),
      TextField(controller: password, obscureText: obscure, onSubmitted: (_) { if (!loading) _submit(); },
        decoration: InputDecoration(labelText: 'Password', border: const OutlineInputBorder(), prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(icon: Icon(obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => obscure = !obscure)))),
      const SizedBox(height: 24),
      FilledButton(onPressed: loading ? null : _submit, child: Text(loading ? 'Signing in...' : 'Sign in')),
    ]),
  );
}
