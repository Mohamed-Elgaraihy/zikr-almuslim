import 'package:flutter_test/flutter_test.dart';
import 'package:zikr_almuslim/widgets/app_banner_io.dart';

void main() {
  test('reserved banner height matches a standard anchored banner', () {
    expect(anchoredBannerHeight(0), 50);
    expect(anchoredBannerHeight(320), 50);
    expect(anchoredBannerHeight(360), 54);
    expect(anchoredBannerHeight(412), 60);
    expect(anchoredBannerHeight(480), 60);
    // Tablets may get a taller standard anchored banner, up to 90dp.
    expect(anchoredBannerHeight(800), 90);
    expect(anchoredBannerHeight(1200), 90);
  });
}
