// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/platform/file_access.dart';
import '../design/tokens.g.dart';
import 'spike_widgets.dart';

/// 검증 5: 외부 앱에서 받은 파일을 열어 수정 후 원래 위치에 저장
///
/// 0단계에서는 파일 선택기로 연 파일을 확인해요. 다른 앱의 '공유·다른 앱으로 열기'로
/// 받는 경로는 플랫폼 설정이 더 필요해서 결과 표에 따로 적어요.
class FileSpike extends StatefulWidget {
  const FileSpike({super.key});

  @override
  State<FileSpike> createState() => _FileSpikeState();
}

class _FileSpikeState extends State<FileSpike> {
  final _access = const FileAccess();
  final _text = TextEditingController();
  OpenedFile? _file;
  String _status = '파일을 열어 주세요.';
  bool? _ok;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final f = await _access.pick();
    if (f == null) return;
    setState(() {
      _file = f;
      _text.text = utf8.decode(f.bytes, allowMalformed: true);
      _status = '열었어요. 고친 뒤 저장을 눌러 주세요.';
      _ok = null;
    });
  }

  Future<void> _save(Future<String> Function() action) async {
    try {
      final msg = await action();
      setState(() {
        _status = msg;
        _ok = true;
      });
    } catch (e) {
      setState(() {
        _status = '저장 실패 · $e';
        _ok = false;
      });
    }
  }

  Future<String> _saveInPlace() async {
    await _access.saveInPlace(_file!, utf8.encode(_text.text));
    return '앱이 받은 경로에 저장했어요. 원래 앱에서 다시 열어 바뀌었는지 확인해 주세요.';
  }

  Future<String> _saveAs() async {
    final where = await _access.saveAs(_file!.name, utf8.encode(_text.text));
    return where == null ? '저장을 취소했어요.' : '저장했어요 · $where';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final f = _file;
    return SpikeScaffold(
      title: '5. 열고 고쳐서 저장',
      body: Padding(
        padding: const EdgeInsets.all(RoomSpace.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: RoomSpace.space2,
              runSpacing: RoomSpace.space2,
              children: [
                SpikeButton(label: '파일 열기', onPressed: _open),
                SpikeButton(
                  label: '제자리에 저장',
                  onPressed: f == null ? null : () => _save(_saveInPlace),
                ),
                SpikeButton(
                  label: '다른 이름으로 저장',
                  onPressed: f == null ? null : () => _save(_saveAs),
                ),
              ],
            ),
            const SizedBox(height: RoomSpace.space3),
            MetricLine('이름', f?.name ?? '-'),
            MetricLine('경로', f?.path ?? '-'),
            MetricLine('원본 식별자', f?.identifier ?? '-'),
            MetricLine('상태', _status, ok: _ok),
            const SizedBox(height: RoomSpace.space3),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  border: Border.all(color: c.border, width: RoomStroke.hair),
                  borderRadius: BorderRadius.circular(RoomRadius.md),
                ),
                child: TextField(
                  controller: _text,
                  maxLines: null,
                  expands: true,
                  enabled: f != null,
                  style: RoomText.code.copyWith(color: c.ink),
                  cursorColor: c.primary,
                  cursorWidth: RoomStroke.mark,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(RoomSpace.space3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
