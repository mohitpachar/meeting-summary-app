import 'package:flutter/material.dart';
import 'record_tab.dart';
import 'recordings_tab.dart';
import 'projects_tab.dart';
import 'profile_tab.dart';
import '../services/auth_service.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int currentIndex = 0;
  int _recordingsRefreshKey = 0;

  void _onTabChanged(int index) {
    // Force recordings tab to reload when switching to it
    if (index == 2) {
      setState(() {
        currentIndex = index;
        _recordingsRefreshKey++;
      });
    } else {
      setState(() => currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: IndexedStack(
        index: currentIndex,
        children: [
          ProjectsTab(
            onRecordTap: () => _onTabChanged(1)),
          RecordTab(),
          RecordingsTab(key: ValueKey(_recordingsRefreshKey)),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: _onTabChanged,
        backgroundColor: const Color(0xFF0D0D14),
        indicatorColor: const Color(0xFF7C6EF7).withOpacity(0.2),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.folder_outlined, color: Color(0xFF8888A8)),
            selectedIcon: Icon(Icons.folder, color: Color(0xFF7C6EF7)),
            label: 'Projects',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_none, color: Color(0xFF8888A8)),
            selectedIcon: Icon(Icons.mic, color: Color(0xFF7C6EF7)),
            label: 'Record',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined, color: Color(0xFF8888A8)),
            selectedIcon: Icon(Icons.list_alt, color: Color(0xFF7C6EF7)),
            label: 'Recordings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, color: Color(0xFF8888A8)),
            selectedIcon: Icon(Icons.person, color: Color(0xFF7C6EF7)),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}