import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';

class SpectrumVisualizer extends StatefulWidget {
  final bool isPlaying;
  final int barCount;
  final double height;
  final Color primaryColor;
  final Color secondaryColor;

  const SpectrumVisualizer({
    super.key,
    required this.isPlaying,
    this.barCount = 28,
    this.height = 56,
    this.primaryColor = AppColors.primary,
    this.secondaryColor = AppColors.teal,
  });

  @override
  State<SpectrumVisualizer> createState() => _SpectrumVisualizerState();
}

class _SpectrumVisualizerState extends State<SpectrumVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SpectrumVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size(double.infinity, widget.height),
            painter: _SpectrumPainter(
              progress: _controller.value,
              isPlaying: widget.isPlaying,
              barCount: widget.barCount,
              primaryColor: widget.primaryColor,
              secondaryColor: widget.secondaryColor,
            ),
          );
        },
      ),
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  final double progress;
  final bool isPlaying;
  final int barCount;
  final Color primaryColor;
  final Color secondaryColor;

  _SpectrumPainter({
    required this.progress,
    required this.isPlaying,
    required this.barCount,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gap = 4.0;
    final barWidth = max(2.5, (size.width - gap * (barCount - 1)) / barCount);
    final centerY = size.height / 2;

    for (int i = 0; i < barCount; i++) {
      final norm = i / max(1, barCount - 1);
      final centerWeight = 1.0 - (norm - 0.5).abs() * 1.15;
      double amp;
      if (isPlaying) {
        final phase = progress * 2 * pi;
        final wave1 = sin(phase * 2 + i * 0.58) * 0.5 + 0.5;
        final wave2 = cos(phase * 3 - i * 0.42) * 0.5 + 0.5;
        amp = (0.18 + (wave1 * 0.52 + wave2 * 0.30) * centerWeight)
            .clamp(0.14, 1.0);
      } else {
        amp = (0.14 + 0.14 * (sin(i * 0.85) * 0.5 + 0.5) * centerWeight)
            .clamp(0.12, 0.35);
      }
      final barH = max(5.0, size.height * amp);
      final x = i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x + barWidth / 2, centerY),
          width: barWidth,
          height: barH,
        ),
        Radius.circular(barWidth / 2),
      );
      final color = Color.lerp(primaryColor, secondaryColor, norm)!
          .withValues(alpha: isPlaying ? 0.95 : 0.42);
      canvas.drawRRect(rect, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _SpectrumPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isPlaying != isPlaying;
  }
}

class SpinningMusicDisc extends StatefulWidget {
  final int paletteIndex;
  final bool isPlaying;
  final MediaType type;
  final double size;

  const SpinningMusicDisc({
    super.key,
    required this.paletteIndex,
    required this.isPlaying,
    this.type = MediaType.audio,
    this.size = 210,
  });

  @override
  State<SpinningMusicDisc> createState() => _SpinningMusicDiscState();
}

class _SpinningMusicDiscState extends State<SpinningMusicDisc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SpinningMusicDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        kArtworkPalettes[widget.paletteIndex % kArtworkPalettes.length];
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.rotate(
          angle: _controller.value * 2 * pi,
          child: child,
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: [
              colors.first.withValues(alpha: 0.9),
              const Color(0xFF141626),
              colors.last,
              colors.first.withValues(alpha: 0.7),
              const Color(0xFF141626),
              colors.first.withValues(alpha: 0.9),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: widget.isPlaying ? 0.42 : 0.2),
              blurRadius: widget.isPlaying ? 42 : 24,
              spreadRadius: widget.isPlaying ? 4 : 0,
            ),
          ],
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.14),
            width: 2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: widget.size * 0.74,
              height: widget.size * 0.74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1.5,
                ),
              ),
            ),
            Container(
              width: widget.size * 0.42,
              height: widget.size * 0.42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: colors,
                ),
                border: Border.all(
                  color: AppColors.bg,
                  width: 4,
                ),
              ),
              child: Icon(
                widget.type == MediaType.video
                    ? Icons.movie_filter_rounded
                    : Icons.music_note_rounded,
                size: widget.size * 0.18,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
