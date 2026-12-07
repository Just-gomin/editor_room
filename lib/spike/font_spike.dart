// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../design/tokens.g.dart';
import 'spike_widgets.dart';

/// 검증 6: Pretendard 가변 글꼴이 400·500·600·700 굵기로 렌더링
class FontSpike extends StatelessWidget {
  const FontSpike({super.key});

  static const weights = [400, 500, 600, 700];
  static const sample = '편집실 editoroom 가나다 0123';

  static TextStyle styleFor(int weight) => RoomText.display.copyWith(
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    fontVariations: [FontVariation('wght', weight.toDouble())],
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SpikeScaffold(
      title: '6. Pretendard 굵기',
      body: ListView(
        padding: const EdgeInsets.all(RoomSpace.space4),
        children: [
          for (final w in weights) ...[
            Text(
              'wght $w',
              style: RoomText.caption.copyWith(color: c.inkMuted),
            ),
            Text(
              sample,
              key: ValueKey('weight-$w'),
              style: styleFor(w).copyWith(color: c.ink),
            ),
            const SizedBox(height: RoomSpace.space4),
          ],
          Text(
            'JetBrains Mono',
            style: RoomText.caption.copyWith(color: c.inkMuted),
          ),
          Text(
            'final room = Editoroom(); // 0O 1lI',
            style: RoomText.code.copyWith(color: c.ink),
          ),
          const SizedBox(height: RoomSpace.space4),
          Text(
            '굵기 네 줄의 두께가 단계적으로 달라야 통과예요. 모두 같아 보이면 가변 축이 적용되지 않은 거예요.',
            style: RoomText.callout.copyWith(color: c.inkMuted),
          ),
        ],
      ),
    );
  }
}
