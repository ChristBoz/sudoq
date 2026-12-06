import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  test('no warning while nothing is being blocked', () async {
    final t = TestApp()..blocker.batteryUnrestricted = false;
    await t.state.completeOnboarding();
    await t.state.refresh();
    expect(t.state.batteryUnrestricted, isFalse);
    expect(t.state.batteryRisk, isFalse);
  });

  test('warns once a limit exists and the battery saver is on', () async {
    final t = TestApp()..blocker.batteryUnrestricted = false;
    await t.trackVideo(limit: 45);
    await t.state.refresh();
    expect(t.state.batteryRisk, isTrue);

    await t.state.openBatterySettings();
    expect(t.blocker.batterySettingsOpened, isTrue);

    t.blocker.batteryUnrestricted = true; // user set it to Unrestricted
    await t.state.refresh();
    expect(t.state.batteryRisk, isFalse);
  });

  test('focus apps alone also count as blocking', () async {
    final t = TestApp()..blocker.batteryUnrestricted = false;
    await t.state.completeOnboarding();
    await t.state.setFocusApp('app.video', true);
    await t.state.refresh();
    expect(t.state.batteryRisk, isTrue);
  });

  test('no warning while paused or with the Sudoku requirement off', () async {
    final t = TestApp()..blocker.batteryUnrestricted = false;
    await t.trackVideo(limit: 45);
    await t.state.refresh();

    await t.state.setMonitoringPaused(true);
    expect(t.state.batteryRisk, isFalse);

    await t.state.setMonitoringPaused(false);
    await t.state.setBlockingEnabled(false);
    expect(t.state.batteryRisk, isFalse);
  });
}
