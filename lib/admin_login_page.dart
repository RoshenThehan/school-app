import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  static const adminEmail = 'roshenartgalleries@gmail.com';

  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  bool createAccount = true;
  bool loading = false;
  bool obscurePassword = true;

  @override
  void dispose() {
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final password = passwordController.text;
    if (password.length < 8) {
      showMessage('Use a password with at least 8 characters.');
      return;
    }
    if (createAccount && password != confirmController.text) {
      showMessage('The passwords do not match.');
      return;
    }

    setState(() => loading = true);
    try {
      if (createAccount) {
        await AppwriteService.createAdminAccount(
          email: adminEmail,
          password: password,
        );
      } else {
        await AppwriteService.loginAdmin(
          email: adminEmail,
          password: password,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
      );
    } catch (error) {
      if (!mounted) return;
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administrator Login'),
        backgroundColor: const Color(0xFF12336B),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.admin_panel_settings,
              size: 76, color: Color(0xFF12336B)),
          const SizedBox(height: 18),
          Text(
            createAccount ? 'Set up administrator account' : 'Welcome back',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            adminEmail,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          TextField(
            readOnly: true,
            controller: TextEditingController(text: adminEmail),
            decoration: const InputDecoration(
              labelText: 'Administrator email',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: passwordController,
            obscureText: obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(obscurePassword ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => obscurePassword = !obscurePassword),
              ),
            ),
          ),
          if (createAccount) ...[
            const SizedBox(height: 16),
            TextField(
              controller: confirmController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_reset),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: loading ? null : submit,
            child: Text(loading
                ? 'Please wait...'
                : createAccount
                    ? 'Create administrator account'
                    : 'Sign in'),
          ),
          TextButton(
            onPressed: loading
                ? null
                : () => setState(() {
                      createAccount = !createAccount;
                      passwordController.clear();
                      confirmController.clear();
                    }),
            child: Text(createAccount
                ? 'Already created an account? Sign in'
                : 'First time here? Create account'),
          ),
        ],
      ),
    );
  }
}

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('School Admin'),
        backgroundColor: const Color(0xFF12336B),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AppwriteService.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AdminLoginPage()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Administrator account authenticated.\n\nNext: enable server-verified admin permissions before adding student and results management.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17),
          ),
        ),
      ),
    );
  }
}
