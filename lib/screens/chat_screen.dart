
import 'package:flutter/material.dart';

import '../models/chat_model.dart';
import '../services/ai_service.dart';
import '../services/chat_storage_service.dart';
import '../services/device_service.dart';
import '../services/memory_service.dart';
import '../services/voice_service.dart';
import '../widgets/chat_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final AiService _ai = AiService();
  final ChatStorageService _storage = ChatStorageService();
  final MemoryService _memory = MemoryService();
  final VoiceService _voice = VoiceService();
  final DeviceService _device = DeviceService();

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<NexusChat> _chats = [];
  NexusChat? _currentChat;

  bool _loading = true;
  bool _sending = false;
  bool _listening = false;
  bool _speakReplies = false;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  Future<void> _loadChats() async {
    final chats = await _storage.loadChats();

    if (!mounted) return;

    setState(() {
      _chats = chats;

      if (_chats.isNotEmpty) {
        _currentChat = _chats.first;
      } else {
        final now = DateTime.now();

        final chat = NexusChat(
          id: now.microsecondsSinceEpoch.toString(),
          title: 'Yeni sohbet',
          createdAt: now,
          updatedAt: now,
        );

        _chats.add(chat);
        _currentChat = chat;
      }

      _loading = false;
    });

    await _saveChats();
  }

  Future<void> _saveChats() async {
    await _storage.saveChats(_chats);
  }

  void _createChat({bool save = true}) {
    final now = DateTime.now();

    final chat = NexusChat(
      id: now.microsecondsSinceEpoch.toString(),
      title: 'Yeni sohbet',
      createdAt: now,
      updatedAt: now,
    );

    setState(() {
      _chats.insert(0, chat);
      _currentChat = chat;
    });

    if (save) {
      _saveChats();
    }
  }

  Future<void> _selectChat(NexusChat chat) async {
    setState(() {
      _currentChat = chat;
    });

    Navigator.pop(context);
  }

  Future<void> _renameChat(NexusChat chat) async {
    final controller = TextEditingController(text: chat.title);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF191B30),
        title: const Text(
          'Sohbeti yeniden adlandır',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Sohbet adı',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (!mounted) return;

    if (result != null && result.isNotEmpty) {
      setState(() {
        chat.title = result;
      });

      await _saveChats();
    }
  }

  Future<void> _deleteChat(NexusChat chat) async {
    setState(() {
      _chats.removeWhere((item) => item.id == chat.id);

      if (_currentChat?.id == chat.id) {
        if (_chats.isNotEmpty) {
          _currentChat = _chats.first;
        } else {
          final now = DateTime.now();

          final newChat = NexusChat(
            id: now.microsecondsSinceEpoch.toString(),
            title: 'Yeni sohbet',
            createdAt: now,
            updatedAt: now,
          );

          _chats.add(newChat);
          _currentChat = newChat;
        }
      }
    });

    await _saveChats();
  }

  void _showChatList() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111326),
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Sohbet geçmişi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _createChat();
                        },
                        icon: const Icon(
                          Icons.add_circle,
                          color: Color(0xFFAA8CFF),
                          size: 28,
                        ),
                        tooltip: 'Yeni sohbet',
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white12),
                Expanded(
                  child: ListView.builder(
                    itemCount: _chats.length,
                    itemBuilder: (context, index) {
                      final chat = _chats[index];

                      return ListTile(
                        leading: const Icon(
                          Icons.chat_bubble_outline,
                          color: Color(0xFFAA8CFF),
                        ),
                        title: Text(
                          chat.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          '${chat.messages.length} mesaj',
                          style: const TextStyle(color: Colors.white38),
                        ),
                        onTap: () => _selectChat(chat),
                        trailing: PopupMenuButton<String>(
                          color: const Color(0xFF252744),
                          icon: const Icon(
                            Icons.more_vert,
                            color: Colors.white70,
                          ),
                          onSelected: (value) {
                            if (value == 'rename') {
                              _renameChat(chat);
                            } else if (value == 'delete') {
                              _deleteChat(chat);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text(
                                'Yeniden adlandır',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Sohbeti sil',
                                style: TextStyle(color: Colors.redAccent),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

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

  String? _getLocalTimeAnswer(String text) {
    final value = _normalize(text);
    final now = DateTime.now();

    const weekdays = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];

    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    final date =
        '${now.day.toString().padLeft(2, '0')}.'
        '${now.month.toString().padLeft(2, '0')}.'
        '${now.year}';

    final day = weekdays[now.weekday - 1];

    if (value.contains('saat kac') ||
        value.contains('su an saat') ||
        value.contains('simdi saat')) {
      return 'Şu an saat $time.';
    }

    if (value.contains('bugun gunlerden') ||
        value.contains('hangi gun') ||
        value.contains('bugun ne gunu')) {
      return 'Bugün $day, tarih $date.';
    }

    if (value.contains('bugunun tarihi') ||
        value.contains('bugun tarih') ||
        value.contains('tarih kac') ||
        value == 'tarih') {
      return 'Bugünün tarihi $date, $day.';
    }

    return null;
  }

  
String? _getDeviceCommand(String text) {
  final value = _normalize(text)
      .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // Pil ve şarj durumu
  if (value.contains('pil durum') ||
      value.contains('pil yuzde') ||
      value.contains('pil seviy') ||
      value.contains('sarjim') ||
      value.contains('sarj durum') ||
      value.contains('sarj seviy') ||
      value.contains('sarj yuzde') ||
      value.contains('batarya durum') ||
      value.contains('batarya yuzde') ||
      value.contains('bataryam') ||
      value.contains('ne kadar pil')) {
    return 'battery';
  }

  // RAM bilgisi
  if (value.contains('ram') ||
      value.contains('bellek kullanim') ||
      value.contains('bellek durum')) {
    return 'ram';
  }

  // Depolama bilgisi
  if (value.contains('depolama') ||
      value.contains('bos alan') ||
      value.contains('hafiza durum') ||
      value.contains('telefon hafiza') ||
      value.contains('ne kadar alan')) {
    return 'storage';
  }

  // Uygulama kullanım raporu
  if (value.contains('uygulama kullanim') ||
      value.contains('uygulamalarimin kullanim') ||
      value.contains('en cok kullandigim uygulama') ||
      value.contains('en fazla kullandigim uygulama') ||
      value.contains('en cok kullanilan uygulama') ||
      value.contains('en fazla kullanilan uygulama') ||
      value.contains('en cok hangi uygulama') ||
      value.contains('hangi uygulamalari kullandim') ||
      value.contains('hangi uygulamalari kullaniyorum') ||
      value.contains('uygulamalarimi ne kadar kullandim') ||
      value.contains('ekran suresi') ||
      value.contains('telefonu ne kadar kullandim')) {
    return 'usage';
  }

  // Wi-Fi ayarları
  if (value.contains('wifi ayar') ||
      value.contains('wi fi ayar') ||
      value.contains('wifi ac')) {
    return 'wifi';
  }

  // Bluetooth ayarları
  if (value.contains('bluetooth ayar') ||
      value.contains('bluetooth ac')) {
    return 'bluetooth';
  }

  // Ses ayarları
  if (value.contains('ses ayar') ||
      value.contains('ses duzey') ||
      value.contains('ses seviy')) {
    return 'sound';
  }

  // Ekran ayarları
  if (value.contains('ekran ayar') ||
      value.contains('parlaklik ayar') ||
      value.contains('goruntu ayar')) {
    return 'display';
  }

  return null;
}


  // Nullable Map desteği: getDeviceInfo() null döndürebilir.
  dynamic _firstValue(
    Map<String, dynamic>? data,
    List<String> keys,
  ) {
    if (data == null) return null;

    for (final key in keys) {
      final value = data[key];

      if (value != null) {
        return value;
      }
    }

    return null;
  }

  Future<String> _runDeviceCommand(String command) async {
    try {
      if (command == 'battery') {
        final info = await _device.getDeviceInfo();

        final level = _firstValue(
          info,
          ['batteryPercent', 'batteryLevel', 'battery', 'batteryPercentage'],
        );

        final charging = _firstValue(
          info,
          ['isCharging', 'charging'],
        );

        if (level == null) {
          return 'Pil bilgisine şu anda erişemedim.';
        }

        final chargingText = charging == true
            ? 'Telefon şu anda şarj oluyor.'
            : 'Telefon şu anda şarj olmuyor.';

        return 'Pil seviyen yüzde $level. $chargingText';
      }

      if (command == 'ram') {
        final info = await _device.getDeviceInfo();

        final total = _firstValue(
          info,
          ['totalRam', 'totalMemory', 'ramTotal'],
        );

        final used = _firstValue(
          info,
          ['usedRam', 'usedMemory', 'ramUsed'],
        );

        final free = _firstValue(
          info,
          ['availableRam', 'freeRam', 'availableMemory', 'ramFree'],
        );

        if (total == null) {
          return 'RAM bilgisine şu anda erişemedim.';
        }

        return 'RAM bilgilerin:\n'
            'Toplam RAM: ${_device.formatBytes(total)}\n'
            'Kullanılan RAM: ${_device.formatBytes(used)}\n'
            'Boş RAM: ${_device.formatBytes(free)}';
      }

      if (command == 'storage') {
        final info = await _device.getDeviceInfo();

        final total = _firstValue(
          info,
          ['totalStorage', 'storageTotal'],
        );

        final used = _firstValue(
          info,
          ['usedStorage', 'storageUsed'],
        );

        final free = _firstValue(
          info,
          ['freeStorage', 'storageFree'],
        );

        if (total == null) {
          return 'Depolama bilgisine şu anda erişemedim.';
        }

        return 'Depolama bilgilerin:\n'
            'Toplam alan: ${_device.formatBytes(total)}\n'
            'Kullanılan alan: ${_device.formatBytes(used)}\n'
            'Boş alan: ${_device.formatBytes(free)}';
      }

      if (command == 'usage') {
        final hasAccess = await _device.hasUsageAccess();

        if (!hasAccess) {
          await _device.openUsageAccessSettings();

          return 'Uygulama kullanım bilgilerini görebilmem için '
              'NEXUS AI uygulamasına kullanım erişimi vermen gerekiyor. '
              'Açılan ayarlardan NEXUS AI için izni etkinleştir. '
              'Sonra aynı komutu tekrar söyle.';
        }

        final usage = await _device.getAppUsage();

        if (usage.isEmpty) {
          return 'Son 24 saate ait uygulama kullanım bilgisi bulamadım.';
        }

        final results = usage.take(5).map((item) {
          final name = _firstValue(
            item,
            ['name', 'appName', 'label'],
          )?.toString() ?? 'Bilinmeyen uygulama';

          final time = _firstValue(
            item,
            [
             'totalTimeInForeground',
                'usageMillis',
                'usageTime',
                'usageTimeMillis',
                'timeInForeground',
                'duration',
            ],
          );

          return '$name: ${_device.formatDuration(time)}';
        }).join('\n');

        return 'Son 24 saatte en çok kullanılan uygulamaların:\n'
            '$results';
      }

      const settingNames = {
        'wifi': 'Wi-Fi',
        'bluetooth': 'Bluetooth',
        'sound': 'Ses',
        'display': 'Ekran',
      };

      if (settingNames.containsKey(command)) {
        final opened = await _device.openDeviceSettings(command);

        if (opened) {
          return '${settingNames[command]} ayarları açıldı.';
        }

        return '${settingNames[command]} ayarları açılamadı.';
      }

      return 'Bu cihaz komutunu anlayamadım.';
    } catch (e) {
      return 'Cihaz bilgilerini alırken bir hata oluştu: $e';
    }
  }

  String? _getAppCommand(String text) {
    var value = _normalize(text);

    value = value
        .replaceAll(RegExp(r"['’]"), '')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (value.isEmpty) return null;

    const openWords = {
      'ac',
      'acsana',
      'baslat',
      'baslatsana',
      'gir',
      'girsene',
      'calistir',
      'calistirsana',
      'acar',
    };

    final words = value.split(' ');

    final wantsToOpen = words.any(
          (word) => openWords.contains(word),
        ) ||
        value.contains('uygulamasini ac') ||
        value.contains('uygulamayi ac');

    if (!wantsToOpen) return null;

    const ignoredWords = {
      'nexus',
      'ai',
      'lutfen',
      'bana',
      'uygulamasini',
      'uygulamayi',
      'uygulama',
      'uygulamaya',
      'uygulamasina',
      'ac',
      'acsana',
      'baslat',
      'baslatsana',
      'gir',
      'girsene',
      'calistir',
      'calistirsana',
      'acar',
      'misin',
      'musun',
      'mi',
      'mu',
      'hemen',
    };

    final appWords = <String>[];

    for (var word in words) {
      if (ignoredWords.contains(word)) continue;

      const suffixes = [
        'sini',
        'sina',
        'suna',
        'sunu',
        'yi',
        'yu',
        'ya',
        'ye',
        'u',
        'i',
        'a',
        'e',
      ];

      if (word.length > 3) {
        for (final suffix in suffixes) {
          if (word.endsWith(suffix) &&
              word.length - suffix.length >= 3) {
            word = word.substring(
              0,
              word.length - suffix.length,
            );
            break;
          }
        }
      }

      if (word.isNotEmpty) {
        appWords.add(word);
      }
    }

    if (appWords.isEmpty) return null;

    return appWords.join(' ');
  }

  Future<String> _openRequestedApp(String command) async {
    final apps = await _device.getInstalledApps();

    if (apps.isEmpty) {
      return 'Telefondaki uygulama listesine erişemedim.';
    }

    final requestedName = _normalize(command);

    final exactMatches = apps.where((app) {
      return _normalize(app['name'] ?? '') == requestedName;
    }).toList();

    if (exactMatches.length == 1) {
      final opened = await _device.openApp(
        exactMatches.first['name']!,
      );

      return opened
          ? '${exactMatches.first['name']} açıldı.'
          : '${exactMatches.first['name']} açılamadı.';
    }

    final matches = apps.where((app) {
      final appName = _normalize(app['name'] ?? '');
      return appName.contains(requestedName);
    }).toList();

    if (matches.length == 1) {
      final opened = await _device.openApp(
        matches.first['name']!,
      );

      return opened
          ? '${matches.first['name']} açıldı.'
          : '${matches.first['name']} açılamadı.';
    }

    if (matches.length > 1) {
      final names = matches
          .take(5)
          .map((app) => app['name'])
          .join(', ');

      return 'Birden fazla uygulama eşleşti: $names. '
          'Hangisini açmamı istediğini belirtir misin?';
    }

    final reverseMatches = apps.where((app) {
      final appName = _normalize(app['name'] ?? '');
      return appName.isNotEmpty &&
          requestedName.contains(appName);
    }).toList();

    if (reverseMatches.length == 1) {
      final opened = await _device.openApp(
        reverseMatches.first['name']!,
      );

      return opened
          ? '${reverseMatches.first['name']} açıldı.'
          : '${reverseMatches.first['name']} açılamadı.';
    }

    return '"$command" adında bir uygulama bulamadım. '
        'Uygulamanın yüklü ve başlatılabilir olduğundan emin ol.';
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();

    if (text.isEmpty || _sending || _currentChat == null) {
      return;
    }

    final chat = _currentChat!;
    final previousMessages = List<ChatMessage>.from(chat.messages);

    _controller.clear();

    final userMessage = ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    setState(() {
      chat.messages.add(userMessage);
      chat.updatedAt = DateTime.now();
      _sending = true;

      if (chat.messages.length == 1 && chat.title == 'Yeni sohbet') {
        chat.title = text.length > 28
            ? '${text.substring(0, 28)}...'
            : text;
      }
    });

    await _saveChats();
    _scrollToBottom();

    try {
      final timeAnswer = _getLocalTimeAnswer(text);
      final deviceCommand = _getDeviceCommand(text);
      final appCommand = _getAppCommand(text);

      String answer;

      if (timeAnswer != null) {
        answer = timeAnswer;
      } else if (deviceCommand != null) {
        answer = await _runDeviceCommand(deviceCommand);
      } else if (appCommand != null) {
        answer = await _openRequestedApp(appCommand);
      } else {
        final memoryText = await _memory.getMemoryText();

        answer = await _ai.sendMessage(
          history: previousMessages
              .map((message) => {
                    'isUser': message.isUser,
                    'text': message.text,
                  })
              .toList(),
          message: text,
          memory: memoryText,
        );
      }

      if (!mounted) return;

      final aiMessage = ChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: answer,
        isUser: false,
        timestamp: DateTime.now(),
      );

      setState(() {
        chat.messages.add(aiMessage);
        chat.updatedAt = DateTime.now();
        _sending = false;
      });

      await _saveChats();
      _scrollToBottom();

      if (_speakReplies) {
        await _voice.speak(answer);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        chat.messages.add(
          ChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            text: 'Bir hata oluştu: $e',
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );

        _sending = false;
      });

      await _saveChats();
      _scrollToBottom();
    }
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _voice.stopListening();

      if (mounted) {
        setState(() => _listening = false);
      }

      return;
    }

    final started = await _voice.startListening(
      onResult: (text) {
        if (mounted) {
          setState(() {
            _controller.text = text;
            _controller.selection = TextSelection.fromPosition(
              TextPosition(offset: text.length),
            );
          });
        }
      },
      onDone: () {
        if (mounted) {
          setState(() => _listening = false);
        }
      },
    );

    if (mounted) {
      setState(() => _listening = started);

      if (!started) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Mikrofon kullanılamadı. İzinleri kontrol et.',
            ),
          ),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _voice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = _currentChat;

    return Scaffold(
      backgroundColor: const Color(0xFF090B18),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090B18),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'NEXUS AI',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              chat?.title ?? 'Kişisel asistanın',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _showChatList,
            icon: const Icon(
              Icons.history,
              color: Color(0xFFAA8CFF),
            ),
            tooltip: 'Sohbet geçmişi',
          ),
          IconButton(
            onPressed: _createChat,
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Yeni sohbet',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: chat == null || chat.messages.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome,
                                  color: Color(0xFFAA8CFF),
                                  size: 58,
                                ),
                                SizedBox(height: 18),
                                Text(
                                  'Merhaba, ben NEXUS AI',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 9),
                                Text(
                                  'Bugün sana nasıl yardımcı olabilirim?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.only(
                            top: 12,
                            bottom: 18,
                          ),
                          itemCount: chat.messages.length,
                          itemBuilder: (context, index) {
                            return ChatBubble(
                              message: chat.messages[index],
                            );
                          },
                        ),
                ),
                if (_sending)
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFAA8CFF),
                          ),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'NEXUS düşünüyor...',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                  decoration: const BoxDecoration(
                    color: Color(0xFF111326),
                    border: Border(
                      top: BorderSide(color: Colors.white10),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _speakReplies = !_speakReplies;
                            });
                          },
                          tooltip: 'Sesli yanıt',
                          icon: Icon(
                            _speakReplies
                                ? Icons.volume_up
                                : Icons.volume_off,
                            color: _speakReplies
                                ? const Color(0xFFAA8CFF)
                                : Colors.white54,
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            minLines: 1,
                            maxLines: 5,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'NEXUS AI’a bir şey sor...',
                              hintStyle: const TextStyle(
                                color: Colors.white38,
                                fontSize: 14,
                              ),
                              filled: true,
                              fillColor: const Color(0xFF20223A),
                              contentPadding:
                                  const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        const SizedBox(width: 5),
                        IconButton(
                          onPressed: _toggleListening,
                          tooltip: 'Sesle yaz',
                          icon: Icon(
                            _listening ? Icons.mic : Icons.mic_none,
                            color: _listening
                                ? Colors.redAccent
                                : const Color(0xFFAA8CFF),
                          ),
                        ),
                        IconButton(
                          onPressed: _sending ? null : _sendMessage,
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF7545FF),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.send_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
