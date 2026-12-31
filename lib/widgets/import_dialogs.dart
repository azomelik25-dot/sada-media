import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';
import '../services/library_store.dart';
import 'artwork_card.dart';

Future<List<MediaItem>> importLocalMedia(
  BuildContext context,
  LibraryStore store, {
  MediaType? onlyType,
}) async {
  try {
    final allowed = onlyType == MediaType.video
        ? kVideoExtensions.toList()
        : onlyType == MediaType.audio
            ? kAudioExtensions.toList()
            : [...kVideoExtensions, ...kAudioExtensions];

    final files = await FilePicker.pickFiles(
      dialogTitle: onlyType == MediaType.video
          ? 'اختر ملفات فيديو'
          : onlyType == MediaType.audio
              ? 'اختر ملفات موسيقى'
              : 'اختر فيديوهات أو موسيقى',
      type: FileType.custom,
      allowedExtensions: allowed,
    );

    if (files.isEmpty) return [];

    final added = <MediaItem>[];
    for (final file in files) {
      final path = file.path;
      if (path == null || path.isEmpty) continue;
      final detectedType = onlyType ?? detectMediaTypeFromName(file.name);
      final title = cleanTitleFromPath(file.name);
      final ext = (file.extension ?? '').toUpperCase();
      final item = await store.addItem(
        title: title,
        subtitle: ext.isNotEmpty
            ? '${detectedType == MediaType.video ? 'فيديو' : 'موسيقى'} • $ext'
            : (detectedType == MediaType.video ? 'ملف فيديو' : 'مقطع صوتي'),
        type: detectedType,
        sourceKind: MediaSourceKind.localFile,
        path: path,
      );
      added.add(item);
    }

    if (context.mounted) {
      if (added.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              added.length == 1
                  ? 'تمت إضافة «${added.first.title}» إلى المكتبة'
                  : 'تمت إضافة ${added.length} ملفات إلى المكتبة',
            ),
            backgroundColor: AppColors.surfaceElevated,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر الوصول إلى مسار الملف المحدد.'),
            backgroundColor: AppColors.surfaceElevated,
          ),
        );
      }
    }
    return added;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('حدث خطأ أثناء فتح منتقي الملفات.'),
          backgroundColor: AppColors.surfaceElevated,
        ),
      );
    }
    return [];
  }
}

Future<MediaItem?> showAddUrlDialog(
  BuildContext context,
  LibraryStore store, {
  MediaType initialType = MediaType.video,
}) async {
  final urlCtrl = TextEditingController();
  final titleCtrl = TextEditingController();
  MediaType selectedType = initialType;

  final result = await showDialog<MediaItem?>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'إضافة رابط مباشر',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 18),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'أدخل رابط مباشر لفيديو (MP4/M3U8) أو موسيقى (MP3/WAV/AAC).',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<MediaType>(
                      segments: const [
                        ButtonSegment(
                          value: MediaType.video,
                          label: Text('فيديو'),
                          icon: Icon(Icons.videocam_rounded, size: 18),
                        ),
                        ButtonSegment(
                          value: MediaType.audio,
                          label: Text('موسيقى'),
                          icon: Icon(Icons.music_note_rounded, size: 18),
                        ),
                      ],
                      selected: {selectedType},
                      onSelectionChanged: (set) {
                        setState(() => selectedType = set.first);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: urlCtrl,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'الرابط (URL)',
                        hintText: 'https://example.com/media.mp4',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (val) {
                        final guessed = detectMediaTypeFromName(val);
                        if (val.contains('.mp4') ||
                            val.contains('.m3u8') ||
                            val.contains('.mp3') ||
                            val.contains('.wav')) {
                          setState(() => selectedType = guessed);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'العنوان (اختياري)',
                        hintText: 'مثال: وثائقي الطبيعة',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () async {
                    final rawUrl = urlCtrl.text.trim();
                    final uri = Uri.tryParse(rawUrl);
                    if (rawUrl.isEmpty ||
                        uri == null ||
                        !(uri.scheme == 'http' || uri.scheme == 'https')) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'يرجى إدخال رابط صحيح يبدأ بـ http:// أو https://',
                          ),
                        ),
                      );
                      return;
                    }
                    final title = titleCtrl.text.trim().isNotEmpty
                        ? titleCtrl.text.trim()
                        : cleanTitleFromPath(rawUrl);
                    final item = await store.addItem(
                      title: title.isEmpty ? 'رابط وسائط' : title,
                      subtitle: uri.host.isNotEmpty ? uri.host : 'بث مباشر',
                      type: selectedType,
                      sourceKind: MediaSourceKind.networkUrl,
                      path: rawUrl,
                    );
                    if (ctx.mounted) Navigator.pop(ctx, item);
                  },
                  child: const Text('إضافة'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  urlCtrl.dispose();
  titleCtrl.dispose();
  return result;
}

