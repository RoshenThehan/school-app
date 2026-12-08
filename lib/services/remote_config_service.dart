import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class RemoteAppConfig {
  const RemoteAppConfig({
    required this.latestVersion,
    required this.latestBuildNumber,
    required this.apkUrl,
    required this.maintenanceMode,
    required this.features,
    required this.announcements,
  });

  final String latestVersion;
  final int latestBuildNumber;
  final String apkUrl;
  final bool maintenanceMode;
  final Map<String, dynamic> features;
  final List<Map<String, dynamic>> announcements;

  factory RemoteAppConfig.defaults() => const RemoteAppConfig(
        latestVersion: '1.0.0',
        latestBuildNumber: 1,
        apkUrl: '',
        maintenanceMode: false,
        features: {
          'results': true,
          'admin': true,
          'announcements': true,
          'timetable': true,
        },
        announcements: [],
      );

  factory RemoteAppConfig.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final rawAnnouncements = json['announcements'];

    return RemoteAppConfig(
      latestVersion: json['latestVersion']?.toString() ?? '1.0.0',
      latestBuildNumber:
          int.tryParse(json['latestBuildNumber']?.toString() ?? '') ?? 1,
      apkUrl: json['apkUrl']?.toString() ?? '',
      maintenanceMode: json['maintenanceMode'] == true,
      features: rawFeatures is Map
          ? Map<String, dynamic>.from(rawFeatures)
          : RemoteAppConfig.defaults().features,
      announcements: rawAnnouncements is List
          ? rawAnnouncements
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
          : [],
    );
  }

  bool isFeatureEnabled(String name) => features[name] != false;
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.currentBuildNumber,
    required this.updateAvailable,
  });

  final String currentVersion;
  final int currentBuildNumber;
  final bool updateAvailable;
}

class RemoteConfigService {
  static const String _configUrl =
      'https://raw.githubusercontent.com/RoshenThehan/school-app/main/app_config.json';

  static Future<RemoteAppConfig> fetchConfig() async {
    try {
      final response = await http
          .get(
            Uri.parse(_configUrl),
            headers: const {'Cache-Control': 'no-cache'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return RemoteAppConfig.defaults();
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return RemoteAppConfig.defaults();
      }
      return RemoteAppConfig.fromJson(decoded);
    } catch (_) {
      // Keep the app usable if the phone is offline or the config is unavailable.
      return RemoteAppConfig.defaults();
    }
  }

  static Future<AppUpdateInfo?> checkForUpdate(
    RemoteAppConfig config,
  ) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 1;
      return AppUpdateInfo(
        currentVersion: packageInfo.version,
        currentBuildNumber: currentBuild,
        updateAvailable: config.latestBuildNumber > currentBuild,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openUpdate(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
