import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sensor_provider.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'solutions_screen.dart';
import 'settings_screen.dart';
import '../l10n/app_translations.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final List<Widget> _screens = [
    const DashboardScreen(),
    const HistoryScreen(),
    const SolutionsScreen(), // Repurposed as Buzzer Screen
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final navProvider = Provider.of<SensorProvider>(context);
    final currentIndex = navProvider.currentTabIndex;

    final t = AppTranslations.of(context);

    return Scaffold(
      body: _screens[currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).bottomNavigationBarTheme.backgroundColor,
          border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05), width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: (index) => navProvider.setTabIndex(index),
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.dashboard_rounded),
              label: t.get('dashboard'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.history_rounded),
              label: t.get('history'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.notifications_active_rounded),
              label: 'Buzzer',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.settings_rounded),
              label: t.get('settings'),
            ),
          ],
        ),
      ),
    );
  }
}