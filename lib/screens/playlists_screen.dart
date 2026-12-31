import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';
import '../services/library_store.dart';
import '../services/playback_controller.dart';
import '../widgets/artwork_card.dart';
import '../widgets/import_dialogs.dart';

class PlaylistsScreen extends StatelessWidget {
  final LibraryStore store;
  final PlaybackController playback;
  final VoidCallback onOpenPlayer;

  const PlaylistsScreen({
    super.key,
    required this.store,
    required this.playback,
    required this.onOpenPlayer,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'القوائم والمجموعات',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'اجمع الفيديوهات والموسيقى في قوائم مخصصة',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => showCreatePlaylistDialog(context, store),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('جديدة'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Smart collections grid
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _SmartCollectionCard(
              title: 'المفضلة',
              count: store.favorites.length,
              icon: Icons.favorite_rounded,
              color: AppColors.rose,
              onTap: () => _openCollection(
                context,
                title: 'المفضلة',
                items: store.favorites,
              ),
            ),
            _SmartCollectionCard(
              title: 'الفيديوهات',
              count: store.videos.length,
              icon: Icons.videocam_rounded,
              color: AppColors.primary,
              onTap: () => _openCollection(
                context,
                title: 'جميع الفيديوهات',
                items: store.videos,
              ),
            ),
            _SmartCollectionCard(
              title: 'الموسيقى',
              count: store.audios.length,
              icon: Icons.music_note_rounded,
              color: AppColors.teal,
              onTap: () => _openCollection(
                context,
                title: 'جميع المقاطع الصوتية',
                items: store.audios,
              ),
            ),
            _SmartCollectionCard(
              title: 'الأمزجة المحفوظة',
              count: store.mixes.length,
              icon: Icons.layers_rounded,
              color: AppColors.amber,
              onTap: () => _showMixesSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 22),

        const Text(
          'قوائم التشغيل المخصصة',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),

        if (store.playlists.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.queue_music_rounded,
                  size: 40,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 10),
                const Text(
                  'لا توجد قوائم تشغيل بعد',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'أنشئ قائمة تضم الفيديوهات والموسيقى التي تحب تشغيلها بالتتابع.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => showCreatePlaylistDialog(context, store),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('إنشاء أول قائمة'),
                ),
              ],
            ),
          )
        else
          ...store.playlists.map((playlist) {
            final resolvedItems = playlist.itemIds
                .map(store.findById)
                .whereType<MediaItem>()
                .toList();
            final vCount =
                resolvedItems.where((i) => i.type == MediaType.video).length;
            final aCount =
                resolvedItems.where((i) => i.type == MediaType.audio).length;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                leading: ArtworkCard(
                  paletteIndex: playlist.paletteIndex,
                  type: vCount > aCount ? MediaType.video : MediaType.audio,
                  size: 52,
                  borderRadius: 14,
                  overrideIcon: Icons.queue_music_rounded,
                ),
                title: Text(
                  playlist.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${resolvedItems.length} عناصر • $vCount فيديو • $aCount موسيقى',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (resolvedItems.isNotEmpty)
                      IconButton(
                        tooltip: 'تشغيل القائمة',
                        onPressed: () async {
                          await playback.playItem(
                            resolvedItems.first,
                            fromQueue: resolvedItems,
                          );
                          onOpenPlayer();
                        },
                        icon: const Icon(
                          Icons.play_circle_filled_rounded,
                          color: AppColors.teal,
                          size: 32,
                        ),
                      ),
                    IconButton(
                      tooltip: 'حذف القائمة',
                      onPressed: () => store.deletePlaylist(playlist.id),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                onTap: () => _openCollection(
                  context,
                  title: playlist.name,
                  items: resolvedItems,
                  playlistId: playlist.id,
                ),
              ),
            );
          }),
      ],
    );
  }

  void _openCollection(
    BuildContext context, {
    required String title,
    required List<MediaItem> items,
    String? playlistId,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              backgroundColor: AppColors.bg,
              title: Text(title),
              actions: [
                if (items.isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      await playback.playItem(items.first, fromQueue: items);
                      if (ctx.mounted) Navigator.pop(ctx);
                      onOpenPlayer();
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('تشغيل'),
                  ),
              ],
            ),
            body: ListenableBuilder(
              listenable: store,
              builder: (_, _) {
                final freshItems = playlistId != null
                    ? store.playlists
                        .where((p) => p.id == playlistId)
                        .expand((p) => p.itemIds)
                        .map(store.findById)
                        .whereType<MediaItem>()
                        .toList()
                    : items
                        .map((i) => store.findById(i.id))
                        .whereType<MediaItem>()
                        .toList();

                if (freshItems.isEmpty) {
                  return const Center(
                    child: Text(
                      'هذه القائمة فارغة حالياً',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: freshItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final item = freshItems[idx];
                    return Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ListTile(
                        leading: ArtworkCard(
                          paletteIndex: item.paletteIndex,
                          type: item.type,
                          size: 46,
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${item.type == MediaType.video ? 'فيديو' : 'موسيقى'} • ${item.formattedDuration}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: playlistId != null
                            ? IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline_rounded,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () => store.removeItemFromPlaylist(
                                  playlistId,
                                  item.id,
                                ),
                              )
                            : const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.teal,
                              ),
                        onTap: () async {
                          await playback.playItem(
                            item,
                            fromQueue: freshItems,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          onOpenPlayer();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _showMixesSheet(BuildContext context) {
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
                  'الأمزجة المتزامنة المحفوظة',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (store.mixes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'لم تحفظ أي مزيج بعد من تبويب «معاً».',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...store.mixes.map((mix) {
                    return ListTile(
                      leading: const Icon(
                        Icons.layers_rounded,
                        color: AppColors.teal,
                      ),
                      title: Text(
                        mix.name,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.teal,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          playback.loadSyncMix(mix);
                        },
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SmartCollectionCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SmartCollectionCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.28)),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                color.withValues(alpha: 0.16),
                AppColors.surface,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 26),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '$count عناصر',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
