// SCREENS: UI only. Reads from state, passes taps to state.

import 'package:flutter/material.dart';

import 'focus_tab.dart';
import 'limits_tab.dart';
import 'overview_tab.dart';
import 'settings_tab.dart';

/// The main screen: four tabs along the bottom.
///
///  Overview  today's screen time, the week, and every app used
///  Limits    daily limits per app
///  Focus     block chosen apps during a time window
///  Settings  permissions and options
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _titles = ['Screen time', 'Limits', 'Focus mode', 'Settings'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_tab])),
      // IndexedStack keeps each tab's scroll position when switching.
      body: IndexedStack(
        index: _tab,
        children: const [OverviewTab(), LimitsTab(), FocusTab(), SettingsTab()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Limits',
          ),
          NavigationDestination(
            icon: Icon(Icons.do_not_disturb_on_outlined),
            selectedIcon: Icon(Icons.do_not_disturb_on),
            label: 'Focus',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
