import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';
import '../services/library_store.dart';
import '../services/playback_controller.dart';
import '../widgets/artwork_card.dart';
import '../widgets/import_dialogs.dart';

enum _LibraryFilter { all, video, audio, favorites }

class LibraryScreen extends StatefulWidget {
  final LibraryStore store;
  final PlaybackController playback;
  final VoidCallback onOpenPlayer;
  final VoidCallback onOpenSyncTab;

  const LibraryScreen({
    super.key,
    required this.store,
    required this.playback,
    required this.onOpenPlayer,
    required this.onOpenSyncTab,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _LibraryFilter _filter = _LibraryFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<MediaItem> _filteredItems() {
    Iterable<MediaItem> items = widget.store.items;
    switch (_filter) {
      case _LibraryFilter.all:
        break;
      case _LibraryFilter.video:
        items = items.where((i) => i.type == MediaType.video);
      case _LibraryFilter.audio:
        items = items.where((i) => i.type == MediaType.audio);
      case _LibraryFilter.favorites:
        items = items.where((i) => i.isFavorite);
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      items = items.where(
        (i) =>
            i.title.toLowerCase().contains(q) ||
            i.subtitle.toLowerCase().contains(q),
      );
    }
    return items.toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems();
    final recent = widget.store.recentlyPlayed;
    final currentId = widget.playback.currentItem?.id;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.teal],
                        ),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'صدى ميديا',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'الفيديوهات والموسيقى في مكان واحد',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'إضافة رابط مباشر',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceElevated,
                        foregroundColor: AppColors.teal,
                      ),
                      onPressed: () async {
                        final item = await showAddUrlDialog(
                          context,
                          widget.store,
                        );
                        if (item != null) {
                          await widget.playback.playItem(
                            item,
                            fromQueue: widget.store.items,
                          );
                          widget.onOpenPlayer();
                        }
                      },
                      icon: const Icon(Icons.link_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hero Card for Simultaneous Sync Mode
                GestureDetector(
                  onTap: widget.onOpenSyncTab,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          Color(0xFF3E298E),
                          Color(0xFF1A2240),
                          Color(0xFF0A4754),
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.teal.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'وضع التشغيل المتزامن',
                                  style: TextStyle(
                                    color: AppColors.teal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'شغّل الفيديو والموسيقى معاً',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'امزج أي فيديو مع مقطعك المفضل وتحكم في صوت كل منهما بشكل مستقل.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.teal.withValues(alpha: 0.2),
                            border: Border.all(
                              color: AppColors.teal,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.layers_rounded,
                            color: AppColors.teal,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Quick Import Actions
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.video_library_rounded,
                        label: 'استيراد فيديو',
                        color: AppColors.rose,
                        onTap: () => importLocalMedia(
                          context,
                          widget.store,
                          onlyType: MediaType.video,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.library_music_rounded,
                        label: 'استيراد موسيقى',
                        color: AppColors.teal,
                        onTap: () => importLocalMedia(
                          context,
                          widget.store,
                          onlyType: MediaType.audio,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.add_link_rounded,
                        label: 'إضافة رابط',
                        color: AppColors.primary,
                        onTap: () => showAddUrlDialog(context, widget.store),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search bar
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'ابحث في الفيديوهات والموسيقى...',
                    hintStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13.5,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.textMuted,
                              size: 18,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChipButton(
                        label: 'الكل (${widget.store.items.length})',
                        selected: _filter == _LibraryFilter.all,
                        color: AppColors.primary,
                        onTap: () =>
                            setState(() => _filter = _LibraryFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'فيديو (${widget.store.videos.length})',
                        icon: Icons.videocam_rounded,
                        selected: _filter == _LibraryFilter.video,
                        color: AppColors.rose,
                        onTap: () =>
                            setState(() => _filter = _LibraryFilter.video),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'موسيقى (${widget.store.audios.length})',
                        icon: Icons.music_note_rounded,
                        selected: _filter == _LibraryFilter.audio,
                        color: AppColors.teal,
                        onTap: () =>
                            setState(() => _filter = _LibraryFilter.audio),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'المفضلة (${widget.store.favorites.length})',
                        icon: Icons.favorite_rounded,
                        selected: _filter == _LibraryFilter.favorites,
                        color: AppColors.amber,
                        onTap: () =>
                            setState(() => _filter = _LibraryFilter.favorites),
                      ),
                    ],
                  ),
                ),

                // Recently played carousel
                if (recent.isNotEmpty && _query.isEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'شُغِّل مؤخراً',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 132,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recent.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final item = recent[idx];
                        final active = item.id == currentId;
                        return GestureDetector(
                          onTap: () async {
                            await widget.playback.playItem(
                              item,
                              fromQueue: widget.store.items,
                            );
                            widget.onOpenPlayer();
                          },
                          child: SizedBox(
                            width: 100,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ArtworkCard(
                                  paletteIndex: item.paletteIndex,
                                  type: item.type,
                                  size: 86,
                                  borderRadius: 18,
                                  isPlaying:
                                      active && widget.playback.isPlaying,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: active
                                        ? AppColors.teal
                                        : AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  item.formattedDuration,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text(
                      'المكتبة الموحّدة',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (items.isNotEmpty)
                      TextButton.icon(
                        onPressed: () async {
                          await widget.playback.playItem(
                            items.first,
                            fromQueue: items,
                          );
                          widget.onOpenPlayer();
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text('تشغيل الكل'),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),

        if (items.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
              child: Column(
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.perm_media_rounded,
                      size: 36,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _query.isNotEmpty
                        ? 'لا توجد نتائج مطابقة للبحث'
                        : 'لا توجد عناصر في هذا القسم بعد',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'استورد فيديوهات أو موسيقى من هاتفك، أو أضف رابط بث مباشر لتبدأ الاستماع والمشاهدة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => importLocalMedia(context, widget.store),
                    icon: const Icon(Icons.upload_file_rounded),
                    label: const Text('استيراد ملفات الآن'),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = items[idx];
                final active = item.id == currentId;
                return _MediaListTile(
                  item: item,
                  isActive: active,
                  isPlaying: active && widget.playback.isPlaying,
                  onTap: () async {
                    await widget.playback.playItem(item, fromQueue: items);
                    widget.onOpenPlayer();
                  },
                  onToggleFav: () => widget.store.toggleFavorite(item.id),
                  onMenuSelected: (action) =>
                      _handleItemAction(context, action, item),
                );
              },
            ),
          ),
      ],
    );
  }

  Future<void> _handleItemAction(
    BuildContext context,
    String action,
    MediaItem item,
  ) async {
    switch (action) {
      case 'play':
        await widget.playback.playItem(item, fromQueue: widget.store.items);
        widget.onOpenPlayer();
      case 'audio_only':
        await widget.playback.playItem(
          item,
          fromQueue: widget.store.items,
          forceAudioOnly: true,
        );
        widget.onOpenPlayer();
      case 'queue':
        widget.playback.addToQueue(item);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('أُضيف «${item.title}» إلى قائمة الانتظار')),
          );
        }
      case 'playlist':
        await showAddToPlaylistSheet(context, widget.store, item);
      case 'sync':
        if (item.type == MediaType.video) {
          await widget.playback.selectSyncVideo(item);
        } else {
          await widget.playback.selectSyncAudio(item);
        }
        widget.onOpenSyncTab();
      case 'delete':
        if (widget.playback.currentItem?.id == item.id) {
          await widget.playback.stopAndClose();
        }
        await widget.store.removeItem(item.id);
    }
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.20)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? color : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? color : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaListTile extends StatelessWidget {
  final MediaItem item;
  final bool isActive;
  final bool isPlaying;
  final VoidCallback onTap;
  final VoidCallback onToggleFav;
  final ValueChanged<String> onMenuSelected;

  const _MediaListTile({
    required this.item,
    required this.isActive,
    required this.isPlaying,
    required this.onTap,
    required this.onToggleFav,
    required this.onMenuSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? AppColors.surfaceElevated
          : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive
                  ? (item.type == MediaType.video
                          ? AppColors.rose
                          : AppColors.teal)
                      .withValues(alpha: 0.45)
                  : AppColors.border.withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            children: [
              ArtworkCard(
                paletteIndex: item.paletteIndex,
                type: item.type,
                size: 56,
                borderRadius: 14,
                isPlaying: isPlaying,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isActive
                            ? AppColors.teal
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        MediaTypeBadge(type: item.type),
                        const SizedBox(width: 8),
                        Text(
                          '${item.sourceLabel} • ${item.formattedDuration}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onToggleFav,
                icon: Icon(
                  item.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: item.isFavorite ? AppColors.rose : AppColors.textMuted,
                  size: 20,
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                color: AppColors.surfaceElevated,
                onSelected: onMenuSelected,
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'play',
                    child: Text('تشغيل الآن'),
                  ),
                  if (item.type == MediaType.video)
                    const PopupMenuItem(
                      value: 'audio_only',
                      child: Text('تشغيل كصوت فقط'),
                    ),
                  const PopupMenuItem(
                    value: 'sync',
                    child: Text('إرسال إلى وضع «معاً»'),
                  ),
                  const PopupMenuItem(
                    value: 'queue',
                    child: Text('إضافة لقائمة الانتظار'),
                  ),
                  const PopupMenuItem(
                    value: 'playlist',
                    child: Text('إضافة لقائمة تشغيل'),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'حذف من المكتبة',
                      style: TextStyle(color: AppColors.rose),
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
