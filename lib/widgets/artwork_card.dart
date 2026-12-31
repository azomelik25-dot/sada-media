import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';

class ArtworkCard extends StatelessWidget {
  final int paletteIndex;
  final MediaType type;
  final double size;
  final double borderRadius;
  final bool isPlaying;
  final IconData? overrideIcon;

  const ArtworkCard({
    super.key,
    required this.paletteIndex,
    required this.type,
    this.size = 56,
    this.borderRadius = 14,
    this.isPlaying = false,
    this.overrideIcon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = kArtworkPalettes[paletteIndex % kArtworkPalettes.length];
    final icon = overrideIcon ??
        (type == MediaType.video
            ? Icons.play_arrow_rounded
            : Icons.graphic_eq_rounded);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -size * 0.2,
            left: -size * 0.2,
            child: Container(
              width: size * 0.65,
              height: size * 0.65,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),
          Icon(
            isPlaying ? Icons.equalizer_rounded : icon,
            color: Colors.white,
            size: size * 0.46,
          ),
          Positioned(
            bottom: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                type == MediaType.video
                    ? Icons.videocam_rounded
                    : Icons.music_note_rounded,
                size: (size * 0.18).clamp(9.0, 14.0),
                color: type == MediaType.video ? AppColors.rose : AppColors.teal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MediaTypeBadge extends StatelessWidget {
  final MediaType type;

  const MediaTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final isVideo = type == MediaType.video;
    final color = isVideo ? AppColors.rose : AppColors.teal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVideo ? Icons.videocam_rounded : Icons.music_note_rounded,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isVideo ? 'فيديو' : 'موسيقى',
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
