// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../design/layout.dart';
import '../design/tokens.g.dart';
import 'editor_spike.dart';
import 'file_spike.dart';
import 'font_spike.dart';
import 'html_live_spike.dart';
import 'html_script_spike.dart';
import 'spike_widgets.dart';
import 'video_spike.dart';

class SpikeHome extends StatelessWidget {
  const SpikeHome({super.key});

  static final items = <(String, String, WidgetBuilder)>[
    (
      '1. HTML 스크립트 차단',
      '스크립트를 끈 채로 HTML 문자열 렌더링',
      (_) => const HtmlScriptSpike(),
    ),
    ('2. 입력 즉시 미리보기', '입력 후 300ms 안에 미리보기 갱신', (_) => const HtmlLiveSpike()),
    ('3. 1MB 편집기', '1MB 텍스트를 열고 끊김 없이 스크롤', (_) => const EditorSpike()),
    ('4. 영상 재생', '1080p MP4 재생과 구간 이동', (_) => const VideoSpike()),
    ('5. 열고 고쳐서 저장', '고른 파일을 고쳐 원래 위치에 저장', (_) => const FileSpike()),
    ('6. Pretendard 굵기', '가변 글꼴 400·500·600·700', (_) => const FontSpike()),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SpikeScaffold(
      title: 'editoroom · 기술 검증',
      body: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => Divider(
          height: RoomStroke.hair,
          thickness: RoomStroke.hair,
          color: c.border,
        ),
        itemBuilder: (context, i) {
          final (title, detail, builder) = items[i];
          return InkWell(
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: builder)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: RoomTouch.min),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: RoomSpace.space4,
                  vertical: RoomSpace.space3,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: RoomText.body.copyWith(color: c.ink)),
                    Text(
                      detail,
                      style: RoomText.caption.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
