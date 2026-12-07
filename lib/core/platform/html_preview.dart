import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../design/tokens.g.dart';

/// HTML 문자열을 그리는 미리보기. 스크립트는 기본으로 꺼요.
///
/// 화면 코드는 이 위젯만 써요. 웹뷰 엔진(webview_flutter)은 이 파일 밖으로 드러내지 않아요.
class HtmlPreview extends StatefulWidget {
  const HtmlPreview({
    super.key,
    required this.html,
    this.allowScripts = false,
    this.onRendered,
  });

  final String html;
  final bool allowScripts;

  /// 새 [html]을 다 그렸을 때 불려요.
  final VoidCallback? onRendered;

  @override
  State<HtmlPreview> createState() => _HtmlPreviewState();
}

class _HtmlPreviewState extends State<HtmlPreview> {
  late final WebViewController _controller = WebViewController()
    ..setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (_) => widget.onRendered?.call(),
        // 미리보기 안의 링크를 눌러도 다른 페이지로 넘어가지 않아요.
        onNavigationRequest: (request) =>
            request.isMainFrame && !request.url.startsWith('about:')
            ? NavigationDecision.prevent
            : NavigationDecision.navigate,
      ),
    );
  Color? _background;

  @override
  void initState() {
    super.initState();
    _applyScripts();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bg = Theme.of(context).extension<RoomColors>()!.bgSurface;
    if (bg != _background) {
      _background = bg;
      _controller.setBackgroundColor(bg);
    }
  }

  @override
  void didUpdateWidget(HtmlPreview old) {
    super.didUpdateWidget(old);
    if (old.allowScripts != widget.allowScripts) {
      _applyScripts();
      _load();
    } else if (old.html != widget.html) {
      _load();
    }
  }

  void _applyScripts() => _controller.setJavaScriptMode(
    widget.allowScripts ? JavaScriptMode.unrestricted : JavaScriptMode.disabled,
  );

  void _load() => _controller.loadHtmlString(widget.html);

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}
