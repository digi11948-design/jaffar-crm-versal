import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';


// =====================================================================
// 1. THEME MODEL (Colors, Gradients, Typography)
// =====================================================================
class ThemeModel {
  final String name;
  final bool isDark;

  // Base Colors
  final Color bgColor;
  final Color glassBg;
  final Color surfaceSubtle;
  final Color textMain;
  final Color textMuted;
  final Color borderColor;

  // Brand & Status Colors
  final Color tealHighlight; // Primary (Blue)
  final Color goldLight;     // Secondary (Orange)
  final Color successColor;  // Green
  final Color dangerColorAccent; // Red
  final Color purpleAccent;  // Purple

  // Gradients (Exact HTML 135deg equivalent)
  final LinearGradient blueGrad;
  final LinearGradient greenGrad;
  final LinearGradient purpleGrad;
  final LinearGradient orangeGrad;

  const ThemeModel({
    required this.name,
    required this.isDark,
    required this.bgColor,
    required this.glassBg,
    required this.surfaceSubtle,
    required this.textMain,
    required this.textMuted,
    required this.borderColor,
    required this.tealHighlight,
    required this.goldLight,
    required this.successColor,
    required this.dangerColorAccent,
    required this.purpleAccent,
    required this.blueGrad,
    required this.greenGrad,
    required this.purpleGrad,
    required this.orangeGrad,
  });

  // --- GETTERS FOR COMPATIBILITY ---
  Color get primaryColor => tealHighlight;
  Color get secondaryColor => goldLight;
  Color get dangerColor => dangerColorAccent;
  Color get successColorAccent => successColor;

  // Typography (Inter - As per HTML)
  TextTheme get textTheme => TextTheme(
    displayLarge: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w700, color: textMain, letterSpacing: -0.5),
    headlineMedium: GoogleFonts.inter(fontSize: 26, fontWeight: FontWeight.w800, color: textMain, letterSpacing: -0.5),
    headlineSmall: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: textMain),
    titleLarge: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: textMain),
    titleMedium: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: textMain),
    titleSmall: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: textMain),
    bodyLarge: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: textMain),
    bodyMedium: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400, color: textMain),
    bodySmall: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: textMuted),
    labelSmall: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: textMuted, letterSpacing: 0.4),
  );
}

// =====================================================================
// 2. THEMES COLLECTION (Light & Dark)
// =====================================================================
class AppThemes {
  AppThemes._();

