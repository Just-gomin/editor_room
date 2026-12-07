import 'package:material_ui/material_ui.dart';

import 'app/theme.dart';
import 'core/platform/video_player_view.dart';
import 'spike/spike_home.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  initVideoEngine();
  runApp(const EditoroomApp());
}

class EditoroomApp extends StatelessWidget {
  const EditoroomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'editoroom',
      debugShowCheckedModeBanner: false,
      theme: buildRoomTheme(Brightness.light),
      darkTheme: buildRoomTheme(Brightness.dark),
      home: const SpikeHome(),
    );
  }
}
