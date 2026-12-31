import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../models/media_item.dart';
import 'library_store.dart';

class PlaybackController extends ChangeNotifier {
  final LibraryStore store;

  PlaybackController(this.store) {
    _configureAudioPlayer(_audioPlayer);
    _configureAudioPlayer(_syncAudioPlayer);
    _setupAudioListeners();
    _setupSyncAudioListeners();
  }

  final AudioPlayer _audioPlayer = AudioPlayer(playerId: 'sada_solo_audio');
  VideoPlayerController? _videoController;

  // Simultaneous Sync Mode players (Video + Music together)
  final AudioPlayer _syncAudioPlayer = AudioPlayer(playerId: 'sada_sync_audio');
  VideoPlayerController? _syncVideoController;

  // Solo playback state
  List<MediaItem> _queue = [];
  int _currentIndex = -1;
  bool _isLoading = false;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _playbackSpeed = 1.0;
  double _volume = 1.0;
  bool _shuffle = false;
  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.all;
  bool _videoAudioOnlyMode = false;
  bool _videoFillScreen = false;
  String? _errorMessage;

  // Sync mode state
  MediaItem? _syncVideoItem;
  MediaItem? _syncAudioItem;
  bool _syncVideoLoading = false;
  bool _syncAudioLoading = false;
  bool _syncVideoReady = false;
  bool _syncAudioReady = false;
  bool _syncPlaying = false;
  double _syncVideoVolume = 0.25;
  double _syncAudioVolume = 0.90;
  Duration _syncVideoPosition = Duration.zero;
  Duration _syncVideoDuration = Duration.zero;
  Duration _syncAudioPosition = Duration.zero;
  Duration _syncAudioDuration = Duration.zero;
  String? _syncError;

  // Sleep timer
  Timer? _sleepTimer;
  Timer? _sleepTickTimer;
  Duration? _sleepRemaining;

  // Subscriptions
  StreamSubscription<PlayerState>? _audioStateSub;
  StreamSubscription<Duration>? _audioPosSub;
  StreamSubscription<Duration>? _audioDurSub;
  StreamSubscription<void>? _audioCompleteSub;

  StreamSubscription<PlayerState>? _syncAudioStateSub;
  StreamSubscription<Duration>? _syncAudioPosSub;
  StreamSubscription<Duration>? _syncAudioDurSub;

  bool _handlingCompletion = false;

  // Solo getters
  List<MediaItem> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  MediaItem? get currentItem =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;
  VideoPlayerController? get videoController => _videoController;
  bool get isLoading => _isLoading;
  bool get isPlaying => _isPlaying;
  Duration get position => _position;
  Duration get duration => _duration;
  double get playbackSpeed => _playbackSpeed;
  double get volume => _volume;
  bool get shuffle => _shuffle;
  PlaybackRepeatMode get repeatMode => _repeatMode;
  bool get videoAudioOnlyMode => _videoAudioOnlyMode;
  bool get videoFillScreen => _videoFillScreen;
  String? get errorMessage => _errorMessage;
  Duration? get sleepRemaining => _sleepRemaining;
  bool get hasActiveMedia => currentItem != null;

  // Sync getters
  MediaItem? get syncVideoItem => _syncVideoItem;
  MediaItem? get syncAudioItem => _syncAudioItem;
  VideoPlayerController? get syncVideoController => _syncVideoController;
  bool get syncVideoLoading => _syncVideoLoading;
  bool get syncAudioLoading => _syncAudioLoading;
  bool get syncVideoReady => _syncVideoReady;
  bool get syncAudioReady => _syncAudioReady;
  bool get syncPlaying => _syncPlaying;
  double get syncVideoVolume => _syncVideoVolume;
  double get syncAudioVolume => _syncAudioVolume;
  Duration get syncVideoPosition => _syncVideoPosition;
  Duration get syncVideoDuration => _syncVideoDuration;
  Duration get syncAudioPosition => _syncAudioPosition;
  Duration get syncAudioDuration => _syncAudioDuration;
  String? get syncError => _syncError;

