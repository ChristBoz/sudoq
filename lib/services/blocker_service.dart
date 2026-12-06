// SERVICES: the only code that talks to the outside world.
// This one controls the blocker: the Kotlin service that notices when a
// blocked app is opened and brings suDOq's puzzle to the front.
// It decides nothing; it passes the rules along and reports back.

import 'dart:convert';

import 'package:sudoq_usage/sudoq_usage.dart';

import '../models/focus_settings.dart';
import '../models/gate_info.dart';

/// One app the blocker should stop once its daily limit is reached.
class BlockRule {
  const BlockRule({required this.limitSeconds, this.extraSeconds = 0});

  /// The daily limit in seconds.
  final int limitSeconds;

  /// Demo-mode simulated time in seconds, counted on top of measured usage.
  final int extraSeconds;
}

/// An app the blocker just stopped.
class PendingGate {
  const PendingGate({required this.packageName, required this.reason});

  final String packageName;
  final GateReason reason;
}

abstract class BlockerService {
  /// Whether "Display over other apps" is granted. Without it Android
  /// does not allow the puzzle to be brought to the front.
  Future<bool> hasOverlayPermission();

  /// Opens the Android screen where that permission is granted.
  Future<void> openOverlaySettings();

  /// Whether battery optimisation is off for suDOq. When it is on, phones
  /// (Samsung especially) may stop the blocker in the background.
  Future<bool> isBatteryUnrestricted();

  /// Opens suDOq's page in Android settings, to change battery usage.
  Future<void> openBatterySettings();

  /// Tells the blocker what to watch. [enabled] false stops it.
  /// [rules] maps package name -> daily limit. [focus] is focus mode.
  Future<void> configure({
    required bool enabled,
    required int? historyStartMs,
    required Map<String, BlockRule> rules,
    required FocusSettings focus,
  });

  /// The app the blocker just stopped, or null. Asking clears it.
  Future<PendingGate?> takePendingGate();

  /// The puzzle was solved: let the app be used until the user leaves it,
  /// and bring it back to the front.
  Future<void> passGate(String packageName);

  /// The puzzle was refused: go to the phone's home screen.
  Future<void> goHome();
}

class AndroidBlockerService implements BlockerService {
  @override
  Future<bool> hasOverlayPermission() async {
    try {
      return await SudoqUsage.hasOverlayPermission();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> openOverlaySettings() async {
    try {
      await SudoqUsage.openOverlaySettings();
    } catch (_) {}
  }

  @override
  Future<bool> isBatteryUnrestricted() async {
    try {
      return await SudoqUsage.isBatteryUnrestricted();
    } catch (_) {
      return true; // not on Android: nothing can stop the blocker
    }
  }

  @override
  Future<void> openBatterySettings() async {
    try {
      await SudoqUsage.openBatterySettings();
    } catch (_) {}
  }

  @override
  Future<void> configure({
    required bool enabled,
    required int? historyStartMs,
    required Map<String, BlockRule> rules,
    required FocusSettings focus,
  }) async {
    final json = jsonEncode({
      'enabled': enabled,
      'historyStartMs': historyStartMs ?? 0,
      'apps': {
        for (final entry in rules.entries)
          entry.key: {
            'limitSeconds': entry.value.limitSeconds,
            'extraSeconds': entry.value.extraSeconds,
          },
      },
      'focus': focus.toJson(),
    });
    try {
      await SudoqUsage.configureBlocker(json);
    } catch (_) {
      // Not on Android: there is nothing to block.
    }
  }

  @override
  Future<PendingGate?> takePendingGate() async {
    try {
      final raw = await SudoqUsage.takePendingGate();
      if (raw == null) return null;
      return PendingGate(
        packageName: raw.packageName,
        reason: raw.reason == 'focus' ? GateReason.focus : GateReason.limit,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> passGate(String packageName) async {
    try {
      await SudoqUsage.passGate(packageName);
    } catch (_) {}
  }

  @override
  Future<void> goHome() async {
    try {
      await SudoqUsage.goHome();
    } catch (_) {}
  }
}
