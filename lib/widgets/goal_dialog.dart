// WIDGETS: small reusable UI pieces. They only display what they are given
// and report results back. They never touch state or services.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/goal_validation.dart';
import '../logic/time_format.dart';

/// Asks for a daily limit as hours, minutes and seconds.
///
/// Returns the new limit in seconds, or null if the user cancelled.
/// Invalid input blocks saving and shows a message (AC05).
///
/// [currentLimit] and [suggestion] are in seconds. When a suggestion is
/// given, it is offered as an optional starting point based on
/// [averageMinutes] over [observedDays] days (FR05).
Future<int?> showGoalDialog(
  BuildContext context, {
  required String appName,
  int? currentLimit,
  int? suggestion,
  int averageMinutes = 0,
  int observedDays = 0,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _GoalDialog(
      appName: appName,
      currentLimit: currentLimit,
      suggestion: suggestion,
      averageMinutes: averageMinutes,
      observedDays: observedDays,
    ),
  );
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog({
    required this.appName,
    required this.currentLimit,
    required this.suggestion,
    required this.averageMinutes,
    required this.observedDays,
  });

  final String appName;
  final int? currentLimit;
  final int? suggestion;
  final int averageMinutes;
  final int observedDays;

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  final _hours = TextEditingController();
  final _minutes = TextEditingController();
  final _seconds = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    final current = widget.currentLimit;
    if (current != null) _fill(current);
  }

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    _seconds.dispose();
    super.dispose();
  }

  /// Puts [total] seconds into the three boxes.
  void _fill(int total) {
    _hours.text = '${total ~/ 3600}';
    _minutes.text = '${total % 3600 ~/ 60}';
    _seconds.text = '${total % 60}';
  }

  void _save() {
    final error = validateDuration(_hours.text, _minutes.text, _seconds.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context)
        .pop(durationSeconds(_hours.text, _minutes.text, _seconds.text));
  }

  Widget _box(
    TextEditingController controller,
    String label, {
    bool first = false,
    bool last = false,
  }) {
    // The label sits above the box rather than inside its border: inside,
    // "Minutes" and "Seconds" were cut off on phones with larger text.
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.visible,
            softWrap: false,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          TextField(
            key: ValueKey('limit-$label'),
            controller: controller,
            autofocus: first,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            textInputAction: last ? TextInputAction.done : TextInputAction.next,
            // Digits only (and a minus sign, so it can be refused with a
            // message).
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
            ],
            maxLength: 3,
            decoration: InputDecoration(
              hintText: '0',
              counterText: '',
              semanticCounterText: label,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: last ? (_) => _save() : null,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = widget.suggestion;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text('Daily limit for ${widget.appName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _box(_hours, 'Hours', first: true),
                const SizedBox(width: 8),
                _box(_minutes, 'Minutes'),
                const SizedBox(width: 8),
                _box(_seconds, 'Seconds', last: true),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (suggestion != null) ...[
              const SizedBox(height: 16),
              Text(
                'Over the last ${widget.observedDays} days you used this '
                'app about ${formatDuration(widget.averageMinutes * 60)} a '
                'day. ${formatDuration(suggestion)} could be a starting '
                'point. It is only a suggestion: choose what fits you.',
              ),
              TextButton(
                onPressed: () => setState(() {
                  _fill(suggestion);
                  _error = null;
                }),
                child: Text('Use ${formatDuration(suggestion)}'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
