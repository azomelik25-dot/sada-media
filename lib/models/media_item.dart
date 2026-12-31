import 'package:material_ui/material_ui.dart';

enum MediaType { video, audio }

enum MediaSourceKind { localFile, networkUrl, asset }

enum PlaybackRepeatMode { off, all, one }

class AppColors {
  static const Color bg = Color(0xFF0A0B10);
  static const Color surface = Color(0xFF141621);
  static const Color surfaceElevated = Color(0xFF1D2030);
  static const Color border = Color(0xFF282C42);
  static const Color primary = Color(0xFF7C5CFF);
  static const Color teal = Color(0xFF00D4B4);
  static const Color rose = Color(0xFFFF6B8A);
  static const Color amber = Color(0xFFFFB547);
  static const Color textPrimary = Color(0xFFF4F5FA);
  static const Color textSecondary = Color(0xFF9AA0B8);
  static const Color textMuted = Color(0xFF666C85);
}

class MediaItem {
  final String id;
  final String title;
  final String subtitle;
  final MediaType type;
  final MediaSourceKind sourceKind;
  final String path;
  final int paletteIndex;
  final bool isFavorite;
  final bool isDemo;
  final int playCount;
  final DateTime addedAt;
  final DateTime? lastPlayedAt;
  final int? durationMs;

  const MediaItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.sourceKind,
    required this.path,
    required this.paletteIndex,
    this.isFavorite = false,
    this.isDemo = false,
    this.playCount = 0,
    required this.addedAt,
    this.lastPlayedAt,
    this.durationMs,
  });

  MediaItem copyWith({
    String? title,
    String? subtitle,
    bool? isFavorite,
    int? playCount,
    DateTime? lastPlayedAt,
    int? durationMs,
    int? paletteIndex,
  }) {
    return MediaItem(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      type: type,
      sourceKind: sourceKind,
      path: path,
      paletteIndex: paletteIndex ?? this.paletteIndex,
      isFavorite: isFavorite ?? this.isFavorite,
      isDemo: isDemo,
      playCount: playCount ?? this.playCount,
      addedAt: addedAt,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      durationMs: durationMs ?? this.durationMs,
    );
  }

  String get sourceLabel {
    if (isDemo) return 'مدمج تجريبي';
    switch (sourceKind) {
      case MediaSourceKind.localFile:
        return 'ملف محلي';
      case MediaSourceKind.networkUrl:
        return 'رابط مباشر';
      case MediaSourceKind.asset:
        return 'مدمج';
    }
  }

  String get formattedDuration {
    if (durationMs == null || durationMs! <= 0) {
      return type == MediaType.video ? 'فيديو' : 'موسيقى';
    }
    return formatDuration(Duration(milliseconds: durationMs!));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'type': type.name,
        'sourceKind': sourceKind.name,
        'path': path,
        'paletteIndex': paletteIndex,
        'isFavorite': isFavorite,
        'isDemo': isDemo,
        'playCount': playCount,
        'addedAt': addedAt.toIso8601String(),
        'lastPlayedAt': lastPlayedAt?.toIso8601String(),
        'durationMs': durationMs,
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    return MediaItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'بدون عنوان',
      subtitle: json['subtitle'] as String? ?? '',
      type: MediaType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MediaType.audio,
      ),
      sourceKind: MediaSourceKind.values.firstWhere(
        (e) => e.name == json['sourceKind'],
        orElse: () => MediaSourceKind.localFile,
      ),
      path: json['path'] as String,
      paletteIndex: (json['paletteIndex'] as num?)?.toInt() ?? 0,
      isFavorite: json['isFavorite'] as bool? ?? false,
      isDemo: json['isDemo'] as bool? ?? false,
      playCount: (json['playCount'] as num?)?.toInt() ?? 0,
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.now(),
      lastPlayedAt: json['lastPlayedAt'] != null
          ? DateTime.tryParse(json['lastPlayedAt'] as String)
          : null,
      durationMs: (json['durationMs'] as num?)?.toInt(),
    );
  }
}

