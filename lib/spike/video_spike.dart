// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'dart:async';

import 'package:file_picker/file_picker.dart' show FileType;
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/platform/file_access.dart';
import '../core/platform/video_player_view.dart';
import '../design/tokens.g.dart';
import 'spike_widgets.dart';

/// 검증 4: 1080p MP4를 재생하고 구간 이동
class VideoSpike extends StatefulWidget {
  const VideoSpike({super.key});

  @override
  State<VideoSpike> createState() => _VideoSpikeState();
}

class _VideoSpikeState extends State<VideoSpike> {
  final _playback = VideoPlayback();
  final _subs = <StreamSubscription<Object?>>[];
  String? _name;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;
  bool _playing = false;
  int? _w;
  int? _h;

  @override
  void initState() {
    super.initState();
    _subs
      ..add(_playback.position.listen((v) => setState(() => _pos = v)))
      ..add(_playback.duration.listen((v) => setState(() => _dur = v)))
      ..add(_playback.playing.listen((v) => setState(() => _playing = v)))
      ..add(_playback.width.listen((v) => setState(() => _w = v)))
      ..add(_playback.height.listen((v) => setState(() => _h = v)));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _playback.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await const FileAccess().pick(type: FileType.video);
    if (file?.path == null) return;
    setState(() => _name = file!.name);
    await _playback.open(file!.path!);
  }

  void _seekBy(int seconds) {
    final to = _pos + Duration(seconds: seconds);
    _playback.seek(
      to < Duration.zero ? Duration.zero : (to > _dur ? _dur : to),
    );
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final max = _dur.inMilliseconds.toDouble();
    return SpikeScaffold(
      title: '4. 영상 재생',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ColoredBox(
              color: c.bgMedia,
              child: VideoPlayerView(playback: _playback),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(RoomSpace.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: RoomSpace.space4,
                  children: [
                    MetricLine('파일', _name ?? '-'),
                    MetricLine(
                      '해상도',
                      _w == null ? '-' : '$_w×$_h',
                      ok: _w == null ? null : (_h ?? 0) >= 1080,
                    ),
                    MetricLine('위치', '${_fmt(_pos)} / ${_fmt(_dur)}'),
                  ],
                ),
                Slider(
                  value: _pos.inMilliseconds.clamp(0, max).toDouble(),
                  max: max <= 0 ? 1 : max,
                  activeColor: c.primary,
                  inactiveColor: c.bgSubtle,
                  onChanged: max <= 0
                      ? null
                      : (v) =>
                            _playback.seek(Duration(milliseconds: v.round())),
                ),
                Wrap(
                  spacing: RoomSpace.space2,
                  runSpacing: RoomSpace.space2,
                  children: [
                    SpikeButton(label: '영상 열기', onPressed: _pick),
                    SpikeButton(
                      label: '10초 뒤로',
                      onPressed: _name == null ? null : () => _seekBy(-10),
                    ),
                    SpikeButton(
                      label: _playing ? '일시 정지' : '재생',
                      onPressed: _name == null ? null : _playback.playOrPause,
                    ),
                    SpikeButton(
                      label: '10초 앞으로',
                      onPressed: _name == null ? null : () => _seekBy(10),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
