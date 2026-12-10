import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

import 'app_colors.dart';

/// Identifies one of the built-in base palettes.
enum RemmyThemeId {
  ember(l.themeEmber, l.themeEmberDesc),
  midnight(l.themeMidnight, l.themeMidnightDesc),
  amoled(l.themeAmoled, l.themeAmoledDesc),
  forest(l.themeForest, l.themeForestDesc),
  rose(l.themeRose, l.themeRoseDesc),
  paper(l.themePaper, l.themePaperDesc),
  materialLight(l.themeMaterialLight, l.themeMaterialLightDesc),
  materialDark(l.themeMaterialDark, l.themeMaterialDarkDesc),
  dynamicSystem(
    l.themeDynamicSystem,
    l.themeDynamicSystemDesc,
  );

  const RemmyThemeId(this.label, this.description);

  final String label;
  final String description;
}

/// Optional accent overrides that apply on top of any base palette.
enum RemmyAccent {
  themeDefault(l.accentThemeDefault, null),
  orange(l.accentOrange, Color(0xFFFF6038)),
  blue(l.accentBlue, Color(0xFF4C8DFF)),
  green(l.accentGreen, Color(0xFF46B96B)),
  violet(l.accentViolet, Color(0xFF9A6BFF)),
  pink(l.accentPink, Color(0xFFF26B9C)),
  amber(l.accentAmber, Color(0xFFF2B134)),
  teal(l.accentTeal, Color(0xFF2FB8A6)),
  red(l.accentRed, Color(0xFFE5544B));

  const RemmyAccent(this.label, this.color);

  final String label;
  final Color? color;
}

/// All themed colors used by the UI.
///
/// Widgets read this through [RemmyColors.of] (or `context.colors`) so a
/// theme change rebuilds every dependent widget immediately.
@immutable
class RemmyColors extends ThemeExtension<RemmyColors> {
  const RemmyColors({
    required this.id,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceHigh,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.accentBright,
    required this.onAccent,
    required this.downvote,
    required this.overlay,
    required this.nsfw,
  });

  final RemmyThemeId id;
  final Brightness brightness;

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceHigh;
  final Color border;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textFaint;

  final Color accent;
  final Color accentBright;
  final Color onAccent;
  final Color downvote;
  final Color overlay;
  final Color nsfw;

  bool get isLight => brightness == Brightness.light;

  /// True for seed-generated and system-dynamic Material schemes, where the
  /// UI switches to stock Material components (NavigationBar, drawer
  /// destinations, ListTiles).
  bool get isMaterialScheme =>
      id == RemmyThemeId.materialLight ||
      id == RemmyThemeId.materialDark ||
      id == RemmyThemeId.dynamicSystem;

  List<Color> get avatarPalette => AppColors.avatarPalette;

  /// The base palette for a theme, before any accent override.
  static RemmyColors base(RemmyThemeId id) => switch (id) {
        RemmyThemeId.ember => _ember,
        RemmyThemeId.midnight => _midnight,
        RemmyThemeId.amoled => _amoled,
        RemmyThemeId.forest => _forest,
        RemmyThemeId.rose => _rose,
        RemmyThemeId.paper => _paper,
        RemmyThemeId.materialLight => fromSeed(const Color(0xFF6750A4),
            Brightness.light, RemmyThemeId.materialLight),
        RemmyThemeId.materialDark => fromSeed(const Color(0xFFD0BCFF),
            Brightness.dark, RemmyThemeId.materialDark),
        RemmyThemeId.dynamicSystem => fromSeed(const Color(0xFF6750A4),
            Brightness.light, RemmyThemeId.dynamicSystem),
      };

