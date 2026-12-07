import 'package:flutter/material.dart';

import 'constants.dart';

/// Visual presentation metadata for a [ChairState] or [LinkState].
///
/// Per Section 6 (NFR3) and Version 1.1 (D9), colour is never the only
/// indicator of state: every state carries both a text label and an icon.
class StateVisual {
  const StateVisual({
    required this.label,
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
  });

  final String label;
  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;
}

/// Accessible high-contrast Material 3 theme and state visual tokens.
///
/// Meets Section 6 (NFR2 & NFR3) and Version 1.1 (D9):
/// - Controls at least 48 dp x 48 dp
/// - Body text at least 16 sp, headings at least 20 sp
/// - Text contrast >= 4.5:1 (WCAG AA)
abstract final class AppTheme {
  static const double minTouchTargetSize = 48.0;
  static const double minBodyFontSize = 16.0;
  static const double minHeadingFontSize = 20.0;

  static const Color primaryColor = Color(0xFF0D47A1); // >= 9:1 on white
  static const Color secondaryColor = Color(0xFF00695C); // >= 6.5:1 on white
  static const Color errorColor = Color(0xFFB71C1C); // >= 7:1 on white
  static const Color warningColor = Color(0xFF7F4000); // >= 7:1 on white
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color onSurfaceColor = Color(0xFF111827); // >= 17:1 on white
  static const Color subtleSurface = Color(0xFFF3F4F6);

  static ThemeData buildTheme() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: primaryColor,
      onPrimary: Colors.white,
      secondary: secondaryColor,
      onSecondary: Colors.white,
      error: errorColor,
      onError: Colors.white,
      surface: surfaceColor,
      onSurface: onSurfaceColor,
      surfaceContainerHighest: subtleSurface,
      onSurfaceVariant: Color(0xFF374151),
      outline: Color(0xFF4B5563),
    );

    const textTheme = TextTheme(
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: onSurfaceColor,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: onSurfaceColor,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: onSurfaceColor,
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: onSurfaceColor,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: onSurfaceColor,
      ),
      bodyMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: onSurfaceColor,
      ),
      labelLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: onSurfaceColor,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceColor,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(minTouchTargetSize, minTouchTargetSize),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(minTouchTargetSize, minTouchTargetSize),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(minTouchTargetSize, minTouchTargetSize),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minTouchTargetSize, minTouchTargetSize),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }

  /// Returns accessible label, icon, and high-contrast colours for [state].
  static StateVisual visualForChairState(ChairState state) {
    switch (state) {
      case ChairState.idle:
        return const StateVisual(
          label: 'IDLE',
          icon: Icons.event_seat,
          foregroundColor: secondaryColor,
          backgroundColor: Color(0xFFE0F2F1),
        );
      case ChairState.moving:
        return const StateVisual(
          label: 'MOVING',
          icon: Icons.directions_run,
          foregroundColor: primaryColor,
          backgroundColor: Color(0xFFE3F2FD),
        );
      case ChairState.slowing:
        return const StateVisual(
          label: 'SLOWING',
          icon: Icons.speed,
          foregroundColor: warningColor,
          backgroundColor: Color(0xFFFFF3E0),
        );
      case ChairState.stoppedStatic:
        return const StateVisual(
          label: 'STOPPED (OBSTACLE)',
          icon: Icons.pan_tool,
          foregroundColor: warningColor,
          backgroundColor: Color(0xFFFFF3E0),
        );
      case ChairState.estop:
        return const StateVisual(
          label: 'E-STOP',
          icon: Icons.emergency,
          foregroundColor: errorColor,
          backgroundColor: Color(0xFFFFEBEE),
        );
      case ChairState.dispatch:
        return const StateVisual(
          label: 'DISPATCHING',
          icon: Icons.navigation,
          foregroundColor: primaryColor,
          backgroundColor: Color(0xFFE3F2FD),
        );
      case ChairState.fault:
        return const StateVisual(
          label: 'FAULT',
          icon: Icons.error,
          foregroundColor: errorColor,
          backgroundColor: Color(0xFFFFEBEE),
        );
      case ChairState.unknown:
        return const StateVisual(
          label: 'UNKNOWN',
          icon: Icons.help_outline,
          foregroundColor: onSurfaceColor,
          backgroundColor: subtleSurface,
        );
    }
  }

  /// Returns accessible label, icon, and high-contrast colours for [linkState].
  static StateVisual visualForLinkState(LinkState linkState) {
    switch (linkState) {
      case LinkState.connected:
        return const StateVisual(
          label: 'Connected',
          icon: Icons.wifi,
          foregroundColor: secondaryColor,
          backgroundColor: Color(0xFFE0F2F1),
        );
      case LinkState.reconnecting:
        return const StateVisual(
          label: 'Reconnecting',
          icon: Icons.wifi_find,
          foregroundColor: warningColor,
          backgroundColor: Color(0xFFFFF3E0),
        );
      case LinkState.disconnected:
        return const StateVisual(
          label: 'Disconnected',
          icon: Icons.wifi_off,
          foregroundColor: errorColor,
          backgroundColor: Color(0xFFFFEBEE),
        );
    }
  }
}
