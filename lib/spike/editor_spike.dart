// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_highlight/languages/dart.dart';
import 'package:re_highlight/styles/atom-one-light.dart';

import '../app/theme.dart';
import '../design/tokens.g.dart';
import 'frame_meter.dart';
import 'spike_widgets.dart';

/// 1MB(1,048,576바이트) 이상인 Dart 비슷한 텍스트를 만들어요.
String buildLargeText({int minBytes = 1 << 20}) {
  final buf = StringBuffer();
  var bytes = 0;
  var i = 0;
  while (bytes < minBytes) {
    final line =
        '/* ${i.toString().padLeft(6, '0')} */ final note = "편집실 스크롤 검증"; // editoroom\n';
    buf.write(line);
    bytes += utf8.encode(line).length;
    i++;
  }
  return buf.toString();
}

/// 검증 3: 1MB 텍스트 파일을 편집기에서 열고 스크롤이 끊기지 않음
class EditorSpike extends StatefulWidget {
  const EditorSpike({super.key});

  @override
  State<EditorSpike> createState() => _EditorSpikeState();
}

class _EditorSpikeState extends State<EditorSpike> {
  late final String _text = buildLargeText();
  late final CodeLineEditingController _controller =
      CodeLineEditingController.fromText(_text);
  bool _highlight = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final kb = (utf8.encode(_text).length / 1024).toStringAsFixed(0);
    return SpikeScaffold(
      title: '3. 1MB 편집기',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(RoomSpace.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MetricLine('크기', '${kb}KB · ${_controller.lineCount}줄'),
                const FrameMeter(),
              ],
            ),
          ),
          SwitchListTile(
            title: Text('문법 강조', style: RoomText.body.copyWith(color: c.ink)),
            value: _highlight,
            activeTrackColor: c.primary,
            onChanged: (v) => setState(() => _highlight = v),
          ),
          Divider(
            height: RoomStroke.hair,
            thickness: RoomStroke.hair,
            color: c.border,
          ),
          Expanded(
            child: CodeEditor(
              controller: _controller,
              wordWrap: false,
              style: CodeEditorStyle(
                fontFamily: RoomText.mono,
                fontSize: RoomText.code.fontSize,
                textColor: c.ink,
                backgroundColor: c.bgSurface,
                cursorColor: c.primary,
                selectionColor: c.primarySoft,
                codeTheme: _highlight
                    ? CodeHighlightTheme(
                        languages: {
                          'dart': CodeHighlightThemeMode(mode: langDart),
                        },
                        theme: atomOneLightTheme,
                      )
                    : null,
              ),
              indicatorBuilder:
                  (context, editingController, chunkController, notifier) =>
                      Row(
                        children: [
                          DefaultCodeLineNumber(
                            controller: editingController,
                            notifier: notifier,
                          ),
                        ],
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
