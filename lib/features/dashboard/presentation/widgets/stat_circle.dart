import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';

/// A colored circle with an amount in the middle and a label beneath — one of
/// the Home dashboard figures.
class StatCircle extends StatelessWidget {
  const StatCircle({super.key, required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 92,
          height: 92,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.12),
            border: Border.all(color: color.withValues(alpha: 0.55), width: 2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: context.text.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 96,
          child: Text(label, textAlign: TextAlign.center, style: context.text.bodySmall),
        ),
      ],
    );
  }
}
