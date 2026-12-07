import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// 사용자가 고른 파일.
class OpenedFile {
  const OpenedFile({
    required this.name,
    required this.bytes,
    this.path,
    this.identifier,
  });

  final String name;
  final Uint8List bytes;

  /// 앱이 읽은 위치. 모바일에서는 원본이 아니라 앱 캐시에 복사된 사본일 수 있어요.
  final String? path;

  /// 파일 선택기가 돌려준 URI(Android는 content://, 그 밖에는 보통 file://).
  final String? identifier;
}

/// 파일 열기·저장. 플랫폼 차이는 이 클래스 안에서만 다뤄요.
class FileAccess {
  const FileAccess();

  Future<OpenedFile?> pick({FileType type = FileType.any}) async {
    final f = await FilePicker.pickFile(type: type);
    if (f == null) return null;
    return OpenedFile(
      name: f.name,
      bytes: await f.readAsBytes(),
      path: f.path,
      identifier: f.uri.toString(),
    );
  }

  /// 앱이 받은 경로에 그대로 써요. 사용자가 저장을 누를 때만 불러요.
  ///
  /// Android·iOS의 file_picker는 원본을 앱 캐시로 복사해서 넘겨주는 경우가 많아요.
  /// 그러면 원본은 바뀌지 않아요. 0단계에서 실기기로 이것을 확인해요.
  Future<void> saveInPlace(OpenedFile file, Uint8List bytes) async {
    final path = file.path;
    if (path == null) {
      throw const FileSystemException('이 파일은 경로가 없어 제자리 저장을 할 수 없어요');
    }
    await File(path).writeAsBytes(bytes, flush: true);
  }

  /// 시스템 저장 창으로 위치를 다시 골라 저장해요.
  Future<String?> saveAs(String suggestedName, Uint8List bytes) async {
    final uri = await FilePicker.saveFile(
      fileName: suggestedName,
      bytes: bytes,
    );
    return uri?.toString();
  }
}
