import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../models/media_item.dart';
import '../services/library_store.dart';
import '../services/playback_controller.dart';
import '../widgets/artwork_card.dart';
import '../widgets/audio_visualizer.dart';
import '../widgets/import_dialogs.dart';

class PlayerScreen extends StatefulWidget {
  final LibraryStore store;
  final PlaybackController playback;
  final VoidCallback onSendToSync;

  const PlayerScreen({
    super.key,
    required this.store,
    required this.playback,
    required this.onSendToSync,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  bool _isFullscreen = false;
  bool _showOverlay = true;
  bool _isDraggingSlider = false;
  double _dragValueMs = 0;

  @override
  void dispose() {
    if (_isFullscreen) {
      _exitFullscreen();
    }
    super.dispose();
  }

  Future<void> _enterFullscreen() async {
    setState(() => _isFullscreen = true);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _exitFullscreen() async {
    setState(() => _isFullscreen = false);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.playback, widget.store]),
      builder: (context, _) {
        final item = widget.playback.currentItem;
        if (item == null) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('العودة'),
              ),
            ),
          );
        }

        // Refresh favorite status from store
        final fresh = widget.store.findById(item.id) ?? item;
        final isVideo = fresh.type == MediaType.video;
        final showVideoCanvas = isVideo && !widget.playback.videoAudioOnlyMode;
        final vc = widget.playback.videoController;

        if (_isFullscreen && showVideoCanvas) {
          return _buildFullscreenVideo(context, fresh, vc);
        }

        final palette =
            kArtworkPalettes[fresh.paletteIndex % kArtworkPalettes.length];
        final durMs = widget.playback.duration.inMilliseconds;
        final posMs = _isDraggingSlider
            ? _dragValueMs
            : widget.playback.position.inMilliseconds
                .clamp(0, durMs > 0 ? durMs : 1)
                .toDouble();

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            body: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    palette.first.withValues(alpha: 0.30),
                    AppColors.bg,
                    AppColors.bg,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    // Top bar
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 32,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Expanded(
                            child: isVideo
                                ? Center(
                                    child: SegmentedButton<bool>(
                                      style: SegmentedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      segments: const [
                                        ButtonSegment(
                                          value: false,
                                          label: Text('فيديو'),
                                          icon: Icon(
                                            Icons.videocam_rounded,
                                            size: 16,
                                          ),
                                        ),
                                        ButtonSegment(
                                          value: true,
                                          label: Text('صوت'),
                                          icon: Icon(
                                            Icons.headphones_rounded,
                                            size: 16,
                                          ),
                                        ),
                                      ],
                                      selected: {
                                        widget.playback.videoAudioOnlyMode,
                                      },
                                      onSelectionChanged: (set) {
                                        widget.playback
                                            .setVideoAudioOnlyMode(set.first);
                                      },
                                    ),
                                  )
                                : const Column(
                                    children: [
                                      Text(
                                        'قيد التشغيل الآن',
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                      Text(
                                        'وضع الموسيقى',
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          IconButton(
                            tooltip: 'قائمة الانتظار',
                            onPressed: () => _showQueueSheet(context),
                            icon: const Icon(
                              Icons.queue_music_rounded,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Main stage
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            const SizedBox(height: 12),
                            if (showVideoCanvas)
                              _buildVideoStage(vc)
                            else
                              Column(
                                children: [
                                  const SizedBox(height: 18),
                                  SpinningMusicDisc(
                                    paletteIndex: fresh.paletteIndex,
                                    isPlaying: widget.playback.isPlaying,
                                    type: fresh.type,
                                    size: 224,
                                  ),
                                  const SizedBox(height: 26),
                                  SpectrumVisualizer(
                                    isPlaying: widget.playback.isPlaying,
                                    barCount: 32,
                                    height: 52,
                                    primaryColor: palette.first,
                                    secondaryColor: AppColors.teal,
                                  ),
                                ],
                              ),

                            if (widget.playback.errorMessage != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.rose.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color:
                                        AppColors.rose.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  widget.playback.errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.rose,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 22),

                            // Title & Favorite row
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        fresh.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 21,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          MediaTypeBadge(type: fresh.type),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              fresh.subtitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      widget.store.toggleFavorite(fresh.id),
                                  icon: Icon(
                                    fresh.isFavorite
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: fresh.isFavorite
                                        ? AppColors.rose
                                        : AppColors.textSecondary,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // Seek slider
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: isVideo
                                    ? AppColors.rose
                                    : AppColors.teal,
                                inactiveTrackColor: AppColors.border,
                                thumbColor: isVideo
                                    ? AppColors.rose
                                    : AppColors.teal,
                                trackHeight: 4.5,
                              ),
                              child: Slider(
                                value: posMs.clamp(
                                  0.0,
                                  durMs > 0 ? durMs.toDouble() : 1.0,
                                ),
                                min: 0,
                                max: durMs > 0 ? durMs.toDouble() : 1.0,
                                onChangeStart: (v) {
                                  setState(() {
                                    _isDraggingSlider = true;
                                    _dragValueMs = v;
                                  });
                                },
                                onChanged: (v) {
                                  setState(() => _dragValueMs = v);
                                },
                                onChangeEnd: (v) async {
                                  setState(() => _isDraggingSlider = false);
                                  await widget.playback
                                      .seek(Duration(milliseconds: v.round()));
                                },
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    formatDuration(
                                      Duration(milliseconds: posMs.round()),
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    formatDuration(widget.playback.duration),
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Main transport controls
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                IconButton(
                                  tooltip: 'تشغيل عشوائي',
                                  onPressed: widget.playback.toggleShuffle,
                                  icon: Icon(
                                    Icons.shuffle_rounded,
                                    color: widget.playback.shuffle
                                        ? AppColors.teal
                                        : AppColors.textMuted,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'السابق',
                                  onPressed: widget.playback.skipPrevious,
                                  icon: const Icon(
                                    Icons.skip_next_rounded,
                                    size: 36,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: widget.playback.togglePlayPause,
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: isVideo
                                            ? const [
                                                AppColors.rose,
                                                AppColors.primary,
                                              ]
                                            : const [
                                                AppColors.teal,
                                                AppColors.primary,
                                              ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (isVideo
                                                  ? AppColors.rose
                                                  : AppColors.teal)
                                              .withValues(alpha: 0.4),
                                          blurRadius: 20,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: widget.playback.isLoading
                                        ? const Center(
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : Icon(
                                            widget.playback.isPlaying
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            size: 40,
                                            color: Colors.white,
                                          ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'التالي',
                                  onPressed: widget.playback.skipNext,
                                  icon: const Icon(
                                    Icons.skip_previous_rounded,
                                    size: 36,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'التكرار',
                                  onPressed: widget.playback.cyclePlaybackRepeatMode,
                                  icon: Icon(
                                    widget.playback.repeatMode == PlaybackRepeatMode.one
                                        ? Icons.repeat_one_rounded
                                        : Icons.repeat_rounded,
                                    color: widget.playback.repeatMode ==
                                            PlaybackRepeatMode.off
                                        ? AppColors.textMuted
                                        : AppColors.teal,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // Utility action bar
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _UtilityButton(
                                    icon: Icons.speed_rounded,
                                    label:
                                        '${widget.playback.playbackSpeed}x',
                                    onTap: () => _showSpeedSheet(context),
                                  ),
                                  _UtilityButton(
                                    icon: Icons.timer_outlined,
                                    label: widget.playback.sleepRemaining !=
                                            null
                                        ? formatDuration(
                                            widget.playback.sleepRemaining!,
                                          )
                                        : 'مؤقت',
                                    active:
                                        widget.playback.sleepRemaining != null,
                                    onTap: () => _showSleepTimerSheet(context),
                                  ),
                                  _UtilityButton(
                                    icon: Icons.playlist_add_rounded,
                                    label: 'لقائمة',
                                    onTap: () => showAddToPlaylistSheet(
                                      context,
                                      widget.store,
                                      fresh,
                                    ),
                                  ),
                                  _UtilityButton(
                                    icon: Icons.layers_rounded,
                                    label: 'معاً',
                                    active: false,
                                    onTap: () async {
                                      if (fresh.type == MediaType.video) {
                                        await widget.playback
                                            .selectSyncVideo(fresh);
                                      } else {
                                        await widget.playback
                                            .selectSyncAudio(fresh);
                                      }
                                      if (context.mounted) {
                                        Navigator.pop(context);
                                        widget.onSendToSync();
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Volume slider
                            Row(
                              children: [
                                Icon(
                                  widget.playback.volume == 0
                                      ? Icons.volume_off_rounded
                                      : Icons.volume_up_rounded,
                                  color: AppColors.textSecondary,
                                  size: 20,
                                ),
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      trackHeight: 3,
                                      thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 6,
                                      ),
                                    ),
                                    child: Slider(
                                      value: widget.playback.volume,
                                      onChanged: widget.playback.setVolume,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${(widget.playback.volume * 100).round()}%',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVideoStage(VideoPlayerController? vc) {
    final ready = vc != null && vc.value.isInitialized;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: ready && vc.value.aspectRatio > 0.3
            ? vc.value.aspectRatio.clamp(0.75, 2.2)
            : 16 / 9,
        child: GestureDetector(
          onTap: () => setState(() => _showOverlay = !_showOverlay),
          onDoubleTapDown: (details) {
            final box = context.findRenderObject() as RenderBox?;
            final width = box?.size.width ?? 360;
            final isLeft = details.globalPosition.dx < width / 2;
            widget.playback.seekRelative(
              Duration(seconds: isLeft ? -10 : 10),
            );
          },
          child: Container(
            color: Colors.black,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (ready)
                  FittedBox(
                    fit: widget.playback.videoFillScreen
                        ? BoxFit.cover
                        : BoxFit.contain,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: vc.value.size.width > 0 ? vc.value.size.width : 16,
                      height:
                          vc.value.size.height > 0 ? vc.value.size.height : 9,
                      child: VideoPlayer(vc),
                    ),
                  )
                else
                  const Center(
                    child: CircularProgressIndicator(color: AppColors.rose),
                  ),
                if (_showOverlay)
                  Container(
                    color: Colors.black.withValues(alpha: 0.25),
                    child: Stack(
                      children: [
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: () => widget.playback.seekRelative(
                                  const Duration(seconds: 10),
                                ),
                                icon: const Icon(
                                  Icons.forward_10_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(width: 16),
                              IconButton(
                                onPressed: widget.playback.togglePlayPause,
                                icon: Icon(
                                  widget.playback.isPlaying
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_filled_rounded,
                                  color: Colors.white,
                                  size: 56,
                                ),
                              ),
                              const SizedBox(width: 16),
                              IconButton(
                                onPressed: () => widget.playback.seekRelative(
                                  const Duration(seconds: -10),
                                ),
                                icon: const Icon(
                                  Icons.replay_10_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 8,
                          bottom: 8,
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: 'احتواء / ملء الشاشة',
                                onPressed:
                                    widget.playback.toggleVideoFillScreen,
                                icon: Icon(
                                  widget.playback.videoFillScreen
                                      ? Icons.fit_screen_rounded
                                      : Icons.aspect_ratio_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              IconButton(
                                tooltip: 'ملء الشاشة',
                                onPressed: _enterFullscreen,
                                icon: const Icon(
                                  Icons.fullscreen_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFullscreenVideo(
    BuildContext context,
    MediaItem item,
    VideoPlayerController? vc,
  ) {
    final ready = vc != null && vc.value.isInitialized;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          onTap: () => setState(() => _showOverlay = !_showOverlay),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ready)
                Center(
                  child: AspectRatio(
                    aspectRatio: vc.value.aspectRatio > 0
                        ? vc.value.aspectRatio
                        : 16 / 9,
                    child: VideoPlayer(vc),
                  ),
                ),
              if (_showOverlay)
                Container(
                  color: Colors.black.withValues(alpha: 0.35),
                  child: SafeArea(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: _exitFullscreen,
                              icon: const Icon(
                                Icons.fullscreen_exit_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: () => widget.playback.seekRelative(
                                const Duration(seconds: 10),
                              ),
                              icon: const Icon(
                                Icons.forward_10_rounded,
                                color: Colors.white,
                                size: 38,
                              ),
                            ),
                            const SizedBox(width: 24),
                            IconButton(
                              onPressed: widget.playback.togglePlayPause,
                              icon: Icon(
                                widget.playback.isPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_filled_rounded,
                                color: Colors.white,
                                size: 68,
                              ),
                            ),
                            const SizedBox(width: 24),
                            IconButton(
                              onPressed: () => widget.playback.seekRelative(
                                const Duration(seconds: -10),
                              ),
                              icon: const Icon(
                                Icons.replay_10_rounded,
                                color: Colors.white,
                                size: 38,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              Text(
                                formatDuration(widget.playback.position),
                                style: const TextStyle(color: Colors.white),
                              ),
                              Expanded(
                                child: Slider(
                                  value: widget.playback.position.inMilliseconds
                                      .clamp(
                                        0,
                                        widget.playback.duration.inMilliseconds > 0
                                            ? widget.playback.duration.inMilliseconds
                                            : 1,
                                      )
                                      .toDouble(),
                                  max: widget.playback.duration.inMilliseconds > 0
                                      ? widget.playback.duration.inMilliseconds
                                          .toDouble()
                                      : 1.0,
                                  onChanged: (v) => widget.playback.seek(
                                    Duration(milliseconds: v.round()),
                                  ),
                                ),
                              ),
                              Text(
                                formatDuration(widget.playback.duration),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSpeedSheet(BuildContext context) {
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'سرعة التشغيل',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: speeds.map((s) {
                    final active = widget.playback.playbackSpeed == s;
                    return ChoiceChip(
                      label: Text('${s}x'),
                      selected: active,
                      onSelected: (_) {
                        widget.playback.setSpeed(s);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSleepTimerSheet(BuildContext context) {
    const options = <String, Duration?>{
      'إيقاف المؤقت': null,
      '10 دقائق': Duration(minutes: 10),
      '15 دقيقة': Duration(minutes: 15),
      '30 دقيقة': Duration(minutes: 30),
      '45 دقيقة': Duration(minutes: 45),
      '60 دقيقة': Duration(minutes: 60),
    };
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'مؤقت النوم',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...options.entries.map((e) {
                  return ListTile(
                    leading: Icon(
                      e.value == null
                          ? Icons.timer_off_outlined
                          : Icons.timer_outlined,
                      color: e.value == null
                          ? AppColors.textMuted
                          : AppColors.teal,
                    ),
                    title: Text(
                      e.key,
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                    onTap: () {
                      widget.playback.setSleepTimer(e.value);
                      Navigator.pop(ctx);
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showQueueSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'قائمة الانتظار (${widget.playback.queue.length})',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: widget.playback.queue.length,
                    itemBuilder: (_, idx) {
                      final q = widget.playback.queue[idx];
                      final isCur = idx == widget.playback.currentIndex;
                      return ListTile(
                        leading: ArtworkCard(
                          paletteIndex: q.paletteIndex,
                          type: q.type,
                          size: 42,
                          isPlaying: isCur && widget.playback.isPlaying,
                        ),
                        title: Text(
                          q.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isCur
                                ? AppColors.teal
                                : AppColors.textPrimary,
                            fontWeight:
                                isCur ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          q.type == MediaType.video ? 'فيديو' : 'موسيقى',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: isCur
                            ? const Icon(
                                Icons.equalizer_rounded,
                                color: AppColors.teal,
                              )
                            : IconButton(
                                onPressed: () {
                                  widget.playback.removeFromQueue(q.id);
                                  Navigator.pop(ctx);
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textMuted,
                                  size: 18,
                                ),
                              ),
                        onTap: () async {
                          Navigator.pop(ctx);
                          await widget.playback.playItem(
                            q,
                            fromQueue: widget.playback.queue,
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UtilityButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _UtilityButton({
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.teal : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
