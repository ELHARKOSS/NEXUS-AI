
import 'package:flutter/material.dart';

import 'screens/chat_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/memory_screen.dart';
import 'screens/notifications_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NexusAIApp());
}

class NexusAIApp extends StatelessWidget {
  const NexusAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NEXUS AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090B18),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7545FF),
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF090B18),
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const NexusMainScreen(),
    );
  }
}

class NexusMainScreen extends StatefulWidget {
  const NexusMainScreen({super.key});

  @override
  State<NexusMainScreen> createState() => _NexusMainScreenState();
}

class _NexusMainScreenState extends State<NexusMainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    ChatScreen(),
    TasksScreen(),
    MemoryScreen(),
    NotificationsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        height: 70,
        backgroundColor: const Color(0xFF111326),
        indicatorColor:
            const Color(0xFF7545FF).withOpacity(0.25),
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Sohbet',
          ),
          NavigationDestination(
            icon: Icon(Icons.task_alt),
            selectedIcon: Icon(Icons.task_alt),
            label: 'Görevler',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_outlined),
            selectedIcon: Icon(Icons.psychology),
            label: 'Hafıza',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none),
            selectedIcon: Icon(Icons.notifications),
            label: 'Bildirimler',
          ),
        ],
      ),
    );
  }
}