  static final List<ThemeModel> allThemes = [
    // 1. Colorful Daylight (Light Mode)
    const ThemeModel(
      name: 'Colorful Daylight',
      isDark: false,
      bgColor: Color(0xFFF8FAFC),
      glassBg: Color(0xFFFFFFFF),
      surfaceSubtle: Color(0xFFF1F5F9),
      textMain: Color(0xFF0F172A),
      textMuted: Color(0xFF64748B),
      borderColor: Color(0xFFE2E8F0),

      tealHighlight: Color(0xFF2563EB), // Blue
      goldLight: Color(0xFFF97316),     // Orange
      successColor: Color(0xFF16A34A),  // Green
      dangerColorAccent: Color(0xFFEF4444), // Red
      purpleAccent: Color(0xFF9333EA),  // Purple

      // HTML 135deg = topLeft to bottomRight
      blueGrad: LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      greenGrad: LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF065F46)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      purpleGrad: LinearGradient(colors: [Color(0xFF9333EA), Color(0xFF4C1D95)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      orangeGrad: LinearGradient(colors: [Color(0xFFF97316), Color(0xFF9A3412)], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),

    // 2. Aurora Midnight Dark (Dark Mode)
    const ThemeModel(
      name: 'Aurora Midnight',
      isDark: true,
      bgColor: Color(0xFF090D16),
      glassBg: Color(0xFF111827),
      surfaceSubtle: Color(0xFF1E293B),
      textMain: Color(0xFFF8FAFC),
      textMuted: Color(0xFF94A3B8),
      borderColor: Color(0xFF1E293B),

      tealHighlight: Color(0xFF06B6D4), // Cyan
      goldLight: Color(0xFFF59E0B),     // Amber
      successColor: Color(0xFF22C55E),  // Green
      dangerColorAccent: Color(0xFFEF4444), // Red
      purpleAccent: Color(0xFFEC4899),  // Pink

      blueGrad: LinearGradient(colors: [Color(0xFF06B6D4), Color(0xFF1D4ED8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      greenGrad: LinearGradient(colors: [Color(0xFF22C55E), Color(0xFF0F766E)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      purpleGrad: LinearGradient(colors: [Color(0xFFEC4899), Color(0xFF7E22CE)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      orangeGrad: LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFB45309)], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
  ];

  static ThemeModel current = allThemes[0];
}

// =====================================================================
// 3. THEME DATA BUILDER (Material App Integration)
// =====================================================================
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(AppThemes.current);

  static ThemeData _build(ThemeModel theme) {
    final bg = theme.bgColor;
    final surface = theme.glassBg;
    final surfaceSubtle = theme.surfaceSubtle;
    final text = theme.textMain;
    final muted = theme.textMuted;
    final border = theme.borderColor;
    final primary = theme.tealHighlight;
    final accent = theme.goldLight;

    final base = ThemeData(
      brightness: theme.isDark ? Brightness.dark : Brightness.light,
      useMaterial3: true,
    );

    final scheme = ColorScheme(
      brightness: theme.isDark ? Brightness.dark : Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      secondary: accent,
      onSecondary: Colors.white,
      error: theme.dangerColorAccent,
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      outline: border,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      textTheme: theme.textTheme,
      dividerColor: border,
      hintColor: muted,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: text),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w500),
        hintStyle: TextStyle(color: muted, fontSize: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: border, width: 1)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: border, width: 1)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: primary, width: 1.5)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: border, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

// =====================================================================
// 4. CENTRALIZED UI COMPONENTS (Reusable Widgets)
// =====================================================================

/// **KPI Gradient Card**: Yeh widget HTML wale 4 gradient cards ki exact copy hai.
/// Ise poore CRM mein use karein.
/// Example: AppKpiCard(title: 'Revenue', value: '12.5M', icon: Icons.money, gradient: theme.blueGrad)
///
/// FIX (overflow): lamba `trendText` ab ellipsis (...) ke saath kat jata hai aur
/// lamba `value` card mein fit hone ke liye apne aap chhota ho jata hai, is liye
/// "RIGHT OVERFLOWED BY x PIXELS" wali patti nahi aati.
///
/// - `trendIcon`: default upar wala arrow. Agar arrow nahi chahiye (jaise
///   "Needs attention" jaisi line) to `trendIcon: null` dein.
/// - `width`: default 240. SizedBox/Expanded ke andar ho to parent ki width lagti hai.
class AppKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final LinearGradient gradient;
  final String? trendText;
  final IconData? trendIcon;
  final double width;
  final VoidCallback? onTap;

  const AppKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.gradient,
    this.trendText,
    this.trendIcon = Icons.arrow_upward,
    this.width = 240,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    const trendColor = Color(0xFFA7F3D0);

    // Material + Ink: taake tap par ripple gradient ke upar nazar aaye.
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        width: width,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: gradient.colors.first.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                // Icon Box (Glass effect)
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                // Text Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // Lamba number card mein fit ho jaye
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (trendText != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (trendIcon != null) ...[
                              Icon(trendIcon, size: 12, color: trendColor),
                              const SizedBox(width: 4),
                            ],
                            // Expanded + ellipsis: lamba text overflow nahi karega
                            Expanded(
                              child: Text(
                                trendText!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: trendColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// **Panel Card**: HTML wale charts aur tables ke dabbe.
/// Isme Header (Gradient) aur Body (Glass) hota hai.
///
/// FIX: Pehle body hamesha `Expanded` mein tha, is liye bounded height
/// (jaise SizedBox ke andar) chahiye thi. Scroll view / Column ke andar
/// (unbounded height) yeh "non-zero flex but unbounded height" error
/// har frame throw karta tha -> blank screen / hang.
/// Ab agar height bounded ho to Expanded, warna body apni natural height leti hai.
class AppPanel extends StatelessWidget {
  final String title;
  final IconData? headerIcon;
  final LinearGradient? headerGradient; // Agar null ho to default glass
  final Widget child;
  final Widget? headerTrailing;

  const AppPanel({
    super.key,
    required this.title,
    this.headerIcon,
    this.headerGradient,
    required this.child,
    this.headerTrailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool bounded = constraints.hasBoundedHeight;
        final Widget body = Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        );

        return Container(
          decoration: BoxDecoration(
            color: theme.glassBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.borderColor),
            boxShadow: [
              BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.05), blurRadius: 15, offset: const Offset(0, 5)),
            ],
          ),
          child: Column(
            mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: headerGradient ?? theme.blueGrad, // Fallback to Blue
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                ),
                child: Row(
                  children: [
                    if (headerIcon != null) ...[
                      Icon(headerIcon, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (headerTrailing != null) headerTrailing!,
                  ],
                ),
              ),
              // Body
              if (bounded) Expanded(child: body) else body,
            ],
          ),
        );
      },
    );
  }
}

/// **Chart Wrapper**: Charts ko ek uniform size dene ke liye.
/// Iske andar aap LineChart, BarChart, ya PieChart rakh sakte hain.
class AppChartWrapper extends StatelessWidget {
  final Widget chart;
  final double height;

  const AppChartWrapper({
    super.key,
    required this.chart,
    this.height = 240,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: chart,
    );
  }
}