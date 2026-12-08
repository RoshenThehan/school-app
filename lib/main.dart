import 'package:material_ui/material_ui.dart';
import 'results_page.dart';
import 'admin_login_page.dart';
import 'teacher_login_page.dart';
import 'services/remote_config_service.dart';

void main() => runApp(const SchoolApp());

class SchoolApp extends StatelessWidget {
  const SchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bandagiriya National School',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF12336B),
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  RemoteAppConfig _config = RemoteAppConfig.defaults();
  AppUpdateInfo? _updateInfo;
  bool _isLoadingConfig = true;

  @override
  void initState() {
    super.initState();
    _loadRemoteConfig();
  }

  Future<void> _loadRemoteConfig() async {
    if (mounted) {
      setState(() => _isLoadingConfig = true);
    }

    final config = await RemoteConfigService.fetchConfig();
    final updateInfo = await RemoteConfigService.checkForUpdate(config);

    if (!mounted) return;
    setState(() {
      _config = config;
      _updateInfo = updateInfo;
      _isLoadingConfig = false;
    });
  }

  Future<void> _openUpdate() async {
    final url = _config.apkUrl;
    if (url.isEmpty) return;

    final opened = await RemoteConfigService.openUpdate(url);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the update link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bandagiriya National School'),
        backgroundColor: const Color(0xFF12336B),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh school updates',
            onPressed: _isLoadingConfig ? null : _loadRemoteConfig,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.school, size: 85, color: Color(0xFF12336B)),
          const Text(
            'Welcome!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your school information and results in one place.',
            textAlign: TextAlign.center,
          ),
          if (_isLoadingConfig)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: LinearProgressIndicator()),
            ),
          if (_config.maintenanceMode)
            const Card(
              color: Color(0xFFFFF3CD),
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('System notice'),
                subtitle: Text('Some school services may be temporarily unavailable.'),
              ),
            ),
          if (_updateInfo?.updateAvailable == true)
            Card(
              child: ListTile(
                leading: const Icon(Icons.system_update),
                title: Text('Update available: ${_config.latestVersion}'),
                subtitle: const Text('A newer version of the school app is available.'),
                trailing: _config.apkUrl.isEmpty
                    ? null
                    : FilledButton(
                        onPressed: _openUpdate,
                        child: const Text('Update'),
                      ),
              ),
            ),
          const SizedBox(height: 18),
          if (_config.isFeatureEnabled('results'))
            Card(
              child: ListTile(
                leading: const Icon(Icons.assessment),
                title: const Text('Term Test Results'),
                subtitle: const Text('Check your examination results'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ResultsPage()),
                  );
                },
              ),
            ),
          if (_config.isFeatureEnabled('admin'))
            Card(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: const Text('Administrator Login'),
                subtitle: const Text('School administration portal'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminLoginPage()),
                  );
                },
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.co_present),
              title: const Text('Teacher Login'),
              subtitle: const Text('Teacher classroom and academic portal'),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherLoginPage()));
              },
            ),
          ),
          if (_config.isFeatureEnabled('announcements')) ...[
            const Padding(
              padding: EdgeInsets.only(top: 16, bottom: 6),
              child: Text(
                'School announcements',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            if (_config.announcements.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.campaign),
                  title: Text('No new announcements'),
                  subtitle: Text('School notices will appear here.'),
                ),
              )
            else
              ..._config.announcements.map(
                (notice) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.campaign),
                    title: Text(notice['title']?.toString() ?? 'Announcement'),
                    subtitle: Text(notice['message']?.toString() ?? ''),
                  ),
                ),
              ),
          ],
          if (_config.isFeatureEnabled('timetable'))
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_month),
                title: const Text('Timetable'),
                subtitle: const Text('View your class timetable'),
                onTap: () {},
              ),
            ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'School information refreshes automatically when online.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
