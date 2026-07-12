import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';

/// A circular progress ring with an amount in the middle and a label beneath —
/// one of the Home dashboard figures. [fraction] (0..1) fills the ring to show
/// this figure's share of the currency's total money movement.
class StatCircle extends StatelessWidget {
  const StatCircle({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.fraction = 1.0,
  });

  final String label;
  final String value;
  final Color color;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 92,
          height: 92,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: CircularProgressIndicator(
                  value: fraction.clamp(0.0, 1.0),
                  strokeWidth: 8,
                  strokeCap: StrokeCap.round,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.15),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    textAlign: TextAlign.center,
                    style: context.text.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 100,
          child: Text(label, textAlign: TextAlign.center, style: context.text.bodySmall),
        ),
      ],
    );
  }
}
