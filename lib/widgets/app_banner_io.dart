import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ads/ad_unit.dart';
import '../ads/ads_bootstrap.dart';

/// Height, in dp, of a standard anchored adaptive banner for [width].
///
/// Reserved before the creative arrives so the page does not jump when the
/// ad fills. Standard anchored adaptive banners are 50-60dp tall on phones
/// (about 15% of the width, never below 50dp) and up to 90dp on wide
/// screens, so the estimate stays within 50-60dp up to 600dp wide.
int anchoredBannerHeight(int width) {
  if (width <= 0) return 50;
  final maxHeight = width < 600 ? 60 : 90;
  final height = (width * 0.15).round();
  if (height < 50) return 50;
  if (height > maxHeight) return maxHeight;
  return height;
}

/// The app's only ad: one anchored adaptive banner pinned to the bottom of
/// every screen.
///
/// It wraps the whole navigator (from `MaterialApp.builder`), so every route,
/// dialog and sheet is laid out above it, and a single [BannerAd] lives for
/// the whole session instead of reloading per page. Refreshing is left to
/// AdMob: the refresh rate is set on the ad unit in the AdMob console.
class AppBannerHost extends StatefulWidget {
  const AppBannerHost({super.key, required this.child});

  final Widget child;

  @override
  State<AppBannerHost> createState() => _AppBannerHostState();
}

class _AppBannerHostState extends State<AppBannerHost> {
  BannerAd? _banner;
  int? _width;
  Orientation? _orientation;
  double? _height;
  bool _loaded = false;
  bool _failed = false;
  int _request = 0;

  bool get _supported => Platform.isAndroid || Platform.isIOS;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_supported) return;
    final media = MediaQuery.of(context);
    final width = media.size.width.truncate();
    final orientation = media.orientation;
    if (width < 200) return;
    // Only a new width or orientation needs a new creative size.
    if (_width == width && _orientation == orientation) return;
    _width = width;
    _orientation = orientation;
    _height = anchoredBannerHeight(width).toDouble();
    _load(width, orientation);
  }

  Future<void> _load(int width, Orientation orientation) async {
    final request = ++_request;
    _banner?.dispose();
    _banner = null;
    _loaded = false;
    _failed = false;
    final ready = await startMobileAds();
    if (!mounted || request != _request) return;
    if (!ready) {
      setState(() => _failed = true);
      return;
    }
    // Standard anchored adaptive banner (50-60dp on phones). The large
    // variant reserves a taller slot (up to about 90-100dp or more), and a normal creative is then drawn
    // centered in that taller slot, leaving blank bands above and below it.
    // ignore: deprecated_member_use
    final adaptive = await AdSize.getAnchoredAdaptiveBannerAdSize(
      orientation,
      width,
    );
    if (!mounted || request != _request) return;
    final size =
        adaptive ?? AdSize(width: width, height: anchoredBannerHeight(width));
    // Lock the slot to the requested size before the creative arrives.
    setState(() => _height = size.height.toDouble());
    final banner = BannerAd(
      adUnitId: kAdMobBannerUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted || !identical(_banner, ad)) {
            ad.dispose();
            return;
          }
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!identical(_banner, ad)) return;
          _banner = null;
          if (!mounted) return;
          // Collapse the slot instead of leaving an empty strip.
          setState(() {
            _loaded = false;
            _failed = true;
          });
        },
      ),
    );
    _banner = banner;
    try {
      await banner.load();
    } catch (error) {
      debugPrint('banner load failed: $error');
      if (identical(_banner, banner)) _banner = null;
      banner.dispose();
      if (mounted && request == _request) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _request++;
    _banner?.dispose();
    _banner = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = _height;
    if (!_supported || _failed || height == null) return widget.child;
    final media = MediaQuery.of(context);
    final bottomInset = media.viewPadding.bottom;
    final slot = height + bottomInset;
    final banner = _banner;
    final content = MediaQuery(
      // The banner's SafeArea owns the bottom system inset now; the keyboard
      // inset is reduced by the strip it already covers.
      data: media
          .removePadding(removeBottom: true)
          .removeViewPadding(removeBottom: true)
          .copyWith(
            viewInsets: media.viewInsets.copyWith(
              bottom: math.max(0, media.viewInsets.bottom - slot),
            ),
          ),
      child: widget.child,
    );
    return Column(
      children: [
        Expanded(child: content),
        ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            child: SizedBox(
              width: double.infinity,
              height: height,
              child: _loaded && banner != null
                  ? Center(
                      child: SizedBox(
                        width: banner.size.width.toDouble(),
                        height: banner.size.height.toDouble(),
                        child: AdWidget(ad: banner),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
