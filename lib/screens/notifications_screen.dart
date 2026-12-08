
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _service = NotificationService();
  final FlutterTts _tts = FlutterTts();

  List<Map<String, dynamic>> _allNotifications = [];
  Set<String> _selectedApps = {};

  bool _hasPermission = false;
  bool _loading = true;
  bool _speaking = false;

  static const Color _purple = Color(0xFF8957FF);

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _tts.setLanguage('tr-TR');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);

    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });

    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speaking = false);
    });

    await _checkPermission();

    if (_hasPermission) {
      await _loadNotifications();
    } else {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkPermission() async {
    final permission = await _service.hasPermission();

    if (!mounted) return;

    setState(() {
      _hasPermission = permission;
    });
  }

  Future<void> _loadNotifications() async {
    if (mounted) setState(() => _loading = true);

    final notifications = await _service.getNotifications();
    final savedApps = await _service.getSelectedApps();

    final prefs = await SharedPreferences.getInstance();
    final configured =
        prefs.getBool('nexus_notification_filter_configured') ?? false;

    final availableApps = notifications
        .map((item) => item['packageName']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet();

    Set<String> selectedApps = savedApps;

    if (!configured) {
      selectedApps = availableApps;
      await _service.saveSelectedApps(selectedApps);
      await prefs.setBool(
        'nexus_notification_filter_configured',
        true,
      );
    }

    if (!mounted) return;

    setState(() {
      _allNotifications = notifications;
      _selectedApps = selectedApps;
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _visibleNotifications {
    return _service.filterNotifications(
      _allNotifications,
      _selectedApps,
    );
  }

  Map<String, String> get _availableApps {
    final result = <String, String>{};

    for (final notification in _allNotifications) {
      final packageName =
          notification['packageName']?.toString() ?? '';
      final appName =
          notification['appName']?.toString() ?? packageName;

      if (packageName.isNotEmpty) {
        result[packageName] = appName;
      }
    }

    return result;
  }

  Future<void> _toggleApp(
    String packageName,
    bool selected,
  ) async {
    setState(() {
      if (selected) {
        _selectedApps.add(packageName);
      } else {
        _selectedApps.remove(packageName);
      }
    });

    await _service.saveSelectedApps(_selectedApps);
  }

  Future<void> _openPermissionSettings() async {
    await _service.openPermissionSettings();

    await Future.delayed(const Duration(milliseconds: 700));

    await _checkPermission();

    if (_hasPermission) {
      await _loadNotifications();
    }
  }

  Future<void> _readNotification(
    Map<String, dynamic> notification,
  ) async {
    final title = notification['title']?.toString() ?? '';
    final message = notification['text']?.toString() ?? '';

    final content = [
      if (title.isNotEmpty) title,
      if (message.isNotEmpty) message,
    ].join('. ');

    if (content.isEmpty) return;

    await _tts.stop();

    if (!mounted) return;

    setState(() => _speaking = true);

    try {
      await _tts.speak(content);
    } catch (_) {
      if (mounted) setState(() => _speaking = false);
    }
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();

    if (mounted) {
      setState(() => _speaking = false);
    }
  }

  Future<void> _clearNotifications() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bildirimleri temizle?'),
        content: const Text(
          'Kaydedilmiş tüm bildirimler silinecek. '
          'Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _stopSpeaking();
    await _service.clearNotifications();
    await _loadNotifications();
  }

  String _formatDate(dynamic timestamp) {
    final milliseconds = timestamp is int
        ? timestamp
        : int.tryParse(timestamp.toString()) ?? 0;

    if (milliseconds <= 0) return '';

    final date =
        DateTime.fromMillisecondsSinceEpoch(milliseconds);
    final now = DateTime.now();

    final time =
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Bugün, $time';
    }

    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.year} $time';
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090B14),
      appBar: AppBar(
        title: const Text(
          'Bildirimler',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        actions: [
          if (_speaking)
            IconButton(
              tooltip: 'Sesli okumayı durdur',
              onPressed: _stopSpeaking,
              icon: const Icon(Icons.stop_circle_outlined),
            ),
          IconButton(
            tooltip: 'Yenile',
            onPressed: _loading ? null : _loadNotifications,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Bildirimleri temizle',
            onPressed: _allNotifications.isEmpty
                ? null
                : _clearNotifications,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_hasPermission
              ? _buildPermissionView()
              : _buildNotificationView(),
    );
  }

  Widget _buildPermissionView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.notifications_active_outlined,
              size: 72,
              color: _purple,
            ),
            const SizedBox(height: 20),
            const Text(
              'Bildirim erişimi gerekli',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'NEXUS AI bildirimlerini gösterebilmek için '
              'Android bildirim erişim iznine ihtiyaç duyuyor.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _openPermissionSettings,
              icon: const Icon(Icons.settings),
              label: const Text('Bildirim erişimini aç'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _purple,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationView() {
    final apps = _availableApps;
    final notifications = _visibleNotifications;

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      color: _purple,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Uygulama filtreleri'),
          const SizedBox(height: 10),
          if (apps.isEmpty)
            _infoCard(
              'Henüz bildirim alınmadı. Yeni bir bildirim '
              'geldiğinde uygulamalar burada görünecek.',
              Icons.info_outline,
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF151827),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: apps.entries.map((entry) {
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: _purple,
                    checkColor: Colors.white,
                    title: Text(
                      entry.value,
                      style: const TextStyle(color: Colors.white),
                    ),
                    value: _selectedApps.contains(entry.key),
                    onChanged: (value) {
                      _toggleApp(entry.key, value ?? false);
                    },
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _sectionTitle('Gelen bildirimler'),
              ),
              Text(
                '${notifications.length}',
                style: const TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (notifications.isEmpty)
            _infoCard(
              _allNotifications.isEmpty
                  ? 'Henüz kaydedilmiş bildirim yok.'
                  : 'Seçtiğin uygulamalardan bildirim bulunamadı.',
              Icons.notifications_none,
            )
          else
            ...notifications.map(_notificationCard),
          const SizedBox(height: 30),
          const Text(
            'Bildirim içerikleri cihazında saklanır. '
            'İstemediğin uygulamaların seçimini kaldırabilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white38,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _infoCard(String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF151827),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _notificationCard(
    Map<String, dynamic> notification,
  ) {
    final appName =
        notification['appName']?.toString() ??
        'Bilinmeyen uygulama';
    final title = notification['title']?.toString() ?? '';
    final message = notification['text']?.toString() ?? '';
    final date = _formatDate(notification['timestamp']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF151827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications,
                color: _purple,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appName,
                  style: const TextStyle(
                    color: _purple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                date,
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
          if (message.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _readNotification(notification),
              icon: const Icon(Icons.volume_up),
              label: const Text('Sesli oku'),
              style: TextButton.styleFrom(
                foregroundColor: _purple,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