  /// Builds a palette from a full Material 3 [ColorScheme] (seed-generated
  /// or system dynamic). This is what makes the Material themes use real
  /// Material component colors rather than just a swapped accent.
  static RemmyColors fromColorScheme(ColorScheme scheme, RemmyThemeId id) {
    final light = scheme.brightness == Brightness.light;
    return RemmyColors(
      id: id,
      brightness: scheme.brightness,
      background: scheme.surface,
      surface: scheme.surfaceContainerLow,
      surfaceRaised: scheme.surfaceContainerHigh,
      surfaceHigh: scheme.surfaceContainerHighest,
      border: scheme.outlineVariant,
      borderStrong: scheme.outline,
      textPrimary: scheme.onSurface,
      textSecondary: scheme.onSurfaceVariant,
      textMuted: scheme.onSurfaceVariant.withValues(alpha: light ? 0.85 : 0.8),
      textFaint: scheme.onSurfaceVariant.withValues(alpha: 0.6),
      accent: scheme.primary,
      accentBright: scheme.primaryContainer,
      onAccent: scheme.onPrimary,
      downvote: scheme.tertiary,
      overlay: scheme.scrim.withValues(alpha: 0.8),
      nsfw: scheme.error,
    );
  }

  /// A Material 3 palette generated from [seed] via the standard M3
  /// tonal-palette algorithm.
  static RemmyColors fromSeed(
      Color seed, Brightness brightness, RemmyThemeId id) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    return fromColorScheme(scheme, id);
  }

  /// Resolves a base theme plus an optional user accent.
  static RemmyColors resolve(RemmyThemeId id, RemmyAccent accent) {
    final palette = base(id);
    final color = accent.color;
    if (color == null) return palette;
    return palette.withAccent(color);
  }

  RemmyColors withAccent(Color color) {
    final bright = Color.lerp(color, Colors.black, isLight ? 0.16 : 0.12)!;
    return copyWith(
      accent: color,
      accentBright: bright,
      onAccent: color.computeLuminance() > 0.55 ? Colors.black : Colors.white,
    );
  }

  static RemmyColors of(BuildContext context) {
    final colors = Theme.of(context).extension<RemmyColors>();
    if (colors != null) return colors;
    return base(RemmyThemeId.ember);
  }

  @override
  RemmyColors copyWith({
    RemmyThemeId? id,
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceHigh,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textFaint,
    Color? accent,
    Color? accentBright,
    Color? onAccent,
    Color? downvote,
    Color? overlay,
    Color? nsfw,
  }) {
    return RemmyColors(
      id: id ?? this.id,
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textFaint: textFaint ?? this.textFaint,
      accent: accent ?? this.accent,
      accentBright: accentBright ?? this.accentBright,
      onAccent: onAccent ?? this.onAccent,
      downvote: downvote ?? this.downvote,
      overlay: overlay ?? this.overlay,
      nsfw: nsfw ?? this.nsfw,
    );
  }

  @override
  RemmyColors lerp(ThemeExtension<RemmyColors>? other, double t) {
    if (other is! RemmyColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return RemmyColors(
      id: t < 0.5 ? id : other.id,
      brightness: t < 0.5 ? brightness : other.brightness,
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      textFaint: mix(textFaint, other.textFaint),
      accent: mix(accent, other.accent),
      accentBright: mix(accentBright, other.accentBright),
      onAccent: mix(onAccent, other.onAccent),
      downvote: mix(downvote, other.downvote),
      overlay: mix(overlay, other.overlay),
      nsfw: mix(nsfw, other.nsfw),
    );
  }

  static const _ember = RemmyColors(
    id: RemmyThemeId.ember,
    brightness: Brightness.dark,
    background: Color(0xFF0E1113),
    surface: Color(0xFF171B1E),
    surfaceRaised: Color(0xFF252B2E),
    surfaceHigh: Color(0xFF2E3539),
    border: Color(0xFF303639),
    borderStrong: Color(0xFF465056),
    textPrimary: Color(0xFFF5F5F5),
    textSecondary: Color(0xFFB0B7BA),
    textMuted: Color(0xFF899195),
    textFaint: Color(0xFF6C7478),
    accent: Color(0xFFFF6038),
    accentBright: Color(0xFFFF4500),
    onAccent: Colors.white,
    downvote: Color(0xFF5C8DDE),
    overlay: Color(0xCC0E1113),
    nsfw: Color(0xFFE05D5D),
  );

  static const _midnight = RemmyColors(
    id: RemmyThemeId.midnight,
    brightness: Brightness.dark,
    background: Color(0xFF0A1220),
    surface: Color(0xFF111C2E),
    surfaceRaised: Color(0xFF1A2941),
    surfaceHigh: Color(0xFF22344F),
    border: Color(0xFF25344A),
    borderStrong: Color(0xFF3A4E6B),
    textPrimary: Color(0xFFF2F5FA),
    textSecondary: Color(0xFFAFBED2),
    textMuted: Color(0xFF7F8FA6),
    textFaint: Color(0xFF62718A),
    accent: Color(0xFF4C8DFF),
    accentBright: Color(0xFF2F6FE8),
    onAccent: Colors.white,
    downvote: Color(0xFFFF8A5B),
    overlay: Color(0xCC0A1220),
    nsfw: Color(0xFFE0607A),
  );

  static const _amoled = RemmyColors(
    id: RemmyThemeId.amoled,
    brightness: Brightness.dark,
    background: Color(0xFF000000),
    surface: Color(0xFF0A0A0A),
    surfaceRaised: Color(0xFF161616),
    surfaceHigh: Color(0xFF1F1F1F),
    border: Color(0xFF262626),
    borderStrong: Color(0xFF3A3A3A),
    textPrimary: Color(0xFFFAFAFA),
    textSecondary: Color(0xFFB5B5B5),
    textMuted: Color(0xFF8A8A8A),
    textFaint: Color(0xFF666666),
    accent: Color(0xFFFF6038),
    accentBright: Color(0xFFFF4500),
    onAccent: Colors.white,
    downvote: Color(0xFF6AA1FF),
    overlay: Color(0xCC000000),
    nsfw: Color(0xFFE05D5D),
  );

  static const _forest = RemmyColors(
    id: RemmyThemeId.forest,
    brightness: Brightness.dark,
    background: Color(0xFF0B1410),
    surface: Color(0xFF111D17),
    surfaceRaised: Color(0xFF1A2B22),
    surfaceHigh: Color(0xFF22382C),
    border: Color(0xFF263B30),
    borderStrong: Color(0xFF3A5745),
    textPrimary: Color(0xFFF1F7F3),
    textSecondary: Color(0xFFAFC4B7),
    textMuted: Color(0xFF7F978A),
    textFaint: Color(0xFF627A6C),
    accent: Color(0xFF52C97A),
    accentBright: Color(0xFF34A85C),
    onAccent: Colors.black,
    downvote: Color(0xFF7FB2FF),
    overlay: Color(0xCC0B1410),
    nsfw: Color(0xFFE0605E),
  );

  static const _rose = RemmyColors(
    id: RemmyThemeId.rose,
    brightness: Brightness.dark,
    background: Color(0xFF160F13),
    surface: Color(0xFF1F151A),
    surfaceRaised: Color(0xFF2C1F26),
    surfaceHigh: Color(0xFF392830),
    border: Color(0xFF3A2833),
    borderStrong: Color(0xFF553B49),
    textPrimary: Color(0xFFF9F0F4),
    textSecondary: Color(0xFFC9B3BE),
    textMuted: Color(0xFF9E8792),
    textFaint: Color(0xFF7E6873),
    accent: Color(0xFFF26B9C),
    accentBright: Color(0xFFD94A80),
    onAccent: Colors.white,
    downvote: Color(0xFF8E9BFF),
    overlay: Color(0xCC160F13),
    nsfw: Color(0xFFE05D5D),
  );

  static const _paper = RemmyColors(
    id: RemmyThemeId.paper,
    brightness: Brightness.light,
    background: Color(0xFFF6F4EF),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFEDEAE3),
    surfaceHigh: Color(0xFFE3DFD6),
    border: Color(0xFFD9D4CA),
    borderStrong: Color(0xFFC2BCB0),
    textPrimary: Color(0xFF1B1B1B),
    textSecondary: Color(0xFF4B4B4B),
    textMuted: Color(0xFF6D6D6D),
    textFaint: Color(0xFF8C8C8C),
    accent: Color(0xFFC94F1D),
    accentBright: Color(0xFFA83E12),
    onAccent: Colors.white,
    downvote: Color(0xFF2F6FBF),
    overlay: Color(0xCCF6F4EF),
    nsfw: Color(0xFFC23B3B),
  );
}