  Future<void> _configureAudioPlayer(AudioPlayer player) async {
    try {
      await player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (_) {}
  }

  void _setupAudioListeners() {
    _audioStateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (currentItem?.type != MediaType.audio) return;
      _isPlaying = state == PlayerState.playing;
      notifyListeners();
    });

    _audioPosSub = _audioPlayer.onPositionChanged.listen((pos) {
      if (currentItem?.type != MediaType.audio) return;
      _position = pos;
      notifyListeners();
    });

    _audioDurSub = _audioPlayer.onDurationChanged.listen((dur) {
      final item = currentItem;
      if (item?.type != MediaType.audio) return;
      _duration = dur;
      if (item != null && dur.inMilliseconds > 0) {
        store.updateDuration(item.id, dur);
      }
      notifyListeners();
    });

    _audioCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (currentItem?.type != MediaType.audio) return;
      _onSoloTrackCompleted();
    });
  }

  void _setupSyncAudioListeners() {
    _syncAudioStateSub = _syncAudioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.playing && !_syncPlaying) {
        _syncPlaying = true;
        notifyListeners();
      }
    });

    _syncAudioPosSub = _syncAudioPlayer.onPositionChanged.listen((pos) {
      _syncAudioPosition = pos;
      notifyListeners();
    });

    _syncAudioDurSub = _syncAudioPlayer.onDurationChanged.listen((dur) {
      _syncAudioDuration = dur;
      final item = _syncAudioItem;
      if (item != null && dur.inMilliseconds > 0) {
        store.updateDuration(item.id, dur);
      }
      notifyListeners();
    });
  }

  void _onVideoControllerUpdate() {
    final vc = _videoController;
    if (vc == null || currentItem?.type != MediaType.video) return;
    final val = vc.value;
    if (val.hasError) {
      _errorMessage = 'تعذر تشغيل هذا الفيديو. تحقق من صيغة الملف أو الرابط.';
      _isPlaying = false;
      _isLoading = false;
      notifyListeners();
      return;
    }
    _position = val.position;
    if (val.duration > Duration.zero) {
      _duration = val.duration;
    }
    _isPlaying = val.isPlaying;
    final ended = val.isInitialized &&
        !val.isPlaying &&
        val.duration > Duration.zero &&
        val.position >= val.duration - const Duration(milliseconds: 250);
    if (ended && !_handlingCompletion) {
      _onSoloTrackCompleted();
    } else {
      notifyListeners();
    }
  }

  void _onSyncVideoUpdate() {
    final vc = _syncVideoController;
    if (vc == null) return;
    final val = vc.value;
    if (val.hasError) {
      _syncError = 'تعذر تشغيل الفيديو المحدد في وضع الدمج.';
      _syncVideoReady = false;
      _syncVideoLoading = false;
      notifyListeners();
      return;
    }
    _syncVideoPosition = val.position;
    if (val.duration > Duration.zero) {
      _syncVideoDuration = val.duration;
    }
    notifyListeners();
  }

  Future<void> _disposeSoloVideo() async {
    final vc = _videoController;
    _videoController = null;
    if (vc != null) {
      vc.removeListener(_onVideoControllerUpdate);
      await vc.dispose();
    }
  }

  Future<void> _disposeSyncVideo() async {
    final vc = _syncVideoController;
    _syncVideoController = null;
    _syncVideoReady = false;
    if (vc != null) {
      vc.removeListener(_onSyncVideoUpdate);
      await vc.dispose();
    }
  }

  Future<void> playItem(
    MediaItem item, {
    List<MediaItem>? fromQueue,
    bool? forceAudioOnly,
  }) async {
    if (fromQueue != null && fromQueue.isNotEmpty) {
      _queue = List<MediaItem>.from(fromQueue);
      final idx = _queue.indexWhere((e) => e.id == item.id);
      _currentIndex = idx >= 0 ? idx : 0;
    } else {
      final existingIdx = _queue.indexWhere((e) => e.id == item.id);
      if (existingIdx >= 0) {
        _currentIndex = existingIdx;
      } else {
        _queue = [item, ..._queue];
        _currentIndex = 0;
      }
    }

    _videoAudioOnlyMode = forceAudioOnly ??
        (item.type == MediaType.video && store.audioOnlyForVideosByDefault);

    // Pause simultaneous sync mode to avoid audio clash
    if (_syncPlaying) {
      await pauseSync();
    }

    await _loadAndPlayCurrent();
  }

  Future<void> _loadAndPlayCurrent() async {
    final item = currentItem;
    if (item == null) return;

    _isLoading = true;
    _errorMessage = null;
    _position = Duration.zero;
    _duration = item.durationMs != null
        ? Duration(milliseconds: item.durationMs!)
        : Duration.zero;
    notifyListeners();

    await _audioPlayer.stop();
    await _disposeSoloVideo();

    // Verify local file exists before loading
    if (item.sourceKind == MediaSourceKind.localFile &&
        !File(item.path).existsSync()) {
      _isLoading = false;
      _isPlaying = false;
      _errorMessage =
          'الملف غير موجود على الجهاز. قد يكون نُقل أو حُذف، أعد استيراده.';
      notifyListeners();
      return;
    }

    try {
      if (item.type == MediaType.video) {
        final options = VideoPlayerOptions(mixWithOthers: true);
        final VideoPlayerController vc;
        switch (item.sourceKind) {
          case MediaSourceKind.localFile:
            vc = VideoPlayerController.file(
              File(item.path),
              videoPlayerOptions: options,
            );
          case MediaSourceKind.networkUrl:
            vc = VideoPlayerController.networkUrl(
              Uri.parse(item.path),
              videoPlayerOptions: options,
            );
          case MediaSourceKind.asset:
            vc = VideoPlayerController.asset(
              item.path.startsWith('assets/') ? item.path : 'assets/${item.path}',
              videoPlayerOptions: options,
            );
        }
        _videoController = vc;
        await vc.initialize();
        if (_videoController != vc) {
          await vc.dispose();
          return;
        }
        vc.addListener(_onVideoControllerUpdate);
        await vc.setVolume(_volume);
        await vc.setPlaybackSpeed(_playbackSpeed);
        await vc.setLooping(
          store.defaultVideoLoop || _repeatMode == PlaybackRepeatMode.one,
        );
        _duration = vc.value.duration;
        if (_duration > Duration.zero) {
          store.updateDuration(item.id, _duration);
        }
        await vc.play();
        _isPlaying = true;
      } else {
        await _audioPlayer.setReleaseMode(
          _repeatMode == PlaybackRepeatMode.one ? ReleaseMode.loop : ReleaseMode.stop,
        );
        await _audioPlayer.setVolume(_volume);
        await _audioPlayer.setPlaybackRate(_playbackSpeed);
        final Source source;
        switch (item.sourceKind) {
          case MediaSourceKind.localFile:
            source = DeviceFileSource(item.path);
          case MediaSourceKind.networkUrl:
            source = UrlSource(item.path);
          case MediaSourceKind.asset:
            source = AssetSource(
              item.path.startsWith('assets/')
                  ? item.path.substring('assets/'.length)
                  : item.path,
            );
        }
        await _audioPlayer.play(source);
        _isPlaying = true;
      }

      store.recordPlay(item.id);
    } catch (e) {
      _isPlaying = false;
      _errorMessage = item.sourceKind == MediaSourceKind.networkUrl
          ? 'تعذر فتح الرابط المباشر. تأكد من الاتصال بالإنترنت وأن الرابط يعمل.'
          : 'تعذر تشغيل هذا الملف. قد تكون الصيغة غير مدعومة على هذا الجهاز.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _onSoloTrackCompleted() async {
    if (_handlingCompletion) return;
    _handlingCompletion = true;
    try {
      if (_repeatMode == PlaybackRepeatMode.one) {
        await seek(Duration.zero);
        await resume();
      } else if (store.autoPlayNext && _queue.length > 1) {
        final hasNext = _currentIndex < _queue.length - 1;
        if (hasNext || _repeatMode == PlaybackRepeatMode.all || _shuffle) {
          await skipNext();
        } else {
          _isPlaying = false;
          notifyListeners();
        }
      } else {
        _isPlaying = false;
        notifyListeners();
      }
    } finally {
      _handlingCompletion = false;
    }
  }

  Future<void> togglePlayPause() async {
    if (currentItem == null) return;
    if (_isPlaying) {
      await pause();
    } else {
      await resume();
    }
  }

  Future<void> pause() async {
    final item = currentItem;
    if (item == null) return;
    if (item.type == MediaType.video) {
      await _videoController?.pause();
    } else {
      await _audioPlayer.pause();
    }
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> resume() async {
    final item = currentItem;
    if (item == null) return;
    if (_syncPlaying) {
      await pauseSync();
    }
    if (item.type == MediaType.video) {
      final vc = _videoController;
      if (vc == null) {
        await _loadAndPlayCurrent();
        return;
      }
      if (vc.value.duration > Duration.zero &&
          vc.value.position >= vc.value.duration - const Duration(milliseconds: 250)) {
        await vc.seekTo(Duration.zero);
      }
      await vc.play();
    } else {
      if (_duration > Duration.zero &&
          _position >= _duration - const Duration(milliseconds: 250)) {
        await _audioPlayer.seek(Duration.zero);
      }
      await _audioPlayer.resume();
    }
    _isPlaying = true;
    notifyListeners();
  }

  Future<void> seek(Duration target) async {
    final item = currentItem;
    if (item == null) return;
    final clamped = Duration(
      milliseconds: target.inMilliseconds.clamp(
        0,
        _duration.inMilliseconds > 0
            ? _duration.inMilliseconds
            : target.inMilliseconds.abs() + 1,
      ),
    );
    _position = clamped;
    notifyListeners();
    if (item.type == MediaType.video) {
      await _videoController?.seekTo(clamped);
    } else {
      await _audioPlayer.seek(clamped);
    }
  }

  Future<void> seekRelative(Duration delta) async {
    await seek(_position + delta);
  }

  Future<void> setSpeed(double speed) async {
    _playbackSpeed = speed;
    if (currentItem?.type == MediaType.video) {
      await _videoController?.setPlaybackSpeed(speed);
    } else {
      await _audioPlayer.setPlaybackRate(speed);
    }
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    if (currentItem?.type == MediaType.video) {
      await _videoController?.setVolume(_volume);
    } else {
      await _audioPlayer.setVolume(_volume);
    }
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  Future<void> cyclePlaybackRepeatMode() async {
    switch (_repeatMode) {
      case PlaybackRepeatMode.off:
        _repeatMode = PlaybackRepeatMode.all;
      case PlaybackRepeatMode.all:
        _repeatMode = PlaybackRepeatMode.one;
      case PlaybackRepeatMode.one:
        _repeatMode = PlaybackRepeatMode.off;
    }
    if (currentItem?.type == MediaType.video) {
      await _videoController?.setLooping(
        store.defaultVideoLoop || _repeatMode == PlaybackRepeatMode.one,
      );
    } else {
      await _audioPlayer.setReleaseMode(
        _repeatMode == PlaybackRepeatMode.one ? ReleaseMode.loop : ReleaseMode.stop,
      );
    }
    notifyListeners();
  }

  void setVideoAudioOnlyMode(bool audioOnly) {
    _videoAudioOnlyMode = audioOnly;
    notifyListeners();
  }

  void toggleVideoFillScreen() {
    _videoFillScreen = !_videoFillScreen;
    notifyListeners();
  }

  Future<void> skipNext() async {
    if (_queue.isEmpty) return;
    if (_shuffle && _queue.length > 1) {
      final rand = Random();
      int next = _currentIndex;
      while (next == _currentIndex) {
        next = rand.nextInt(_queue.length);
      }
      _currentIndex = next;
    } else {
      _currentIndex = (_currentIndex + 1) % _queue.length;
    }
    await _loadAndPlayCurrent();
  }

  Future<void> skipPrevious() async {
    if (_queue.isEmpty) return;
    if (_position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    _currentIndex = (_currentIndex - 1 + _queue.length) % _queue.length;
    await _loadAndPlayCurrent();
  }

  void addToQueue(MediaItem item) {
    if (_queue.any((e) => e.id == item.id)) return;
    _queue.add(item);
    notifyListeners();
  }

  void removeFromQueue(String id) {
    final idx = _queue.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    if (idx == _currentIndex) return;
    _queue.removeAt(idx);
    if (idx < _currentIndex) _currentIndex--;
    notifyListeners();
  }

  Future<void> stopAndClose() async {
    await _audioPlayer.stop();
    await _disposeSoloVideo();
    _currentIndex = -1;
    _isPlaying = false;
    _isLoading = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _errorMessage = null;
    notifyListeners();
  }

  // Sleep Timer
  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTickTimer?.cancel();
    _sleepTimer = null;
    _sleepTickTimer = null;
    _sleepRemaining = duration;
    notifyListeners();

    if (duration == null) return;
    final endTime = DateTime.now().add(duration);
    _sleepTickTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = endTime.difference(DateTime.now());
      if (left <= Duration.zero) {
        timer.cancel();
        _sleepRemaining = null;
        pause();
        pauseSync();
        notifyListeners();
      } else {
        _sleepRemaining = left;
        notifyListeners();
      }
    });
  }

  // ============ SIMULTANEOUS SYNC MODE (VIDEO + MUSIC TOGETHER) ============

  Future<void> selectSyncVideo(MediaItem item) async {
    _syncVideoItem = item;
    _syncVideoLoading = true;
    _syncVideoReady = false;
    _syncError = null;
    _syncVideoPosition = Duration.zero;
    _syncVideoDuration = Duration.zero;
    notifyListeners();

    await _disposeSyncVideo();

    if (item.sourceKind == MediaSourceKind.localFile &&
        !File(item.path).existsSync()) {
      _syncVideoLoading = false;
      _syncError = 'ملف الفيديو غير موجود على الجهاز.';
      notifyListeners();
      return;
    }

    try {
      final options = VideoPlayerOptions(mixWithOthers: true);
      final VideoPlayerController vc;
      switch (item.sourceKind) {
        case MediaSourceKind.localFile:
          vc = VideoPlayerController.file(
            File(item.path),
            videoPlayerOptions: options,
          );
        case MediaSourceKind.networkUrl:
          vc = VideoPlayerController.networkUrl(
            Uri.parse(item.path),
            videoPlayerOptions: options,
          );
        case MediaSourceKind.asset:
          vc = VideoPlayerController.asset(
            item.path.startsWith('assets/') ? item.path : 'assets/${item.path}',
            videoPlayerOptions: options,
          );
      }
      _syncVideoController = vc;
      await vc.initialize();
      if (_syncVideoController != vc) {
        await vc.dispose();
        return;
      }
      vc.addListener(_onSyncVideoUpdate);
      await vc.setLooping(true);
      await vc.setVolume(_syncVideoVolume);
      _syncVideoDuration = vc.value.duration;
      _syncVideoReady = true;
      if (_syncPlaying) {
        await vc.play();
      }
    } catch (_) {
      _syncError = 'تعذر تحميل الفيديو في وضع التشغيل المتزامن.';
      _syncVideoReady = false;
    } finally {
      _syncVideoLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectSyncAudio(MediaItem item) async {
    _syncAudioItem = item;
    _syncAudioLoading = true;
    _syncAudioReady = false;
    _syncError = null;
    _syncAudioPosition = Duration.zero;
    _syncAudioDuration = item.durationMs != null
        ? Duration(milliseconds: item.durationMs!)
        : Duration.zero;
    notifyListeners();

    await _syncAudioPlayer.stop();

    if (item.sourceKind == MediaSourceKind.localFile &&
        !File(item.path).existsSync()) {
      _syncAudioLoading = false;
      _syncError = 'ملف الموسيقى غير موجود على الجهاز.';
      notifyListeners();
      return;
    }

    try {
      await _syncAudioPlayer.setReleaseMode(ReleaseMode.loop);
      await _syncAudioPlayer.setVolume(_syncAudioVolume);
      final Source source;
      switch (item.sourceKind) {
        case MediaSourceKind.localFile:
          source = DeviceFileSource(item.path);
        case MediaSourceKind.networkUrl:
          source = UrlSource(item.path);
        case MediaSourceKind.asset:
          source = AssetSource(
            item.path.startsWith('assets/')
                ? item.path.substring('assets/'.length)
                : item.path,
          );
      }
      await _syncAudioPlayer.setSource(source);
      _syncAudioReady = true;
      if (_syncPlaying) {
        await _syncAudioPlayer.resume();
      }
    } catch (_) {
      _syncError = 'تعذر تحميل الموسيقى في وضع التشغيل المتزامن.';
      _syncAudioReady = false;
    } finally {
      _syncAudioLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSyncMix(SyncMix mix) async {
    final video = store.findById(mix.videoId);
    final audio = store.findById(mix.audioId);
    _syncVideoVolume = mix.videoVolume;
    _syncAudioVolume = mix.audioVolume;
    if (video != null) await selectSyncVideo(video);
    if (audio != null) await selectSyncAudio(audio);
    await playSync();
  }

  Future<void> toggleSyncPlayPause() async {
    if (_syncPlaying) {
      await pauseSync();
    } else {
      await playSync();
    }
  }

  Future<void> playSync() async {
    if (!_syncVideoReady && !_syncAudioReady) return;
    if (_isPlaying) {
      await pause();
    }
    _syncPlaying = true;
    final vc = _syncVideoController;
    if (_syncVideoReady && vc != null) {
      await vc.setVolume(_syncVideoVolume);
      await vc.play();
    }
    if (_syncAudioReady) {
      await _syncAudioPlayer.setVolume(_syncAudioVolume);
      await _syncAudioPlayer.resume();
    }
    notifyListeners();
  }

  Future<void> pauseSync() async {
    _syncPlaying = false;
    await _syncVideoController?.pause();
    await _syncAudioPlayer.pause();
    notifyListeners();
  }

  Future<void> restartSync() async {
    _syncVideoPosition = Duration.zero;
    _syncAudioPosition = Duration.zero;
    await _syncVideoController?.seekTo(Duration.zero);
    await _syncAudioPlayer.seek(Duration.zero);
    if (_syncPlaying) {
      await playSync();
    }
    notifyListeners();
  }

  Future<void> setSyncVideoVolume(double value) async {
    _syncVideoVolume = value.clamp(0.0, 1.0);
    await _syncVideoController?.setVolume(_syncVideoVolume);
    notifyListeners();
  }

  Future<void> setSyncAudioVolume(double value) async {
    _syncAudioVolume = value.clamp(0.0, 1.0);
    await _syncAudioPlayer.setVolume(_syncAudioVolume);
    notifyListeners();
  }

  Future<void> clearSyncVideo() async {
    await _disposeSyncVideo();
    _syncVideoItem = null;
    _syncVideoPosition = Duration.zero;
    _syncVideoDuration = Duration.zero;
    if (!_syncAudioReady) _syncPlaying = false;
    notifyListeners();
  }

  Future<void> clearSyncAudio() async {
    await _syncAudioPlayer.stop();
    _syncAudioItem = null;
    _syncAudioReady = false;
    _syncAudioPosition = Duration.zero;
    _syncAudioDuration = Duration.zero;
    if (!_syncVideoReady) _syncPlaying = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _sleepTickTimer?.cancel();
    _audioStateSub?.cancel();
    _audioPosSub?.cancel();
    _audioDurSub?.cancel();
    _audioCompleteSub?.cancel();
    _syncAudioStateSub?.cancel();
    _syncAudioPosSub?.cancel();
    _syncAudioDurSub?.cancel();
    _audioPlayer.dispose();
    _syncAudioPlayer.dispose();
    _videoController?.dispose();
    _syncVideoController?.dispose();
    super.dispose();
  }
}
