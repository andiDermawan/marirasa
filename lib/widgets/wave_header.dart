import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

/// Reusable wave-shaped header with topographic pattern for auth screens
class WaveHeader extends StatelessWidget {
  const WaveHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.32,
      child: Stack(
        children: [
          // Full red background
          Container(
            width: double.infinity,
            color: AppColors.primary,
            child: CustomPaint(
              painter: _TopoPainter(),
              child: const SizedBox.expand(),
            ),
          ),
          // Bottom white wave clip
          Align(
            alignment: Alignment.bottomCenter,
            child: ClipPath(
              clipper: _WaveClipper(),
              child: Container(
                height: 60,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, size.height * 0.4);
    path.quadraticBezierTo(
      size.width * 0.5,
      0,
      size.width,
      size.height * 0.4,
    );
    path.lineTo(size.width, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _TopoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (int i = 0; i < 7; i++) {
      final path = Path();
      final offset = i * 38.0;
      path.moveTo(-40, 50 + offset);
      path.cubicTo(
        size.width * 0.25, offset - 10,
        size.width * 0.55, 90 + offset,
        size.width + 40, 30 + offset,
      );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Full topographic wave header from the official Figma design (without black phone indicator)
class TopographicWaveHeader extends StatelessWidget {
  final double height;
  final String imagePath;
  final BoxFit fit;
  final Alignment alignment;

  const TopographicWaveHeader({
    super.key,
    required this.height,
    this.imagePath = 'assets/images/auth_wave_header.png',
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topCenter,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return SizedBox(
      width: width,
      height: height,
      child: Image.asset(
        imagePath,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// Solid color wave header without background image or topographic lines
class SolidWaveHeader extends StatelessWidget {
  final double height;
  final Color color;

  const SolidWaveHeader({
    super.key,
    required this.height,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return SizedBox(
      width: width,
      height: height,
      child: ClipPath(
        clipper: const SolidWaveClipper(),
        child: Container(
          width: width,
          height: height,
          color: color,
        ),
      ),
    );
  }
}

/// Precise organic wave curve matching the MariRasa auth screen designs
class SolidWaveClipper extends CustomClipper<Path> {
  const SolidWaveClipper();

  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.65);
    path.cubicTo(
      size.width * 0.30,
      size.height * 0.58,
      size.width * 0.65,
      size.height * 1.02,
      size.width,
      size.height * 0.96,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

