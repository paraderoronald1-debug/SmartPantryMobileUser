import 'package:flutter/widgets.dart';

class Responsive {
  static bool mobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 720;
  static bool tablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= 720 && width < 1100;
  }

  static bool desktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1100;
}
