// WIDGETS: small reusable UI pieces. They only display what they are given.

import 'dart:typed_data';

import 'package:flutter/material.dart';

/// An app's icon. While the image loads, or when there is none, a
/// coloured circle with the app's first letter is shown instead.
class AppIcon extends StatelessWidget {
  const AppIcon({
    super.key,
    required this.icon,
    required this.name,
    this.size = 40,
  });

  /// The icon as PNG bytes, arriving later.
  final Future<Uint8List?> icon;

  /// Used for the placeholder letter.
  final String name;

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();

    final placeholder = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        shape: BoxShape.circle,
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.45,
        ),
      ),
    );

    return ExcludeSemantics(
      child: FutureBuilder<Uint8List?>(
        future: icon,
        builder: (context, snapshot) {
          final bytes = snapshot.data;
          if (bytes == null || bytes.isEmpty) return placeholder;
          return Image.memory(
            bytes,
            width: size,
            height: size,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => placeholder,
          );
        },
      ),
    );
  }
}
