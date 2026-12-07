import 'dart:convert';

import 'package:editoroom/app/theme.dart';
import 'package:editoroom/design/layout.dart';
import 'package:editoroom/design/tokens.g.dart';
import 'package:editoroom/spike/editor_spike.dart';
import 'package:editoroom/spike/font_spike.dart';
import 'package:editoroom/spike/spike_home.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget home, Brightness b) =>
    MaterialApp(theme: buildRoomTheme(b), home: home);

void main() {
  for (final b in Brightness.values) {
    testWidgets('굵기 네 가지가 wght 축으로 지정돼요 (${b.name})', (tester) async {
      await tester.pumpWidget(_app(const FontSpike(), b));
      for (final w in FontSpike.weights) {
        final text = tester.widget<Text>(find.byKey(ValueKey('weight-$w')));
        expect(text.style!.fontFamily, RoomText.sans);
        expect(text.style!.fontVariations, [
          FontVariation('wght', w.toDouble()),
        ]);
        expect(text.style!.fontWeight!.value, w);
      }
    });

    testWidgets('검증 목록은 6개이고 행 높이가 44 이상이에요 (${b.name})', (tester) async {
      await tester.pumpWidget(_app(const SpikeHome(), b));
      expect(SpikeHome.items, hasLength(6));
      for (final (title, _, _) in SpikeHome.items) {
        final row = find.ancestor(
          of: find.text(title),
          matching: find.byType(InkWell),
        );
        expect(tester.getSize(row).height, greaterThanOrEqualTo(RoomTouch.min));
      }
    });
  }

  test('1MB 검증 텍스트는 1MB 이상이에요', () {
    expect(utf8.encode(buildLargeText()).length, greaterThanOrEqualTo(1 << 20));
  });
}
