import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_item.dart';

class LibraryStore extends ChangeNotifier {
  static const String _kItemsKey = 'sada_media_items_v1';
  static const String _kPlaylistsKey = 'sada_media_playlists_v1';
  static const String _kMixesKey = 'sada_media_mixes_v1';
  static const String _kSettingsKey = 'sada_media_settings_v1';

  SharedPreferences? _prefs;
  bool _initialized = false;

  final List<MediaItem> _items = [];
  final List<MediaPlaylist> _playlists = [];
  final List<SyncMix> _mixes = [];

  bool _autoPlayNext = true;
  bool _defaultVideoLoop = false;
  bool _audioOnlyForVideosByDefault = false;
  bool _seededDemosOnce = false;

  bool get initialized => _initialized;
  List<MediaItem> get items => List.unmodifiable(_items);
  List<MediaPlaylist> get playlists => List.unmodifiable(_playlists);
  List<SyncMix> get mixes => List.unmodifiable(_mixes);
  bool get autoPlayNext => _autoPlayNext;
  bool get defaultVideoLoop => _defaultVideoLoop;
  bool get audioOnlyForVideosByDefault => _audioOnlyForVideosByDefault;

  List<MediaItem> get videos =>
      _items.where((i) => i.type == MediaType.video).toList();

  List<MediaItem> get audios =>
      _items.where((i) => i.type == MediaType.audio).toList();

  List<MediaItem> get favorites => _items.where((i) => i.isFavorite).toList();

  List<MediaItem> get recentlyPlayed {
    final played = _items.where((i) => i.lastPlayedAt != null).toList();
    played.sort((a, b) => b.lastPlayedAt!.compareTo(a.lastPlayedAt!));
    return played.take(10).toList();
  }

  MediaItem? findById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();

    final settingsRaw = _prefs?.getString(_kSettingsKey);
    if (settingsRaw != null) {
      try {
        final map = jsonDecode(settingsRaw) as Map<String, dynamic>;
        _autoPlayNext = map['autoPlayNext'] as bool? ?? true;
        _defaultVideoLoop = map['defaultVideoLoop'] as bool? ?? false;
        _audioOnlyForVideosByDefault =
            map['audioOnlyForVideosByDefault'] as bool? ?? false;
        _seededDemosOnce = map['seededDemosOnce'] as bool? ?? false;
      } catch (_) {}
    }

    final itemsRaw = _prefs?.getString(_kItemsKey);
    if (itemsRaw != null) {
      try {
        final list = jsonDecode(itemsRaw) as List<dynamic>;
        _items.clear();
        for (final entry in list) {
          _items.add(MediaItem.fromJson(entry as Map<String, dynamic>));
        }
      } catch (_) {}
    }

    final playlistsRaw = _prefs?.getString(_kPlaylistsKey);
    if (playlistsRaw != null) {
      try {
        final list = jsonDecode(playlistsRaw) as List<dynamic>;
        _playlists.clear();
        for (final entry in list) {
          _playlists.add(MediaPlaylist.fromJson(entry as Map<String, dynamic>));
        }
      } catch (_) {}
    }

    final mixesRaw = _prefs?.getString(_kMixesKey);
    if (mixesRaw != null) {
      try {
        final list = jsonDecode(mixesRaw) as List<dynamic>;
        _mixes.clear();
        for (final entry in list) {
          _mixes.add(SyncMix.fromJson(entry as Map<String, dynamic>));
        }
      } catch (_) {}
    }

    if (!_seededDemosOnce && _items.isEmpty) {
      _seedDemoItems();
      _seededDemosOnce = true;
      await _persistAll();
    }

