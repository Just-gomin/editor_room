import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// 앱 시작 시 한 번 불러요.
void initVideoEngine() => MediaKit.ensureInitialized();

/// 영상 재생 상태. 화면 코드는 media_kit을 직접 쓰지 않고 이 클래스만 써요.
class VideoPlayback {
  VideoPlayback() : _player = Player() {
    _video = VideoController(_player);
  }

  final Player _player;
  late final VideoController _video;

  Stream<Duration> get position => _player.stream.position;
  Stream<Duration> get duration => _player.stream.duration;
  Stream<bool> get playing => _player.stream.playing;
  Stream<int?> get width => _player.stream.width;
  Stream<int?> get height => _player.stream.height;

  Future<void> open(String path) => _player.open(Media(path));
  Future<void> playOrPause() => _player.playOrPause();
  Future<void> seek(Duration to) => _player.seek(to);
  Future<void> dispose() => _player.dispose();
}

/// 영상 화면. 컨트롤은 그리지 않아요(앱이 직접 만들어요).
class VideoPlayerView extends StatelessWidget {
  const VideoPlayerView({super.key, required this.playback});

  final VideoPlayback playback;

  @override
  Widget build(BuildContext context) =>
      Video(controller: playback._video, controls: NoVideoControls);
}
