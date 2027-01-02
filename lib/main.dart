import 'package:material_ui/material_ui.dart';
import 'results_page.dart';
import 'admin_login_page.dart';
import 'teacher_login_page.dart';
import 'services/remote_config_service.dart';

void main() => runApp(const SchoolApp());

class SchoolApp extends StatefulWidget {
  const SchoolApp({super.key});

  @override
  State<SchoolApp> createState() => _SchoolAppState();
}

class _SchoolAppState extends State<SchoolApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bandagiriya National School',
      themeMode: _themeMode,
      theme: _buildCyberTheme(Brightness.light),
      darkTheme: _buildCyberTheme(Brightness.dark),
      home: HomePage(
        isDarkMode: _themeMode != ThemeMode.light,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

ThemeData _buildCyberTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  const accentPink = Color(0xFFEC82B2);
  const accentBlue = Color(0xFF579BFA);
  final background = isDark ? const Color(0xFF111114) : const Color(0xFFF5F6FA);
  final surface = isDark ? const Color(0xFF1D1D22) : Colors.white;
  final foreground = isDark ? const Color(0xFFF7F7FA) : const Color(0xFF20212A);
  final border = isDark ? const Color(0xFF383840) : const Color(0xFFE2E4EB);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accentPink,
      brightness: brightness,
      primary: accentPink,
      secondary: accentBlue,
      surface: surface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? const Color(0xFF17171B) : Colors.white,
      foregroundColor: foreground,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: foreground,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.1,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(23),
        side: BorderSide(color: border, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accentPink,
        foregroundColor: const Color(0xFF17171B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF28282D) : const Color(0xFFF0F1F5),
      hintStyle: TextStyle(color: foreground.withValues(alpha: 0.48)),
      labelStyle: TextStyle(color: foreground.withValues(alpha: 0.78)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: accentPink, width: 1.6),
      ),
    ),
    iconTheme: IconThemeData(color: accentPink),
    dividerColor: border,
  );
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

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

  void _openResults() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ResultsPage()),
    );
  }

  void _openAdmin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminLoginPage()),
    );
  }

  void _openTeacher() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherLoginPage()),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? tag,
  }) {
    final color = Theme.of(context).colorScheme.primary;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700,
                    )),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    )),
                  ],
                ),
              ),
              if (tag != null) ...[
                Text(tag, style: TextStyle(
                  color: Theme.of(context).colorScheme.secondary,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                )),
                const SizedBox(width: 5),
              ],
              const Icon(Icons.arrow_forward_ios_rounded, size: 14),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = widget.isDarkMode;
    final foreground = theme.colorScheme.onSurface;
    final muted = foreground.withValues(alpha: 0.66);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('BANDAGIRIYA NATIONAL SCHOOL',
                style: TextStyle(fontSize: 13, letterSpacing: 0.45)),
            SizedBox(height: 2),
            Text('Digital Campus',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
          IconButton(
            tooltip: 'Refresh school updates',
            onPressed: _isLoadingConfig ? null : _loadRemoteConfig,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadRemoteConfig,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 32),
          children: [
            Text('WELCOME BACK',
                style: TextStyle(color: theme.colorScheme.primary,
                    fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.8)),
            const SizedBox(height: 7),
            Text('Your school, connected.',
                style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900, letterSpacing: -0.5)),
            const SizedBox(height: 5),
            Text('Everything you need for your school day, in one place.',
                style: TextStyle(color: muted, fontSize: 13)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(21),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const [Color(0xFF422238), Color(0xFF24212B), Color(0xFF17283C)]
                      : const [Color(0xFFFFE5F0), Color(0xFFF8F5FA), Color(0xFFE2EEFF)],
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.42)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48, height: 48,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.school_rounded,
                            color: theme.colorScheme.primary, size: 27),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondary.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text('BNS • DIGITAL CAMPUS',
                            style: TextStyle(color: theme.colorScheme.secondary,
                                fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text('LEARN • GROW • ACHIEVE',
                      style: TextStyle(color: theme.colorScheme.primary,
                          fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                  const SizedBox(height: 7),
                  Text('Your journey starts here.',
                      style: TextStyle(color: foreground, fontSize: 23,
                          fontWeight: FontWeight.w900, height: 1.15)),
                  const SizedBox(height: 7),
                  Text('Access learning resources, school updates and academic services.',
                      style: TextStyle(color: muted, fontSize: 12, height: 1.45)),
                ],
              ),
            ),
            if (_isLoadingConfig)
              const Padding(
                padding: EdgeInsets.only(top: 14),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (_config.maintenanceMode)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('System notice'),
                  subtitle: Text('Some school services may be temporarily unavailable.'),
                ),
              ),
            if (_updateInfo?.updateAvailable == true)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.system_update_rounded),
                  title: Text('Update available: ${_config.latestVersion}'),
                  subtitle: const Text('A newer version of the school app is available.'),
                  trailing: _config.apkUrl.isEmpty
                      ? null
                      : FilledButton(onPressed: _openUpdate, child: const Text('Update')),
                ),
              ),
            _sectionLabel('Your school services'),
            if (_config.isFeatureEnabled('results'))
              _actionCard(
                icon: Icons.assessment_rounded,
                title: 'Term Test Results',
                subtitle: 'View your marks and academic performance',
                tag: 'ACADEMIC',
                onTap: _openResults,
              ),
            if (_config.isFeatureEnabled('timetable'))
              _actionCard(
                icon: Icons.calendar_month_rounded,
                title: 'Class Timetable',
                subtitle: 'Check your lessons and class schedule',
                onTap: () {},
              ),
            if (_config.isFeatureEnabled('announcements')) ...[
              _sectionLabel('School announcements'),
              if (_config.announcements.isEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.campaign_rounded),
                    title: const Text('No new announcements'),
                    subtitle: const Text('School notices will appear here.'),
                    trailing: Icon(Icons.notifications_none_rounded, color: muted),
                  ),
                )
              else
                ..._config.announcements.map(
                  (notice) => Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      leading: Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.campaign_rounded, color: theme.colorScheme.primary),
                      ),
                      title: Text(notice['title']?.toString() ?? 'Announcement',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(notice['message']?.toString() ?? ''),
                    ),
                  ),
                ),
            ],
            _sectionLabel('Portal access'),
            _actionCard(
              icon: Icons.co_present_rounded,
              title: 'Teacher Portal',
              subtitle: 'Classroom and academic management',
              tag: 'TEACHER',
              onTap: _openTeacher,
            ),
            if (_config.isFeatureEnabled('admin'))
              _actionCard(
                icon: Icons.admin_panel_settings_rounded,
                title: 'Administrator Portal',
                subtitle: 'School administration and management',
                tag: 'ADMIN',
                onTap: _openAdmin,
              ),
            const SizedBox(height: 18),
            Center(
              child: Text('Bandagiriya National School',
                  style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text('School information refreshes automatically when online.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted.withValues(alpha: 0.8), fontSize: 10)),
            ),
          ],
        ),
      ),
    );
  }
}
