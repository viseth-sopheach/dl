import 'package:flutter/material.dart';

import '../theme/glass_decoration.dart';

/// Floating message. [aboveNav] keeps it clear of the tab bar on tab screens.
void showMessage(BuildContext context, String message, {bool aboveNav = true}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      margin: EdgeInsets.fromLTRB(16, 0, 16, aboveNav ? kNavClearance - 16 : 16),
      duration: const Duration(seconds: 3),
    ));
}
