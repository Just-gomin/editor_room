// 0단계 기술 검증용 임시 화면. 1단계에서 지워요.
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../design/layout.dart';
import '../design/tokens.g.dart';

class SpikeScaffold extends StatelessWidget {
  const SpikeScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
  });

  final String title;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: RoomText.title.copyWith(color: c.ink)),
        backgroundColor: c.bgApp,
        foregroundColor: c.ink,
        surfaceTintColor: c.bgApp,
        actions: actions,
      ),
      body: SafeArea(child: body),
    );
  }
}

class SpikeButton extends StatelessWidget {
  const SpikeButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(RoomTouch.min, RoomTouch.min),
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        textStyle: RoomText.callout,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RoomRadius.md),
        ),
      ),
      child: Text(label),
    );
  }
}

/// 측정값 한 줄. `이름 · 값`
class MetricLine extends StatelessWidget {
  const MetricLine(this.label, this.value, {super.key, this.ok});

  final String label;
  final String value;

  /// 통과 여부. null이면 판정하지 않아요.
  final bool? ok;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (ok) {
      true => c.primaryStrong,
      false => c.danger,
      null => c.ink,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RoomSpace.space1),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label · ',
              style: TextStyle(color: c.inkMuted),
            ),
            TextSpan(
              text: value,
              style: TextStyle(color: color),
            ),
          ],
        ),
        style: RoomText.callout,
      ),
    );
  }
}
