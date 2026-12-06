// WIDGETS: small reusable UI pieces. They only display what they are given
// and report taps through callbacks.

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../logic/time_format.dart';
import 'app_icon.dart';

/// One app in a usage list: icon, name, time and a bar showing its share.
class UsageRow extends StatelessWidget {
  const UsageRow({
    super.key,
    required this.name,
    required this.icon,
    required this.seconds,
    required this.share,
    this.limitSeconds,
    this.onTap,
  });

  final String name;
  final Future<Uint8List?> icon;

  /// Time used in seconds, or null when there is no reading (a dash).
  final int? seconds;

  /// Length of the bar, 0.0 to 1.0.
  final double share;

  /// The app's daily limit in seconds, if it has one.
  final int? limitSeconds;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final limit = limitSeconds;
    final used = seconds;
    final reached = limit != null && used != null && used >= limit;
    final time = used == null ? '—' : _usedText(used, limit);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            AppIcon(icon: icon, name: name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        limit == null
                            ? time
                            : '$time / ${formatDuration(limit)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: reached ? theme.colorScheme.error : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: share.clamp(0.0, 1.0),
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(3),
                      color: reached ? theme.colorScheme.error : null,
                    ),
                  ),
                  // Said in words as well as by colour (NFR05).
                  if (reached)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Daily limit reached',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Whole minutes are enough unless the limit itself has seconds.
  static String _usedText(int used, int? limit) {
    final precise = limit != null && limit % 60 != 0;
    final shown = precise ? used : used - used % 60;
    return shown == 0 && !precise ? '0m' : formatDuration(shown);
  }
}
