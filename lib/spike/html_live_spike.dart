// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/debouncer.dart';
import '../core/platform/html_preview.dart';
import '../design/tokens.g.dart';
import 'spike_widgets.dart';

/// 검증 2: 소스를 입력하면 300ms 안에 미리보기 갱신(디바운스)
class HtmlLiveSpike extends StatefulWidget {
  const HtmlLiveSpike({super.key});

  /// 입력이 멈춘 뒤 기다리는 시간. 웹뷰가 그리는 시간까지 합쳐 300ms 안에 들어와야 해요.
  static const debounce = Duration(milliseconds: 150);
  static const target = Duration(milliseconds: 300);

  @override
  State<HtmlLiveSpike> createState() => _HtmlLiveSpikeState();
}

class _HtmlLiveSpikeState extends State<HtmlLiveSpike> {
  final _debouncer = Debouncer(HtmlLiveSpike.debounce);
  final _source = TextEditingController(
    text: '<h1>안녕하세요</h1>\n<p>여기에 입력하면 미리보기가 바뀌어요.</p>\n<ul><li>하나</li><li>둘</li></ul>',
  );
  final _sinceInput = Stopwatch();
  late String _html = _source.text;
  Duration? _last;
  Duration _worst = Duration.zero;

  /// 폰(좁은 화면)에서 미리보기를 보고 있는지. 넓은 화면은 늘 나란히 보여줘요.
  bool _showPreview = false;

  @override
  void dispose() {
    _debouncer.dispose();
    _source.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _sinceInput
      ..reset()
      ..start();
    _debouncer(() => setState(() => _html = text));
  }

  void _onRendered() {
    if (!_sinceInput.isRunning) return;
    _sinceInput.stop();
    final e = _sinceInput.elapsed;
    setState(() {
      _last = e;
      if (e > _worst) _worst = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final editor = ColoredBox(
      color: c.bgSurface,
      child: TextField(
        controller: _source,
        onChanged: _onChanged,
        maxLines: null,
        expands: true,
        style: RoomText.code.copyWith(color: c.ink),
        cursorColor: c.primary,
        cursorWidth: RoomStroke.mark,
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(RoomSpace.space4),
        ),
      ),
    );
    final preview = ColoredBox(
      color: c.bgSurface,
      child: HtmlPreview(html: _html, onRendered: _onRendered),
    );
    String ms(Duration? d) => d == null ? '-' : '${d.inMilliseconds}ms';
    return SpikeScaffold(
      title: '2. 입력 즉시 미리보기',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(RoomSpace.space4),
            child: Wrap(
              spacing: RoomSpace.space4,
              children: [
                MetricLine(
                  '마지막 입력→표시',
                  ms(_last),
                  ok: _last == null ? null : _last! <= HtmlLiveSpike.target,
                ),
                MetricLine(
                  '최악',
                  ms(_worst),
                  ok: _last == null ? null : _worst <= HtmlLiveSpike.target,
                ),
                MetricLine('디바운스', ms(HtmlLiveSpike.debounce)),
              ],
            ),
          ),
          if (!wide)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                RoomSpace.space4,
                0,
                RoomSpace.space4,
                RoomSpace.space3,
              ),
              child: SpikeButton(
                label: _showPreview ? '소스 보기' : '미리보기 보기',
                onPressed: () => setState(() => _showPreview = !_showPreview),
              ),
            ),
          Divider(
            height: RoomStroke.hair,
            thickness: RoomStroke.hair,
            color: c.border,
          ),
          Expanded(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: editor),
                      VerticalDivider(
                        width: RoomStroke.hair,
                        thickness: RoomStroke.hair,
                        color: c.border,
                      ),
                      Expanded(child: preview),
                    ],
                  )
                // 폰은 소스와 미리보기를 전환해요. 둘 다 살아 있어서 전환해도 다시 그리지 않아요.
                : IndexedStack(
                    index: _showPreview ? 1 : 0,
                    sizing: StackFit.expand,
                    children: [editor, preview],
                  ),
          ),
        ],
      ),
    );
  }
}
