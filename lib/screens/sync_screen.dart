import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../models/media_item.dart';
import '../services/library_store.dart';
import '../services/playback_controller.dart';
import '../widgets/artwork_card.dart';
import '../widgets/audio_visualizer.dart';
import '../widgets/import_dialogs.dart';

class SyncScreen extends StatelessWidget {
  final LibraryStore store;
  final PlaybackController playback;

  const SyncScreen({
    super.key,
    required this.store,
    required this.playback,
  });

  @override
  Widget build(BuildContext context) {
    final vc = playback.syncVideoController;
    final hasVideo = playback.syncVideoItem != null;
    final hasAudio = playback.syncAudioItem != null;
    final videoReady =
        playback.syncVideoReady && vc != null && vc.value.isInitialized;
    final canPlay = videoReady || playback.syncAudioReady;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
      children: [
        // Header
        const Row(
          children: [
            Icon(Icons.layers_rounded, color: AppColors.teal, size: 26),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'التشغيل المتزامن «معاً»',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'اعرض فيديو واستمع إلى موسيقى في نفس اللحظة',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Dual Stage: Video Canvas + Live Audio Visualizer Overlay
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: playback.syncPlaying
                  ? AppColors.teal.withValues(alpha: 0.5)
                  : AppColors.border,
              width: 1.2,
            ),
            boxShadow: playback.syncPlaying
                ? [
                    BoxShadow(
                      color: AppColors.teal.withValues(alpha: 0.16),
                      blurRadius: 24,
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (videoReady)
                      FittedBox(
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
                      )
                    else
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Color(0xFF1D1840),
                              Color(0xFF0E1426),
                              Color(0xFF0B353F),
                            ],
                          ),
                        ),
                        child: Center(
                          child: playback.syncVideoLoading
                              ? const CircularProgressIndicator(
                                  color: AppColors.teal,
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.videocam_rounded,
                                      size: 42,
                                      color: Colors.white.withValues(alpha: 0.4),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'اختر فيديو للعرض هنا',
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.72),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      onPressed: () async {
                                        final v = await showMediaPickerSheet(
                                          context,
                                          store,
                                          type: MediaType.video,
                                        );
                                        if (v != null) {
                                          await playback.selectSyncVideo(v);
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('اختيار فيديو'),
                                    ),
                                  ],
                                ),
                        ),
                      ),

