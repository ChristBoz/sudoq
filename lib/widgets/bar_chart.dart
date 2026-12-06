// WIDGETS: small reusable UI pieces. They only display what they are given
// and report taps through callbacks.

import 'package:flutter/material.dart';

/// One bar of a [BarChart].
class Bar {
  const Bar({required this.label, required this.value, this.caption});

  /// Text under the bar. Empty hides it (used to label every few bars).
  final String label;

  /// The bar's size. Null means "no data" and is drawn as a dash.
  final int? value;

  /// Text above the bar, e.g. "2h 5m". Null shows nothing.
  final String? caption;
}

/// A simple vertical bar chart: week of days, or hours of a day.
///
/// The numbers are also announced to screen readers, so the chart does
/// not rely on sight alone (NFR05).
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.bars,
    this.height = 140,
    this.selected,
    this.onTap,
    this.describe,
  });

  final List<Bar> bars;
  final double height;

  /// Index of the highlighted bar, if any.
  final int? selected;

  /// Called with the index of a tapped bar.
  final ValueChanged<int>? onTap;

  /// Full description of a bar for screen readers, e.g. "Monday: 2h 5m".
  final String Function(int index)? describe;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.labelSmall;
    final largest = bars.fold<int>(
      1,
      (max, bar) => (bar.value ?? 0) > max ? bar.value! : max,
    );
    final thin = bars.length > 12;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < bars.length; i++)
            Expanded(
              child: Semantics(
                label: describe?.call(i),
                button: onTap != null,
                selected: selected == i,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onTap == null ? null : () => onTap!(i),
                  child: ExcludeSemantics(
                    child: Column(
                      children: [
                        if (!thin)
                          SizedBox(
                            height: 16,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                bars[i].value == null
                                    ? '—'
                                    : (bars[i].caption ?? ''),
                                style: small,
                              ),
                            ),
                          ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: thin ? 1 : 6,
                              vertical: 4,
                            ),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: ((bars[i].value ?? 0) / largest)
                                    .clamp(0.02, 1.0),
                                widthFactor: 1,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: selected == null || selected == i
                                        ? scheme.primary
                                        : scheme.primary.withValues(
                                            alpha: 0.35,
                                          ),
                                    borderRadius: BorderRadius.circular(
                                      thin ? 2 : 6,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 16,
                          child: bars[i].label.isEmpty
                              ? null
                              : OverflowBox(
                                  maxWidth: 48,
                                  child: Text(
                                    bars[i].label,
                                    style: small?.copyWith(
                                      fontWeight: selected == i
                                          ? FontWeight.bold
                                          : null,
                                    ),
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
