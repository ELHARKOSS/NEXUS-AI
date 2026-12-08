
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static const MethodChannel _channel = MethodChannel('nexus/device');

  static const String _filterKey = 'nexus_notification_app_filters';

  Future<bool> hasPermission() async {
    try {
      return await _channel.invokeMethod<bool>(
            'hasNotificationAccess',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openPermissionSettings() async {
    try {
      return await _channel.invokeMethod<bool>(
            'openNotificationAccessSettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getNotifications() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getNotifications',
      );

      if (result == null) return [];

      return result.map((item) {
        return Map<String, dynamic>.from(item as Map);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> clearNotifications() async {
    try {
      return await _channel.invokeMethod<bool>(
            'clearNotifications',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<Set<String>> getSelectedApps() async {
    final prefs = await SharedPreferences.getInstance();

    return (prefs.getStringList(_filterKey) ?? []).toSet();
  }

  Future<Map<String, dynamic>> getNotificationSettings() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getNotificationSettings',
      );

      if (result == null) {
        return {
          'autoReadEnabled': false,
          'onlyWhenScreenOff': true,
        };
      }

      return Map<String, dynamic>.from(result);
    } catch (_) {
      return {
        'autoReadEnabled': false,
        'onlyWhenScreenOff': true,
      };
    }
  }

  Future<void> saveNotificationSettings({
    required Set<String> selectedApps,
    required bool autoReadEnabled,
    required bool onlyWhenScreenOff,
    bool filterConfigured = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      _filterKey,
      selectedApps.toList(),
    );

    await _channel.invokeMethod<bool>(
      'setNotificationSettings',
      {
        'selectedApps': selectedApps.toList(),
        'filterConfigured': filterConfigured,
        'autoReadEnabled': autoReadEnabled,
        'onlyWhenScreenOff': onlyWhenScreenOff,
      },
    );
  }

  Future<void> saveSelectedApps(Set<String> apps) async {
    final settings = await getNotificationSettings();

    await saveNotificationSettings(
      selectedApps: apps,
      autoReadEnabled: settings['autoReadEnabled'] == true,
      onlyWhenScreenOff: settings['onlyWhenScreenOff'] != false,
    );
  }

  List<Map<String, dynamic>> filterNotifications(
    List<Map<String, dynamic>> notifications,
    Set<String> selectedApps,
  ) {
    if (selectedApps.isEmpty) return [];

    return notifications.where((notification) {
      final packageName =
          notification['packageName']?.toString() ?? '';

      return selectedApps.contains(packageName);
    }).toList();
  }
}
