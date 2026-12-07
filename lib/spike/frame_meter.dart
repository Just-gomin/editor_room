// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.g.dart';
import 'spike_widgets.dart';

/// 최근 프레임의 최대 처리 시간과 끊긴 프레임 수를 보여줘요.
class FrameMeter extends StatefulWidget {
  const FrameMeter({super.key});

  /// 60Hz 한 프레임 예산.
  static const budget = Duration(microseconds: 16667);

  @override
  State<FrameMeter> createState() => _FrameMeterState();
}

class _FrameMeterState extends State<FrameMeter> {
  final _recent = <Duration>[];
  int _jank = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!mounted) return;
    setState(() {
      for (final t in timings) {
        final span = t.buildDuration > t.rasterDuration
            ? t.buildDuration
            : t.rasterDuration;
        _recent.add(span);
        _total++;
        if (span > FrameMeter.budget) _jank++;
      }
      while (_recent.length > 120) {
        _recent.removeAt(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final worst = _recent.fold(Duration.zero, (a, b) => a > b ? a : b);
    final ms = (worst.inMicroseconds / 1000).toStringAsFixed(1);
    return Wrap(
      spacing: RoomSpace.space4,
      children: [
        MetricLine('최근 120프레임 최대', '${ms}ms', ok: worst <= FrameMeter.budget),
        MetricLine(
          '16.7ms 초과',
          '$_jank / $_total프레임',
          ok: _total == 0 ? null : _jank * 100 <= _total,
        ),
      ],
    );
  }
}
