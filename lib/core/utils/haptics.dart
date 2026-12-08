import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/settings_controller.dart';

/// Short confirmation tap used for vote/save actions when haptics are enabled.
void hapticTap(BuildContext context) {
  if (maybeSettings(context)?.haptics ?? false) {
    HapticFeedback.selectionClick();
  }
}
