import 'package:flutter/widgets.dart';

/// Web and other non-mobile builds show no ad: the child is returned as is.
class AppBannerHost extends StatelessWidget {
  const AppBannerHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
