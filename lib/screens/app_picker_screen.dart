// SCREENS: UI only. Reads from state, passes taps to state.

import 'package:flutter/material.dart';

import '../models/installed_app.dart';
import '../state/app_state.dart';
import '../widgets/app_icon.dart';

/// Lets the user choose one app (for a new limit).
/// Returns the app, or null if nothing was chosen.
Future<InstalledApp?> pickApp(
  BuildContext context, {
  required String title,
  Set<String> exclude = const {},
}) {
  return Navigator.of(context).push<InstalledApp>(
    MaterialPageRoute(
      builder: (_) => AppPickerScreen(title: title, exclude: exclude),
    ),
  );
}

/// Lets the user tick several apps (for focus mode).
/// Returns the chosen package names, or null if cancelled.
Future<Set<String>?> pickApps(
  BuildContext context, {
  required String title,
  required Set<String> selected,
}) {
  return Navigator.of(context).push<Set<String>>(
    MaterialPageRoute(
      builder: (_) =>
          AppPickerScreen(title: title, multiple: true, selected: selected),
    ),
  );
}

/// The list of installed apps (FR02).
///
/// Entertainment and social apps are listed by default. Calls, messaging
/// and everything else only appear after switching on "Show all apps".
class AppPickerScreen extends StatefulWidget {
  const AppPickerScreen({
    super.key,
    required this.title,
    this.multiple = false,
    this.selected = const {},
    this.exclude = const {},
  });

  final String title;

  /// True: tick several apps, then "Done". False: tap one app.
  final bool multiple;

  /// Apps ticked at the start (multiple only).
  final Set<String> selected;

  /// Apps not offered, e.g. those that already have a limit.
  final Set<String> exclude;

  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  late final Set<String> _selected = {...widget.selected};
  bool _showAll = false;
  String _search = '';

  @override
  void initState() {
    super.initState();
    if (appState.installedApps == null) appState.loadInstalledApps();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final installed = appState.installedApps;
          if (installed == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (installed.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'The list of installed apps could not be read on this '
                  'device.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final query = _search.trim().toLowerCase();
          final apps = [
            for (final app in installed)
              if (!widget.exclude.contains(app.packageName) &&
                  // Ticked apps always stay visible so they can be unticked.
                  (_showAll ||
                      app.suggested ||
                      _selected.contains(app.packageName)) &&
                  (query.isEmpty || app.name.toLowerCase().contains(query)))
                app,
          ];

          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search apps',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) => setState(() => _search = value),
                ),
              ),
              SwitchListTile(
                title: const Text('Show all apps'),
                subtitle: const Text(
                  'Calls and messaging apps are hidden unless this is on',
                ),
                value: _showAll,
                onChanged: (value) => setState(() => _showAll = value),
              ),
              const Divider(height: 1),
              if (apps.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No apps to show. Switch on "Show all apps" to pick '
                    'from everything installed.',
                  ),
                ),
              for (final app in apps)
                if (widget.multiple)
                  CheckboxListTile(
                    secondary: AppIcon(
                      icon: appState.iconFor(app.packageName),
                      name: app.name,
                    ),
                    title: Text(app.name),
                    value: _selected.contains(app.packageName),
                    onChanged: (value) => setState(() {
                      value == true
                          ? _selected.add(app.packageName)
                          : _selected.remove(app.packageName);
                    }),
                  )
                else
                  ListTile(
                    leading: AppIcon(
                      icon: appState.iconFor(app.packageName),
                      name: app.name,
                    ),
                    title: Text(app.name),
                    onTap: () => Navigator.of(context).pop(app),
                  ),
            ],
          );
        },
      ),
      bottomNavigationBar: widget.multiple
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_selected),
                  child: const Text('Done'),
                ),
              ),
            )
          : null,
    );
  }
}
