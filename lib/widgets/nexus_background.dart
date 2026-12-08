
import 'package:flutter/material.dart';

class NexusBackground extends StatelessWidget {
  final Widget child;

  const NexusBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF090B18),
            Color(0xFF11102B),
            Color(0xFF080B16),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -100,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF7545FF).withOpacity(0.13),
              ),
            ),
          ),
          Positioned(
            bottom: -130,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF168CFF).withOpacity(0.10),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
