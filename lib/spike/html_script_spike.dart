// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/platform/html_preview.dart';
import '../design/tokens.g.dart';
import 'spike_widgets.dart';

/// 검증 1: HTML 문자열을 웹뷰에 로드하고, 스크립트를 끈 상태로 렌더링
class HtmlScriptSpike extends StatefulWidget {
  const HtmlScriptSpike({super.key});

  static const sample = '''
<!doctype html>
<html lang="ko"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
  body { font-family: -apple-system, "Segoe UI", sans-serif; padding: 16px; }
  #state { font-size: 24px; font-weight: 700; }
</style></head>
<body>
  <h1>HTML 미리보기</h1>
  <p id="state">스크립트 꺼짐: 통과</p>
  <p>위 문장이 '스크립트 실행됨'으로 바뀌면 스크립트가 돌고 있는 거예요.</p>
  <script>document.getElementById('state').textContent = '스크립트 실행됨';</script>
</body></html>
''';

  @override
  State<HtmlScriptSpike> createState() => _HtmlScriptSpikeState();
}

class _HtmlScriptSpikeState extends State<HtmlScriptSpike> {
  bool _allowScripts = false;
  int _renders = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SpikeScaffold(
      title: '1. HTML 스크립트 차단',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            title: Text('스크립트 허용', style: RoomText.body.copyWith(color: c.ink)),
            subtitle: Text(
              '기본은 꺼요. 켜면 문장이 바뀌어야 해요.',
              style: RoomText.caption.copyWith(color: c.inkMuted),
            ),
            value: _allowScripts,
            activeTrackColor: c.primary,
            onChanged: (v) => setState(() => _allowScripts = v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: RoomSpace.space4),
            child: MetricLine(
              '렌더링 완료',
              '$_renders회',
              ok: _renders > 0 ? true : null,
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: c.bgSurface,
              child: HtmlPreview(
                // 설정은 웹뷰를 만들 때 정해져서, 바꿀 때는 새로 만들어요.
                key: ValueKey(_allowScripts),
                html: HtmlScriptSpike.sample,
                allowScripts: _allowScripts,
                onRendered: () => setState(() => _renders++),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