class MediaPlaylist {
  final String id;
  final String name;
  final String description;
  final List<String> itemIds;
  final int paletteIndex;
  final DateTime createdAt;

  const MediaPlaylist({
    required this.id,
    required this.name,
    this.description = '',
    required this.itemIds,
    required this.paletteIndex,
    required this.createdAt,
  });

  MediaPlaylist copyWith({
    String? name,
    String? description,
    List<String>? itemIds,
    int? paletteIndex,
  }) {
    return MediaPlaylist(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      itemIds: itemIds ?? this.itemIds,
      paletteIndex: paletteIndex ?? this.paletteIndex,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'itemIds': itemIds,
        'paletteIndex': paletteIndex,
        'createdAt': createdAt.toIso8601String(),
      };

  factory MediaPlaylist.fromJson(Map<String, dynamic> json) {
    return MediaPlaylist(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'قائمة تشغيل',
      description: json['description'] as String? ?? '',
      itemIds: ((json['itemIds'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      paletteIndex: (json['paletteIndex'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class SyncMix {
  final String id;
  final String name;
  final String videoId;
  final String audioId;
  final double videoVolume;
  final double audioVolume;
  final DateTime createdAt;

  const SyncMix({
    required this.id,
    required this.name,
    required this.videoId,
    required this.audioId,
    required this.videoVolume,
    required this.audioVolume,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'videoId': videoId,
        'audioId': audioId,
        'videoVolume': videoVolume,
        'audioVolume': audioVolume,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SyncMix.fromJson(Map<String, dynamic> json) {
    return SyncMix(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'مزيج متزامن',
      videoId: json['videoId'] as String,
      audioId: json['audioId'] as String,
      videoVolume: (json['videoVolume'] as num?)?.toDouble() ?? 0.2,
      audioVolume: (json['audioVolume'] as num?)?.toDouble() ?? 0.9,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

String formatDuration(Duration d) {
  final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:$mm:$ss';
  }
  return '$mm:$ss';
}

const List<List<Color>> kArtworkPalettes = [
  [Color(0xFF7C5CFF), Color(0xFF2B1C6E)],
  [Color(0xFF00D4B4), Color(0xFF0A4754)],
  [Color(0xFFFF6B8A), Color(0xFF5A1D38)],
  [Color(0xFFFFB547), Color(0xFF6B3510)],
  [Color(0xFF38BDF8), Color(0xFF172D66)],
  [Color(0xFFA855F7), Color(0xFF43165E)],
  [Color(0xFF34D399), Color(0xFF103F3A)],
  [Color(0xFFFB7185), Color(0xFF4B1D3F)],
];

const Set<String> kVideoExtensions = {
  'mp4',
  'mkv',
  'webm',
  'mov',
  'avi',
  '3gp',
  'm4v',
  'flv',
  'ts',
};

const Set<String> kAudioExtensions = {
  'mp3',
  'm4a',
  'wav',
  'ogg',
  'flac',
  'aac',
  'opus',
  'wma',
  'amr',
};

MediaType detectMediaTypeFromName(String nameOrUrl) {
  final clean = nameOrUrl.split('?').first.split('#').first.toLowerCase();
  final dot = clean.lastIndexOf('.');
  if (dot != -1 && dot < clean.length - 1) {
    final ext = clean.substring(dot + 1);
    if (kVideoExtensions.contains(ext) || ext == 'm3u8') {
      return MediaType.video;
    }
    if (kAudioExtensions.contains(ext)) {
      return MediaType.audio;
    }
  }
  if (clean.contains('video') || clean.contains('.m3u8')) {
    return MediaType.video;
  }
  return MediaType.audio;
}

String cleanTitleFromPath(String pathOrName) {
  final decoded = Uri.decodeComponent(pathOrName.split('?').first);
  final slash = decoded.lastIndexOf('/');
  final base = slash >= 0 ? decoded.substring(slash + 1) : decoded;
  final dot = base.lastIndexOf('.');
  final noExt = dot > 0 ? base.substring(0, dot) : base;
  return noExt.replaceAll(RegExp(r'[_]+'), ' ').trim();
}
