import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'screens/connection_screen.dart';
import 'screens/control_screen.dart';
import 'screens/dispatch_screen.dart';
import 'screens/status_screen.dart';
import 'state/chair_registry.dart';
import 'widgets/link_banner.dart';

/// Root widget for the SafeAssist Caregiver App.
class SafeAssistApp extends StatelessWidget {
  const SafeAssistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChairRegistry(),
      child: MaterialApp(
        title: 'SafeAssist',
        theme: AppTheme.buildTheme(),
        home: const MainNavigationShell(),
      ),
    );
  }
}

/// Four-tab navigation shell with active chair header and persistent link banner.
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;

  static const List<Widget> _screens = [
    ConnectionScreen(),
    ControlScreen(),
    DispatchScreen(),
    StatusScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final registry = context.watch<ChairRegistry>();
    final activeChair = registry.activeChair;
    final linkState = activeChair?.linkState ?? LinkState.disconnected;
    final chairLabel = activeChair != null
        ? 'Active: ${activeChair.name}'
        : 'No active chair';
    final stoppedNotification = registry.lastStoppedNotification;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SafeAssist'),
            Text(
              registry.isDemoMode
                  ? '$chairLabel  •  DEMO / SIMULATED'
                  : chairLabel,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          LinkBanner(linkState: linkState),
          if (stoppedNotification != null)
            MaterialBanner(
              backgroundColor: const Color(0xFFFFF3E0),
              leading: const Icon(
                Icons.notifications_active,
                color: AppTheme.warningColor,
              ),
              content: Text(
                stoppedNotification,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.warningColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: registry.clearStoppedNotification,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(child: _screens[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.link), label: 'Connect'),
          NavigationDestination(icon: Icon(Icons.gamepad), label: 'Control'),
          NavigationDestination(
            icon: Icon(Icons.navigation),
            label: 'Dispatch',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart),
            label: 'Status',
          ),
        ],
      ),
    );
  }
}
