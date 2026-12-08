import 'package:material_ui/material_ui.dart';

import 'lemmit_colors.dart';

export 'lemmit_colors.dart';

/// Deterministic avatar colors. These stay stable across themes so users can
/// still recognise people and communities at a glance.
class AppColors {
  const AppColors._();

  static const avatarPalette = <Color>[
    Color(0xFF6250A8),
    Color(0xFF287B62),
    Color(0xFFA35D42),
    Color(0xFF557C9C),
    Color(0xFF8A5D8F),
    Color(0xFF7B6B35),
    Color(0xFF3D6E8C),
  ];
}

/// Convenient access to the active palette from any widget.
extension LemmitColorsContext on BuildContext {
  LemmitColors get colors => LemmitColors.of(this);
}
