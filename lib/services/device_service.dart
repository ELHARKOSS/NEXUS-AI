
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class DeviceService {
  static const MethodChannel _channel = MethodChannel('nexus/device');

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .trim();
  }

  Future<List<Map<String, String>>> getInstalledApps() async {
    try {
      final result =
          await _channel.invokeMethod<List<dynamic>>('getInstalledApps');

      if (result == null) return [];

      return result.map((item) {
        final app = Map<String, dynamic>.from(item as Map);

        return {
          'name': app['name']?.toString() ?? '',
          'packageName': app['packageName']?.toString() ?? '',
          'activityName': app['activityName']?.toString() ?? '',
        };
      }).where((app) {
        return app['name']!.isNotEmpty &&
            app['packageName']!.isNotEmpty &&
            app['activityName']!.isNotEmpty;
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> openApp(String appName) async {
    final requestedName = _normalize(appName);
    if (requestedName.isEmpty) return false;

    try {
      final apps = await getInstalledApps();
      if (apps.isEmpty) return false;

      Map<String, String>? selectedApp;

      for (final app in apps) {
        if (_normalize(app['name']!) == requestedName) {
          selectedApp = app;
          break;
        }
      }

      if (selectedApp == null) {
        final matches = apps.where((app) {
          return _normalize(app['name']!).startsWith(requestedName);
        }).toList();

        if (matches.length == 1) selectedApp = matches.first;
      }

      if (selectedApp == null) {
        final matches = apps.where((app) {
          return _normalize(app['name']!).contains(requestedName);
        }).toList();

        if (matches.length == 1) selectedApp = matches.first;
      }

      if (selectedApp == null) return false;

      final result = await _channel.invokeMethod<bool>(
        'openApp',
        {
          'packageName': selectedApp['packageName'],
          'activityName': selectedApp['activityName'],
        },
      );

      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getDeviceInfo() async {
    try {
      return await _channel.invokeMapMethod<String, dynamic>(
        'getDeviceInfo',
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> hasUsageAccess() async {
    try {
      return await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openUsageAccessSettings() async {
    try {
      return await _channel.invokeMethod<bool>(
            'openUsageAccessSettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getAppUsage() async {
    try {
      final result =
          await _channel.invokeMethod<List<dynamic>>('getAppUsage');

      if (result == null) return [];

      return result.map((item) {
        return Map<String, dynamic>.from(item as Map);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> openDeviceSettings(String type) async {
    try {
      return await _channel.invokeMethod<bool>(
            'openDeviceSettings',
            {'type': type},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  String formatBytes(dynamic value) {
    final bytes = (value as num?)?.toDouble() ?? 0;

    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }

    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';
    }

    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  String formatDuration(dynamic value) {
    final milliseconds = (value as num?)?.toInt() ?? 0;
    final minutes = milliseconds ~/ 60000;
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours > 0) {
      return '$hours saat $remainingMinutes dakika';
    }

    return '$remainingMinutes dakika';
  }

  Future<bool> openWebsite(String address) async {
    var value = address.trim();

    if (value.isEmpty) return false;

    if (!value.startsWith('https://') &&
        !value.startsWith('http://')) {
      value = 'https://$value';
    }

    final uri = Uri.tryParse(value);
    if (uri == null) return false;

    try {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
