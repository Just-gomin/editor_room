import 'package:editoroom/core/platform/html_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HTML 미리보기는 따로 켜지 않으면 스크립트를 꺼요', () {
    expect(const HtmlPreview(html: '<p>hi</p>').allowScripts, isFalse);
  });
}
