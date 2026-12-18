import 'package:flutter/material.dart';

/// A large icon inside a soft tinted circle. Shared by [EmptyState] and
/// [ErrorRetry] so both "nothing to show" screens feel like one family.
class IconBubble extends StatelessWidget {
  const IconBubble({
    super.key,
    required this.icon,
    required this.color,
    this.size = 88,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
      ),
      child: Icon(icon, size: size * 0.45, color: color),
    );
  }
}
