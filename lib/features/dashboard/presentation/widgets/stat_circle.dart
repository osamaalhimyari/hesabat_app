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
    this.size = 92,
  });

  final String label;
  final String value;
  final Color color;
  final double fraction;

  /// Ring diameter. Stroke, value font, and label width scale with it so the
  /// same widget serves both the roomy account header and a compact dashboard.
  final double size;

  @override
  Widget build(BuildContext context) {
    final compact = size < 80;
    final valueStyle = (compact ? context.text.labelMedium : context.text.titleSmall)
        ?.copyWith(color: color, fontWeight: FontWeight.w700);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: fraction.clamp(0.0, 1.0),
                  strokeWidth: compact ? 6 : 8,
                  strokeCap: StrokeCap.round,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.15),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, textAlign: TextAlign.center, style: valueStyle),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 4 : 8),
        SizedBox(
          width: size + 8,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall,
          ),
        ),
      ],
    );
  }
}
