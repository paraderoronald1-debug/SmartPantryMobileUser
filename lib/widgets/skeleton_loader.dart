import 'package:flutter/material.dart';

class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({super.key, this.height = 120});

  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .35, end: .85),
      duration: const Duration(milliseconds: 800),
      builder: (context, value, _) => Container(
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: value),
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}
