import 'package:material_ui/material_ui.dart';

import '../design/tokens.g.dart';

/// 라이트·다크 테마. 색은 모두 [RoomColors]에서 와요.
ThemeData buildRoomTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? RoomColors.light : RoomColors.dark;
  return ThemeData(
    brightness: brightness,
    fontFamily: RoomText.sans,
    scaffoldBackgroundColor: c.bgApp,
    dividerColor: c.border,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.wood,
      onSecondary: c.onPrimary,
      error: c.danger,
      onError: c.onPrimary,
      surface: c.bgSurface,
      onSurface: c.ink,
    ),
    extensions: [c],
  );
}

extension RoomThemeX on BuildContext {
  RoomColors get colors => Theme.of(this).extension<RoomColors>()!;
}
