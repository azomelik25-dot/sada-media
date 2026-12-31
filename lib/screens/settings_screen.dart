import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';
import '../services/library_store.dart';
import '../services/playback_controller.dart';

class SettingsScreen extends StatelessWidget {
  final LibraryStore store;
  final PlaybackController playback;

  const SettingsScreen({
    super.key,
    required this.store,
    required this.playback,
  });

  @override
  Widget build(BuildContext context) {
    final demoCount = store.items.where((i) => i.isDemo).length;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
      children: [
        const Text(
          'الإعدادات',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'خصّص تجربة تشغيل الفيديو والموسيقى',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
        ),
        const SizedBox(height: 18),

        // Library stats card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatColumn(
                value: '${store.videos.length}',
                label: 'فيديو',
                color: AppColors.rose,
              ),
              _StatColumn(
                value: '${store.audios.length}',
                label: 'موسيقى',
                color: AppColors.teal,
              ),
              _StatColumn(
                value: '${store.playlists.length}',
                label: 'قائمة',
                color: AppColors.primary,
              ),
              _StatColumn(
                value: '${store.mixes.length}',
                label: 'مزيج',
                color: AppColors.amber,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        const _SectionTitle('تفضيلات التشغيل'),
        _SettingsCard(
          children: [
            SwitchListTile(
              value: store.autoPlayNext,
              onChanged: store.setAutoPlayNext,
              activeThumbColor: AppColors.teal,
              title: const Text(
                'التشغيل التلقائي للعنصر التالي',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'الانتقال مباشرة للفيديو أو المقطع التالي عند الانتهاء',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            SwitchListTile(
              value: store.defaultVideoLoop,
              onChanged: store.setDefaultVideoLoop,
              activeThumbColor: AppColors.teal,
              title: const Text(
                'تكرار الفيديوهات افتراضياً',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'إعادة تشغيل الفيديو تلقائياً في حلقة مستمرة',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            SwitchListTile(
              value: store.audioOnlyForVideosByDefault,
              onChanged: store.setAudioOnlyForVideosByDefault,
              activeThumbColor: AppColors.teal,
              title: const Text(
                'بدء الفيديوهات بوضع الصوت فقط',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'مثالي للاستماع للموسيقى المصوّرة في الخلفية',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        const _SectionTitle('إدارة المكتبة'),
        _SettingsCard(
          children: [
            if (demoCount > 0)
              ListTile(
                leading: const Icon(
                  Icons.cleaning_services_rounded,
                  color: AppColors.amber,
                ),
                title: const Text(
                  'حذف المقاطع التجريبية المدمجة',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
                ),
                subtitle: Text(
                  'يوجد حالياً $demoCount مقاطع تجريبية',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                onTap: () async {
                  await store.removeDemoItems();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حذف المقاطع التجريبية')),
                    );
                  }
                },
              )
            else
              ListTile(
                leading: const Icon(
                  Icons.restore_rounded,
                  color: AppColors.teal,
                ),
                title: const Text(
                  'استعادة المقاطع التجريبية المدمجة',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
                ),
                onTap: () async {
                  await store.restoreDemoItems();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تمت استعادة المقاطع التجريبية'),
                      ),
                    );
                  }
                },
              ),
            const Divider(color: AppColors.border, height: 1),
            ListTile(
              leading: const Icon(
                Icons.delete_forever_rounded,
                color: AppColors.rose,
              ),
              title: const Text(
                'مسح المكتبة بالكامل',
                style: TextStyle(color: AppColors.rose, fontSize: 14),
              ),
              subtitle: const Text(
                'يحذف القوائم والأمزجة والروابط (لا يحذف ملفات هاتفك الأصلية)',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              onTap: () => _confirmClear(context),
            ),
          ],
        ),
        const SizedBox(height: 18),

        const _SectionTitle('الصيغ المدعومة'),
        const _SettingsCard(
          children: [
            ListTile(
              leading: Icon(Icons.videocam_rounded, color: AppColors.rose),
              title: Text(
                'الفيديو',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
              ),
              subtitle: Text(
                'MP4, MKV, WebM, MOV, AVI, 3GP, M4V, HLS (M3U8)',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
            Divider(color: AppColors.border, height: 1),
            ListTile(
              leading: Icon(Icons.music_note_rounded, color: AppColors.teal),
              title: Text(
                'الصوت والموسيقى',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
              ),
              subtitle: Text(
                'MP3, M4A, WAV, OGG, FLAC, AAC, OPUS',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        Center(
          child: Column(
            children: [
              const Text(
                'صدى ميديا — الإصدار 1.0.0',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'مشغّل موحّد للفيديوهات والموسيقى مع دعم التشغيل المتزامن',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted.withValues(alpha: 0.9),
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'تأكيد مسح المكتبة',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: const Text(
            'سيتم إزالة جميع العناصر وقوائم التشغيل والأمزجة من التطبيق. ملفاتك الأصلية على الهاتف لن تتأثر.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('مسح الكل'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await playback.stopAndClose();
      await playback.pauseSync();
      await playback.clearSyncVideo();
      await playback.clearSyncAudio();
      await store.clearAllLibrary();
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _StatColumn({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}
