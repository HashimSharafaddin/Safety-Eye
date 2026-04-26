import 'package:flutter/cupertino.dart';
import 'package:flutter_svg/svg.dart';

class AnimatedAiScanIconWidget extends StatefulWidget {
  final String assetPath;
  final double size;
  final ColorFilter colorFilter;
  const AnimatedAiScanIconWidget({super.key, required this.assetPath, required this.size, required this.colorFilter});

  @override
  State<AnimatedAiScanIconWidget> createState() => _AnimatedAiScanIconWidgetState();
}

class _AnimatedAiScanIconWidgetState extends State<AnimatedAiScanIconWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true); // This makes it continuous

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: SvgPicture.asset(
              widget.assetPath,
              width: widget.size,
              height: widget.size,
              colorFilter: widget.colorFilter
              // You can add ColorFilter here if needed
            ),
          ),
        );
      },
    );
  }
}