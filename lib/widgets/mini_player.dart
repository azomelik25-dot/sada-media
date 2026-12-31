import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../models/media_item.dart';
import '../services/playback_controller.dart';
import 'artwork_card.dart';

class MiniPlayerBar extends StatelessWidget {
  final PlaybackController playback;
  final VoidCallback onTap;

  const MiniPlayerBar({
    super.key,
    required this.playback,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final item = playback.currentItem;
    if (item == null) return const SizedBox.shrink();

    final progress = playback.duration.inMilliseconds > 0
        ? (playback.position.inMilliseconds / playback.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    final vc = playback.videoController;
    final showVideoThumb = item.type == MediaType.video &&
        !playback.videoAudioOnlyMode &&
        vc != null &&
        vc.value.isInitialized;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (item.type == MediaType.video ? AppColors.rose : AppColors.teal)
              .withValues(alpha: 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    if (showVideoThumb)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 62,
                          height: 44,
                          child: FittedBox(
                            fit: BoxFit.cover,
                            clipBehavior: Clip.hardEdge,
                            child: SizedBox(
                              width: vc.value.size.width > 0
                                  ? vc.value.size.width
                                  : 16,
                              height: vc.value.size.height > 0
                                  ? vc.value.size.height
                                  : 9,
                              child: VideoPlayer(vc),
                            ),
                          ),
                        ),
                      )
                    else
                      ArtworkCard(
                        paletteIndex: item.paletteIndex,
                        type: item.type,
                        size: 46,
                        borderRadius: 12,
                        isPlaying: playback.isPlaying,
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            playback.errorMessage ??
                                (playback.isLoading
                                    ? 'جاري التحميل...'
                                    : '${item.type == MediaType.video ? (playback.videoAudioOnlyMode ? 'وضع الصوت فقط' : 'فيديو') : 'موسيقى'} • ${formatDuration(playback.position)} / ${formatDuration(playback.duration)}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: playback.errorMessage != null
                                  ? AppColors.rose
                                  : AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'تشغيل / إيقاف',
                      onPressed: playback.togglePlayPause,
                      icon: playback.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.teal,
                              ),
                            )
                          : Icon(
                              playback.isPlaying
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_filled_rounded,
                              size: 34,
                              color: AppColors.textPrimary,
                            ),
                    ),
                    IconButton(
                      tooltip: 'التالي',
                      onPressed: playback.queue.length > 1
                          ? playback.skipNext
                          : null,
                      icon: const Icon(
                        Icons.skip_previous_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'إغلاق المشغل',
                      visualDensity: VisualDensity.compact,
                      onPressed: playback.stopAndClose,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 19,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              LinearProgressIndicator(
                value: progress,
                minHeight: 2.5,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(
                  item.type == MediaType.video ? AppColors.rose : AppColors.teal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
