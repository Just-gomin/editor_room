import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/gen_tokens.dart';

/// 포맷 차이(공백, 줄바꿈, 끝 쉼표)는 무시하고 비교해요.
String _normalize(String s) => s.replaceAll(RegExp(r'[\s,]'), '');

void main() {
  test('tokens.g.dart가 tokens.json과 일치해요 (다시 생성하지 않았다면 실패)', () {
    final json = jsonDecode(
      File('design/tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final expected = generateTokens(json);
    final actual = File('lib/design/tokens.g.dart').readAsStringSync();
    expect(_normalize(actual), _normalize(expected));
  });

  test('생성된 간격 이름은 식별자로 쓸 수 있어요', () {
    final json = jsonDecode(
      File('design/tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final names = RegExp(r'static const double (\S+) =')
        .allMatches(generateTokens(json))
        .map((m) => m[1]!);
    expect(names.where((n) => !RegExp(r'^[a-z]\w*$').hasMatch(n)), isEmpty);
  });
}