Future<void> showCreatePlaylistDialog(
  BuildContext context,
  LibraryStore store, {
  MediaItem? initialItem,
}) async {
  final nameCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'قائمة تشغيل جديدة',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'اسم القائمة',
                hintText: 'مثال: المفضلة للسيارة',
                filled: true,
                fillColor: AppColors.surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'وصف مختصر (اختياري)',
                filled: true,
                fillColor: AppColors.surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await store.createPlaylist(
                name: nameCtrl.text,
                description: descCtrl.text,
                itemIds: initialItem != null ? [initialItem.id] : const [],
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('إنشاء'),
          ),
        ],
      ),
    ),
  );
  nameCtrl.dispose();
  descCtrl.dispose();
}

Future<void> showAddToPlaylistSheet(
  BuildContext context,
  LibraryStore store,
  MediaItem item,
) async {
  await showModalBottomSheet<void>(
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
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'إضافة إلى قائمة تشغيل',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add_rounded, color: AppColors.primary),
                ),
                title: const Text(
                  'إنشاء قائمة جديدة',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  showCreatePlaylistDialog(context, store, initialItem: item);
                },
              ),
              const Divider(color: AppColors.border),
              if (store.playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'لا توجد قوائم بعد.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: store.playlists.length,
                    itemBuilder: (_, idx) {
                      final p = store.playlists[idx];
                      final alreadyIn = p.itemIds.contains(item.id);
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        leading: ArtworkCard(
                          paletteIndex: p.paletteIndex,
                          type: MediaType.audio,
                          size: 42,
                          borderRadius: 12,
                          overrideIcon: Icons.queue_music_rounded,
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(color: AppColors.textPrimary),
                        ),
                        subtitle: Text(
                          '${p.itemIds.length} عناصر',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: Icon(
                          alreadyIn
                              ? Icons.check_circle_rounded
                              : Icons.add_circle_outline_rounded,
                          color: alreadyIn
                              ? AppColors.teal
                              : AppColors.textSecondary,
                        ),
                        onTap: () async {
                          await store.addItemToPlaylist(p.id, item.id);
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  alreadyIn
                                      ? 'موجود بالفعل في «${p.name}»'
                                      : 'تمت الإضافة إلى «${p.name}»',
                                ),
                              ),
                            );
                          }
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

Future<MediaItem?> showMediaPickerSheet(
  BuildContext context,
  LibraryStore store, {
  required MediaType type,
}) async {
  return showModalBottomSheet<MediaItem?>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) {
          final items =
              type == MediaType.video ? store.videos : store.audios;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        type == MediaType.video
                            ? 'اختر فيديو للعرض'
                            : 'اختر مقطعاً موسيقياً',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final added = await importLocalMedia(
                          context,
                          store,
                          onlyType: type,
                        );
                        if (added.isNotEmpty && ctx.mounted) {
                          Navigator.pop(ctx, added.first);
                        }
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('استيراد'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                type == MediaType.video
                                    ? Icons.videocam_off_rounded
                                    : Icons.music_off_rounded,
                                size: 46,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                type == MediaType.video
                                    ? 'لا توجد فيديوهات في المكتبة بعد'
                                    : 'لا توجد مقاطع موسيقية في المكتبة بعد',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () async {
                                  final added = await importLocalMedia(
                                    context,
                                    store,
                                    onlyType: type,
                                  );
                                  if (added.isNotEmpty && ctx.mounted) {
                                    Navigator.pop(ctx, added.first);
                                  }
                                },
                                icon: const Icon(Icons.upload_file_rounded),
                                label: Text(
                                  type == MediaType.video
                                      ? 'استيراد فيديو من الجهاز'
                                      : 'استيراد موسيقى من الجهاز',
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: () async {
                                  final added = await showAddUrlDialog(
                                    context,
                                    store,
                                    initialType: type,
                                  );
                                  if (added != null && ctx.mounted) {
                                    Navigator.pop(ctx, added);
                                  }
                                },
                                icon: const Icon(Icons.link_rounded),
                                label: const Text('أو إضافة رابط مباشر'),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 6),
                          itemBuilder: (_, idx) {
                            final item = items[idx];
                            return ListTile(
                              tileColor: AppColors.surfaceElevated,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              leading: ArtworkCard(
                                paletteIndex: item.paletteIndex,
                                type: item.type,
                                size: 46,
                                borderRadius: 12,
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${item.sourceLabel} • ${item.formattedDuration}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.check_circle_outline_rounded,
                                color: AppColors.teal,
                              ),
                              onTap: () => Navigator.pop(ctx, item),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
