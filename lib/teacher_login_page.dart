import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';
import 'teacher_dashboard_page.dart';
import 'theme/school_theme.dart';
import 'widgets/school_widgets.dart';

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
      showMessage(context, 'Enter your teacher email and password.', error: true);
      return;
    }
    setState(() => loading = true);
    try {
      await AppwriteService.loginTeacher(email: email.text, password: password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const TeacherDashboardPage()));
    } catch (e) {
      showMessage(context, e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Portal')),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 20, SchoolSpace.page, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SchoolColors.heroGradient,
                            border: Border.all(color: SchoolColors.gold, width: 1.6),
                            boxShadow: [
                              BoxShadow(
                                color: SchoolColors.gold.withValues(alpha: 0.3),
                                blurRadius: 26,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.co_present_rounded, size: 40, color: SchoolColors.goldLight),
                        ),
                        const SizedBox(height: 20),
                        Text('Teacher Portal', style: SchoolText.headline),
                        const SizedBox(height: 6),
                        Text(
                          'Sign in to view your assigned classes, mark attendance '
                          'and enter examination results.',
                          textAlign: TextAlign.center,
                          style: SchoolText.bodySmall.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  SchoolCard(
                    shadow: !isDark,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Teacher email',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: password,
                          obscureText: obscure,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) {
                            if (!loading) _submit();
                          },
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: obscure ? 'Show password' : 'Hide password',
                              icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => obscure = !obscure),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: loading ? null : _submit,
                          icon: loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: SchoolColors.white),
                                )
                              : const Icon(Icons.login_rounded, size: 20),
                          label: Text(loading ? 'Signing in…' : 'Sign in'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      'Teacher accounts are created by the school administrator.',
                      textAlign: TextAlign.center,
                      style: SchoolText.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
