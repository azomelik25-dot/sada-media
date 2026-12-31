import 'package:flutter_test/flutter_test.dart';
import 'package:sada_media/models/media_item.dart';

void main() {
  test('MediaType detection handles video and audio formats', () {
    expect(detectMediaTypeFromName('clip.mp4'), MediaType.video);
    expect(detectMediaTypeFromName('https://example.com/live.m3u8?t=1'),
        MediaType.video);
    expect(detectMediaTypeFromName('song.mp3'), MediaType.audio);
    expect(detectMediaTypeFromName('ambient.wav'), MediaType.audio);
  });

  test('formatDuration formats mm:ss and hh:mm:ss', () {
    expect(formatDuration(const Duration(seconds: 65)), '01:05');
    expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03');
  });

  test('cleanTitleFromPath removes extension and underscores', () {
    expect(cleanTitleFromPath('/sdcard/Music/my_best_song.mp3'), 'my best song');
  });
}
