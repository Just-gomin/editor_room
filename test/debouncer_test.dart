import 'package:editoroom/core/debouncer.dart';
import 'package:editoroom/spike/html_live_spike.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('연속 입력은 마지막 입력 뒤 한 번만 실행해요', () {
    fakeAsync((async) {
      final d = Debouncer(HtmlLiveSpike.debounce);
      final seen = <int>[];
      for (var i = 0; i < 5; i++) {
        d(() => seen.add(i));
        async.elapse(const Duration(milliseconds: 50));
      }
      expect(seen, isEmpty);
      async.elapse(HtmlLiveSpike.debounce);
      expect(seen, [4]);
    });
  });

  test('디바운스가 300ms 목표 안에 웹뷰가 그릴 시간을 남겨요', () {
    expect(HtmlLiveSpike.debounce, lessThan(HtmlLiveSpike.target));
    fakeAsync((async) {
      var fired = false;
      Debouncer(HtmlLiveSpike.debounce)(() => fired = true);
      async.elapse(HtmlLiveSpike.target - const Duration(milliseconds: 100));
      expect(fired, isTrue);
    });
  });
}
