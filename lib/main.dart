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

    return Scaffold(
      appBar: AppBar(
        title: const Text('BANDAGIRIYA NATIONAL SCHOOL'),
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
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 8, 17, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF102B55), Color(0xFF10172D), Color(0xFF102B3B)]
                    : const [Color(0xFFDCEEFF), Color(0xFFF8FBFF), Color(0xFFDDFBFF)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.55),
              ),
              boxShadow: isDark
                  ? [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.12),
                        blurRadius: 24,
                        spreadRadius: 1,
                      ),
                    ]
                  : [],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(Icons.school_rounded,
                          size: 31, color: theme.colorScheme.primary),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.secondary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'SCHOOL PORTAL',
                        style: TextStyle(
                          color: theme.colorScheme.secondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                Text(
                  'WELCOME BACK',
                  style: TextStyle(
                    color: theme.colorScheme.secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Your school,\nconnected.',
                  style: TextStyle(
                    fontSize: 29,
                    height: 1.12,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your school information and results in one place.',
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Icon(Icons.bolt_rounded,
                        size: 16, color: theme.colorScheme.secondary),
                    const SizedBox(width: 5),
                    Text(
                      'SMART SCHOOL • DIGITAL CAMPUS',
                      style: TextStyle(
                        color: theme.colorScheme.secondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_isLoadingConfig)
            const Padding(
              padding: EdgeInsets.all(14),
              child: Center(child: LinearProgressIndicator()),
            ),
          if (_config.maintenanceMode)
            const Card(
              color: Color(0xFFFFF3CD),
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('System notice'),
                subtitle: Text(
                  'Some school services may be temporarily unavailable.',
                ),
              ),
            ),
          if (_updateInfo?.updateAvailable == true)
            Card(
              child: ListTile(
                leading: const Icon(Icons.system_update),
                title: Text('Update available: ${_config.latestVersion}'),
                subtitle: const Text(
                  'A newer version of the school app is available.',
                ),
                trailing: _config.apkUrl.isEmpty
                    ? null
                    : FilledButton(
                        onPressed: _openUpdate,
                        child: const Text('Update'),
                      ),
              ),
            ),
          _sectionLabel('School services'),
          if (_config.isFeatureEnabled('results'))
            _actionCard(
              icon: Icons.assessment_rounded,
              title: 'Term Test Results',
              subtitle: 'Check your examination results',
              tag: 'ACADEMIC',
              onTap: _openResults,
            ),
          if (_config.isFeatureEnabled('announcements')) ...[
            _sectionLabel('Latest announcements'),
            if (_config.announcements.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.campaign_rounded),
                  title: Text('No new announcements'),
                  subtitle: Text('School notices will appear here.'),
                ),
              )
            else
              ..._config.announcements.map(
                (notice) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.campaign_rounded),
                    title: Text(notice['title']?.toString() ?? 'Announcement'),
                    subtitle: Text(notice['message']?.toString() ?? ''),
                  ),
                ),
              ),
          ],
          _sectionLabel('Portal access'),
          if (_config.isFeatureEnabled('admin'))
            _actionCard(
              icon: Icons.admin_panel_settings_rounded,
              title: 'Administrator Login',
              subtitle: 'School administration portal',
              tag: 'ADMIN',
              onTap: _openAdmin,
            ),
          _actionCard(
            icon: Icons.co_present_rounded,
            title: 'Teacher Login',
            subtitle: 'Teacher classroom and academic portal',
            tag: 'TEACHER',
            onTap: _openTeacher,
          ),
          if (_config.isFeatureEnabled('timetable'))
            _actionCard(
              icon: Icons.calendar_month_rounded,
              title: 'Timetable',
              subtitle: 'View your class timetable',
              onTap: () {},
            ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              'School information refreshes automatically when online.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'BNS • DIGITAL CAMPUS',
              style: TextStyle(
                color: theme.colorScheme.secondary.withValues(alpha: 0.8),
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