    _initialized = true;
    notifyListeners();
  }

  void _seedDemoItems() {
    final now = DateTime.now();
    _items.addAll([
      MediaItem(
        id: 'demo_night_breeze',
        title: 'نسيم الليل',
        subtitle: 'موسيقى هادئة مدمجة • استمع فوراً',
        type: MediaType.audio,
        sourceKind: MediaSourceKind.asset,
        path: 'audio/night_breeze.wav',
        paletteIndex: 0,
        isFavorite: true,
        isDemo: true,
        addedAt: now,
        durationMs: 10000,
      ),
      MediaItem(
        id: 'demo_oasis_calm',
        title: 'هدوء الواحة',
        subtitle: 'أجواء مريحة مدمجة • مناسبة للدمج مع الفيديو',
        type: MediaType.audio,
        sourceKind: MediaSourceKind.asset,
        path: 'audio/oasis_calm.wav',
        paletteIndex: 1,
        isDemo: true,
        addedAt: now.subtract(const Duration(minutes: 1)),
        durationMs: 10000,
      ),
    ]);
    _playlists.add(
      MediaPlaylist(
        id: 'playlist_chill',
        name: 'سهرة هادئة',
        description: 'مجموعة مقاطع للموسيقى والاسترخاء',
        itemIds: const ['demo_night_breeze', 'demo_oasis_calm'],
        paletteIndex: 1,
        createdAt: now,
      ),
    );
  }

  Future<void> _persistItems() async {
    await _prefs?.setString(
      _kItemsKey,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistPlaylists() async {
    await _prefs?.setString(
      _kPlaylistsKey,
      jsonEncode(_playlists.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistMixes() async {
    await _prefs?.setString(
      _kMixesKey,
      jsonEncode(_mixes.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistSettings() async {
    await _prefs?.setString(
      _kSettingsKey,
      jsonEncode({
        'autoPlayNext': _autoPlayNext,
        'defaultVideoLoop': _defaultVideoLoop,
        'audioOnlyForVideosByDefault': _audioOnlyForVideosByDefault,
        'seededDemosOnce': _seededDemosOnce,
      }),
    );
  }

  Future<void> _persistAll() async {
    await Future.wait([
      _persistItems(),
      _persistPlaylists(),
      _persistMixes(),
      _persistSettings(),
    ]);
  }

  Future<MediaItem> addItem({
    required String title,
    String subtitle = '',
    required MediaType type,
    required MediaSourceKind sourceKind,
    required String path,
    int? durationMs,
  }) async {
    // Avoid duplicates with the exact same path
    final existingIdx = _items.indexWhere((e) => e.path == path);
    if (existingIdx != -1) {
      return _items[existingIdx];
    }
    final id = 'm_${DateTime.now().microsecondsSinceEpoch}_${_items.length}';
    final item = MediaItem(
      id: id,
      title: title.trim().isEmpty ? 'بدون عنوان' : title.trim(),
      subtitle: subtitle.trim().isEmpty
          ? (type == MediaType.video ? 'ملف فيديو' : 'مقطع صوتي')
          : subtitle.trim(),
      type: type,
      sourceKind: sourceKind,
      path: path,
      paletteIndex: (_items.length + (type == MediaType.video ? 2 : 0)) %
          kArtworkPalettes.length,
      addedAt: DateTime.now(),
      durationMs: durationMs,
    );
    _items.insert(0, item);
    await _persistItems();
    notifyListeners();
    return item;
  }

  Future<void> removeItem(String id) async {
    _items.removeWhere((e) => e.id == id);
    for (var i = 0; i < _playlists.length; i++) {
      final p = _playlists[i];
      if (p.itemIds.contains(id)) {
        _playlists[i] = p.copyWith(
          itemIds: p.itemIds.where((itemId) => itemId != id).toList(),
        );
      }
    }
    _mixes.removeWhere((m) => m.videoId == id || m.audioId == id);
    await Future.wait([_persistItems(), _persistPlaylists(), _persistMixes()]);
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(isFavorite: !_items[idx].isFavorite);
    await _persistItems();
    notifyListeners();
  }

  Future<void> renameItem(String id, String title, String subtitle) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(
      title: title.trim().isEmpty ? _items[idx].title : title.trim(),
      subtitle: subtitle.trim(),
    );
    await _persistItems();
    notifyListeners();
  }

  Future<void> recordPlay(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(
      playCount: _items[idx].playCount + 1,
      lastPlayedAt: DateTime.now(),
    );
    await _persistItems();
    notifyListeners();
  }

  Future<void> updateDuration(String id, Duration duration) async {
    if (duration.inMilliseconds <= 0) return;
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    if (_items[idx].durationMs == duration.inMilliseconds) return;
    _items[idx] = _items[idx].copyWith(durationMs: duration.inMilliseconds);
    await _persistItems();
    notifyListeners();
  }

  Future<MediaPlaylist> createPlaylist({
    required String name,
    String description = '',
    List<String> itemIds = const [],
  }) async {
    final playlist = MediaPlaylist(
      id: 'pl_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'قائمة جديدة' : name.trim(),
      description: description.trim(),
      itemIds: List<String>.from(itemIds),
      paletteIndex: _playlists.length % kArtworkPalettes.length,
      createdAt: DateTime.now(),
    );
    _playlists.insert(0, playlist);
    await _persistPlaylists();
    notifyListeners();
    return playlist;
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    await _persistPlaylists();
    notifyListeners();
  }

  Future<void> addItemToPlaylist(String playlistId, String itemId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final p = _playlists[idx];
    if (p.itemIds.contains(itemId)) return;
    _playlists[idx] = p.copyWith(itemIds: [...p.itemIds, itemId]);
    await _persistPlaylists();
    notifyListeners();
  }

  Future<void> removeItemFromPlaylist(String playlistId, String itemId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final p = _playlists[idx];
    _playlists[idx] = p.copyWith(
      itemIds: p.itemIds.where((id) => id != itemId).toList(),
    );
    await _persistPlaylists();
    notifyListeners();
  }

  Future<void> saveMix({
    required String name,
    required String videoId,
    required String audioId,
    required double videoVolume,
    required double audioVolume,
  }) async {
    final mix = SyncMix(
      id: 'mix_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'مزيج متزامن' : name.trim(),
      videoId: videoId,
      audioId: audioId,
      videoVolume: videoVolume,
      audioVolume: audioVolume,
      createdAt: DateTime.now(),
    );
    _mixes.insert(0, mix);
    await _persistMixes();
    notifyListeners();
  }

  Future<void> deleteMix(String id) async {
    _mixes.removeWhere((m) => m.id == id);
    await _persistMixes();
    notifyListeners();
  }

  Future<void> setAutoPlayNext(bool value) async {
    _autoPlayNext = value;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setDefaultVideoLoop(bool value) async {
    _defaultVideoLoop = value;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setAudioOnlyForVideosByDefault(bool value) async {
    _audioOnlyForVideosByDefault = value;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> restoreDemoItems() async {
    _seedDemoItems();
    await _persistAll();
    notifyListeners();
  }

  Future<void> removeDemoItems() async {
    final demoIds = _items.where((i) => i.isDemo).map((i) => i.id).toSet();
    _items.removeWhere((i) => i.isDemo);
    for (var i = 0; i < _playlists.length; i++) {
      final p = _playlists[i];
      _playlists[i] = p.copyWith(
        itemIds: p.itemIds.where((id) => !demoIds.contains(id)).toList(),
      );
    }
    _mixes.removeWhere(
      (m) => demoIds.contains(m.videoId) || demoIds.contains(m.audioId),
    );
    await Future.wait([_persistItems(), _persistPlaylists(), _persistMixes()]);
    notifyListeners();
  }

  Future<void> clearAllLibrary() async {
    _items.clear();
    _playlists.clear();
    _mixes.clear();
    await _persistAll();
    notifyListeners();
  }
}