                    // Top badges
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: playback.syncPlaying
                                    ? AppColors.teal
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              playback.syncPlaying
                                  ? 'قيد الدمج المباشر'
                                  : 'جاهز للدمج',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Bottom music visualizer strip inside stage
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 18, 12, 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.80),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: SpectrumVisualizer(
                          isPlaying:
                              playback.syncPlaying && playback.syncAudioReady,
                          barCount: 30,
                          height: 28,
                          primaryColor: AppColors.primary,
                          secondaryColor: AppColors.teal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Transport controls bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: 'إعادة من البداية',
                      onPressed: canPlay ? playback.restartSync : null,
                      icon: const Icon(
                        Icons.replay_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      onPressed: canPlay ? playback.toggleSyncPlayPause : null,
                      icon: Icon(
                        playback.syncPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        playback.syncPlaying ? 'إيقاف مؤقت' : 'تشغيل معاً',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      tooltip: 'حفظ المزيج',
                      onPressed: (hasVideo && hasAudio)
                          ? () => _showSaveMixDialog(context)
                          : null,
                      icon: Icon(
                        Icons.bookmark_add_outlined,
                        color: (hasVideo && hasAudio)
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (playback.syncError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.rose.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.rose.withValues(alpha: 0.4)),
            ),
            child: Text(
              playback.syncError!,
              style: const TextStyle(color: AppColors.rose, fontSize: 12.5),
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Quick Mix Presets
        Row(
          children: [
            Expanded(
              child: _PresetButton(
                label: 'موسيقى فقط',
                subtitle: '0% / 100%',
                selected: playback.syncVideoVolume <= 0.05 &&
                    playback.syncAudioVolume >= 0.9,
                onTap: () {
                  playback.setSyncVideoVolume(0.0);
                  playback.setSyncAudioVolume(1.0);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PresetButton(
                label: 'توازن',
                subtitle: '50% / 70%',
                selected: (playback.syncVideoVolume - 0.5).abs() < 0.08 &&
                    (playback.syncAudioVolume - 0.7).abs() < 0.08,
                onTap: () {
                  playback.setSyncVideoVolume(0.5);
                  playback.setSyncAudioVolume(0.7);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PresetButton(
                label: 'فيديو فقط',
                subtitle: '100% / 0%',
                selected: playback.syncVideoVolume >= 0.9 &&
                    playback.syncAudioVolume <= 0.05,
                onTap: () {
                  playback.setSyncVideoVolume(1.0);
                  playback.setSyncAudioVolume(0.0);
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Layer 1: Video Deck
        _SyncLayerCard(
          label: 'طبقة الفيديو',
          accent: AppColors.rose,
          item: playback.syncVideoItem,
          isLoading: playback.syncVideoLoading,
          volume: playback.syncVideoVolume,
          onVolumeChanged: playback.setSyncVideoVolume,
          onPick: () async {
            final v = await showMediaPickerSheet(
              context,
              store,
              type: MediaType.video,
            );
            if (v != null) {
              await playback.selectSyncVideo(v);
            }
          },
          onClear: hasVideo ? playback.clearSyncVideo : null,
          type: MediaType.video,
        ),

        const SizedBox(height: 12),

        // Layer 2: Music Deck
        _SyncLayerCard(
          label: 'طبقة الموسيقى',
          accent: AppColors.teal,
          item: playback.syncAudioItem,
          isLoading: playback.syncAudioLoading,
          volume: playback.syncAudioVolume,
          onVolumeChanged: playback.setSyncAudioVolume,
          onPick: () async {
            final a = await showMediaPickerSheet(
              context,
              store,
              type: MediaType.audio,
            );
            if (a != null) {
              await playback.selectSyncAudio(a);
            }
          },
          onClear: hasAudio ? playback.clearSyncAudio : null,
          type: MediaType.audio,
        ),

        // Saved Mixes
        const SizedBox(height: 22),
        const Text(
          'الأمزجة المحفوظة',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (store.mixes.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'اختر فيديو ومقطعاً موسيقياً ثم اضغط أيقونة الحفظ لإعادة تشغيلهما معاً بلمسة واحدة في أي وقت.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
          )
        else
          ...store.mixes.map((mix) {
            final v = store.findById(mix.videoId);
            final a = store.findById(mix.audioId);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: ListTile(
                leading: const ArtworkCard(
                  paletteIndex: 1,
                  type: MediaType.video,
                  size: 46,
                  overrideIcon: Icons.layers_rounded,
                ),
                title: Text(
                  mix.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${v?.title ?? 'فيديو'} + ${a?.title ?? 'موسيقى'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => playback.loadSyncMix(mix),
                      icon: const Icon(
                        Icons.play_circle_filled_rounded,
                        color: AppColors.teal,
                        size: 32,
                      ),
                    ),
                    IconButton(
                      onPressed: () => store.deleteMix(mix.id),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showSaveMixDialog(BuildContext context) async {
    final v = playback.syncVideoItem;
    final a = playback.syncAudioItem;
    if (v == null || a == null) return;
    final ctrl = TextEditingController(text: '${v.title} × ${a.title}');
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'حفظ المزيج المتزامن',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: TextField(
            controller: ctrl,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              labelText: 'اسم المزيج',
              filled: true,
              fillColor: AppColors.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                await store.saveMix(
                  name: ctrl.text,
                  videoId: v.id,
                  audioId: a.id,
                  videoVolume: playback.syncVideoVolume,
                  audioVolume: playback.syncAudioVolume,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حفظ المزيج بنجاح')),
                  );
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }
}

class _PresetButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _PresetButton({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.22)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncLayerCard extends StatelessWidget {
  final String label;
  final Color accent;
  final MediaItem? item;
  final MediaType type;
  final bool isLoading;
  final double volume;
  final ValueChanged<double> onVolumeChanged;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  const _SyncLayerCard({
    required this.label,
    required this.accent,
    required this.item,
    required this.type,
    required this.isLoading,
    required this.volume,
    required this.onVolumeChanged,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (volume * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              if (item != null)
                ArtworkCard(
                  paletteIndex: item!.paletteIndex,
                  type: type,
                  size: 46,
                  borderRadius: 12,
                )
              else
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    type == MediaType.video
                        ? Icons.videocam_rounded
                        : Icons.music_note_rounded,
                    color: accent,
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      isLoading
                          ? 'جاري التحميل...'
                          : (item?.title ?? 'لم يتم الاختيار بعد'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onPick,
                child: Text(item == null ? 'اختيار' : 'تغيير'),
              ),
              if (onClear != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onClear,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                pct == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                color: accent,
                size: 20,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: accent,
                    inactiveTrackColor: AppColors.border,
                    thumbColor: accent,
                    overlayColor: accent.withValues(alpha: 0.2),
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: volume.clamp(0.0, 1.0),
                    onChanged: onVolumeChanged,
                  ),
                ),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '$pct%',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
