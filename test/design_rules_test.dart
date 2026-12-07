// CLAUDE.md '디자인 규칙'과 '구조' 규칙을 소스 검사로 강제해요.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _generated = RegExp(r'\.g\.dart$');

List<File> _dartFiles(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !_generated.hasMatch(f.path))
        .toList();

/// 주석을 뺀 줄 목록 (줄 번호 유지).
List<String> _codeLines(File f) => f
    .readAsLinesSync()
    .map((l) => l.replaceFirst(RegExp(r'//.*$'), ''))
    .toList();

List<String> _violations(
  RegExp pattern, {
  bool Function(RegExpMatch m)? when,
  String dir = 'lib',
}) {
  final out = <String>[];
  for (final f in _dartFiles(dir)) {
    final lines = _codeLines(f);
    for (var i = 0; i < lines.length; i++) {
      for (final m in pattern.allMatches(lines[i])) {
        if (when == null || when(m)) {
          out.add('${f.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
  }
  return out;
}

bool _notEvenInt(String v) {
  final n = num.tryParse(v);
  return n == null || n != n.roundToDouble() || n.toInt().isOdd;
}

void main() {
  test('위젯에 hex 색을 쓰지 않아요', () {
    expect(
      _violations(RegExp(r'Color\(0x|Color\.fromARGB|Color\.fromRGBO')),
      isEmpty,
    );
  });

  test('Colors.* 를 쓰지 않아요 (transparent 제외)', () {
    expect(
      _violations(
        RegExp(r'\bColors\.(\w+)'),
        when: (m) => m[1] != 'transparent',
      ),
      isEmpty,
    );
  });

  test('글자 크기는 짝수 정수예요', () {
    expect(
      _violations(
        RegExp(r'fontSize:\s*([\d.]+)'),
        when: (m) => _notEvenInt(m[1]!),
      ),
      isEmpty,
    );
  });

  test('선 굵기는 짝수 정수예요', () {
    final pattern = RegExp(
      r'\b(?:strokeWidth|thickness|cursorWidth|width)\s*:\s*([\d.]+)',
    );
    // width는 BorderSide·Border.all 안에서만 선 굵기예요.
    expect(
      _violations(
        pattern,
        when: (m) {
          final line = m.input;
          final isWidth = m[0]!.startsWith('width');
          if (isWidth &&
              !line.contains('BorderSide') &&
              !line.contains('Border.all')) {
            return false;
          }
          return _notEvenInt(m[1]!);
        },
      ),
      isEmpty,
    );
  });

  test('플랫폼 분기는 lib/core/platform/ 안에서만 해요', () {
    final hits = _violations(RegExp(r'Platform\.is\w+'))
        .where((v) => !v.startsWith('lib/core/platform/'));
    expect(hits, isEmpty);
  });

  test('기능 폴더끼리 서로 import하지 않아요', () {
    final dir = Directory('lib/features');
    if (!dir.existsSync()) return;
    final out = <String>[];
    for (final f in _dartFiles('lib/features')) {
      final own = f.path.split('/')[2];
      for (final m in RegExp(
        r'''import\s+['"]([^'"]+)['"]''',
      ).allMatches(f.readAsStringSync())) {
        final target = m[1]!;
        final other =
            RegExp(r'features/(\w+)/').firstMatch(target)?[1] ??
            (target.startsWith('../') && !target.startsWith('../../')
                ? target.split('/')[1]
                : null);
        if (other != null && other != own) out.add('${f.path}: $target');
      }
    }
    expect(out, isEmpty);
  });
}
