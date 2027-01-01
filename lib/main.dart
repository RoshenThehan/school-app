import 'package:material_ui/material_ui.dart';
import 'results_page.dart';
import 'admin_login_page.dart';
import 'teacher_login_page.dart';
import 'services/remote_config_service.dart';
import 'nova_chat_page.dart';
import 'parent_portal_page.dart';
import 'theme/school_theme.dart';
import 'widgets/school_widgets.dart';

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
      theme: SchoolTheme.light(),
      darkTheme: SchoolTheme.dark(),
      themeAnimationDuration: const Duration(milliseconds: 350),
      themeAnimationCurve: Curves.easeOutCubic,
      home: SplashPage(
        isDarkMode: _themeMode != ThemeMode.light,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

/// Branded splash shown once on cold start, then replaced by [HomePage].
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomePage(
            isDarkMode: widget.isDarkMode,
            onToggleTheme: widget.onToggleTheme,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? SchoolColors.splashGradient
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFFFFF), Color(0xFFEEF3FA), Color(0xFFE4ECF7)],
                ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Spacer(),
                const SchoolCrest(size: 104, glow: true),
                const SizedBox(height: 26),
                Text(
                  'BANDAGIRIYA NATIONAL SCHOOL',
                  textAlign: TextAlign.center,
                  style: SchoolText.overline.copyWith(
                    color: isDark ? SchoolColors.goldLight : SchoolColors.navy,
                    fontSize: 12,
                    letterSpacing: 2.2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your school,\nconnected.',
                  textAlign: TextAlign.center,
                  style: SchoolText.display.copyWith(
                    color: isDark ? SchoolColors.white : SchoolColors.navy,
                    fontSize: 30,
                  ),
                ),
                const SizedBox(height: 14),
                const SchoolTag('Digital Campus'),
                const Spacer(),
                const DotLoader(color: SchoolColors.gold),
                const SizedBox(height: 18),
                Text(
                  'Loading school information…',
                  style: SchoolText.caption.copyWith(
                    color: isDark ? SchoolColors.grey300 : SchoolColors.grey700,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
      showMessage(context, 'Could not open the update link.', error: true);
    }
  }

  void _openNova() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NovaChatPage()),
    );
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

  void _openParent() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ParentPortalPage()),
    );
  }

  Widget _sectionLabel(String text) => SectionHeader(text);

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? tag,
  }) {
    return ServiceTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      tag: tag,
      highlight: tag == 'AI ASSISTANT',
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            const SchoolCrest(size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'BANDAGIRIYA NATIONAL SCHOOL',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SchoolText.overline.copyWith(fontSize: 12.5, letterSpacing: 1.1),
                  ),
                  Text(
                    isDark ? 'Digital Campus' : 'Your school, connected',
                    style: SchoolText.caption.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh school updates',
            onPressed: _isLoadingConfig ? null : _loadRemoteConfig,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadRemoteConfig,
        child: ResponsiveContainer(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 8, SchoolSpace.page, 32),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              HeroBanner(
                icon: Icons.school_rounded,
                title: 'Your school,\nconnected.',
                subtitle: 'School information, results and the NOVA AI assistant '
                    'in one secure place.',
                trailing: SchoolTag(
                  isDark ? 'Dark mode' : 'Light mode',
                  color: isDark ? null : SchoolColors.goldLight,
                ),
              ),
              if (_isLoadingConfig)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Center(
                    child: Column(
                      children: [
                        const DotLoader(),
                        const SizedBox(height: 10),
                        Text(
                          'Refreshing school information…',
                          style: SchoolText.caption.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_config.maintenanceMode)
                SchoolCard(
                  margin: const EdgeInsets.only(top: 12),
                  color: SchoolColors.warning.withValues(alpha: 0.1),
                  border: SchoolColors.warning.withValues(alpha: 0.4),
                  padding: const EdgeInsets.all(14),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: SchoolColors.warning),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('System notice', style: SchoolText.subtitle),
                            SizedBox(height: 2),
                            Text(
                              'Some school services may be temporarily unavailable.',
                              style: SchoolText.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (_updateInfo?.updateAvailable == true)
                SchoolCard(
                  margin: const EdgeInsets.only(top: 12),
                  color: SchoolColors.success.withValues(alpha: 0.08),
                  border: SchoolColors.success.withValues(alpha: 0.4),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.system_update_alt_rounded, color: SchoolColors.success),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Update ${_config.latestVersion} available', style: SchoolText.subtitle),
                            const SizedBox(height: 2),
                            const Text(
                              'A newer version of the school app is available.',
                              style: SchoolText.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (_config.apkUrl.isNotEmpty)
                        FilledButton.tonal(
                          onPressed: _openUpdate,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          child: const Text('Update'),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              _sectionLabel('School services'),
              _actionCard(
                icon: Icons.auto_awesome_rounded,
                title: 'NOVA AI',
                subtitle: 'Your intelligent school companion',
                tag: 'AI ASSISTANT',
                onTap: _openNova,
              ),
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
                  SchoolCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: SchoolColors.navy.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.campaign_rounded, color: SchoolColors.navy),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('No new announcements', style: SchoolText.subtitle),
                              const SizedBox(height: 2),
                              Text(
                                'School notices will appear here.',
                                style: SchoolText.bodySmall.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ..._config.announcements.map(
                    (notice) => SchoolCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 4,
                            height: 44,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              gradient: SchoolColors.goldGradient,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  notice['title']?.toString() ?? 'Announcement',
                                  style: SchoolText.subtitle,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  notice['message']?.toString() ?? '',
                                  style: SchoolText.bodySmall.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
              _actionCard(
                icon: Icons.family_restroom_rounded,
                title: 'Parent Portal',
                subtitle: 'View your children’s results and attendance',
                tag: 'PARENT',
                onTap: _openParent,
              ),
              if (_config.isFeatureEnabled('timetable'))
                _actionCard(
                  icon: Icons.calendar_month_rounded,
                  title: 'Timetable',
                  subtitle: 'View your class timetable',
                  onTap: () => showMessage(context, 'Timetable will open once your class is assigned.'),
                ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'School information refreshes automatically when online.',
                  textAlign: TextAlign.center,
                  style: SchoolText.caption.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, size: 14, color: SchoolColors.gold),
                    const SizedBox(width: 6),
                    Text(
                      'BNS  •  DIGITAL CAMPUS',
                      style: SchoolText.overline.copyWith(
                        fontSize: 9,
                        color: SchoolColors.grey500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
