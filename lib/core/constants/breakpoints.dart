import 'package:flutter/widgets.dart';

class Breakpoints {
  Breakpoints._();
  static const double mobile = 700;
  static const double desktop = 1000;

  static bool isDesktop(BuildContext c) => MediaQuery.sizeOf(c).width >= desktop;
  static bool isMobile(BuildContext c) => MediaQuery.sizeOf(c).width < mobile;
}
