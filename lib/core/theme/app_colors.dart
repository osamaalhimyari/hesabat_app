import 'package:flutter/material.dart';

/// Semantic color tokens. Two concrete palettes (light/dark) implement this and
/// [AppTheme] maps them onto a Material [ThemeData]. Hesabat uses an emerald
/// accent; `success` = money owed to the user (positive), `error` = money the
/// user owes (negative).
abstract class AppColors {
  Color get primary;
  Color get onPrimary;
  Color get secondary;
  Color get scaffoldBackground;
  Color get surface;
  Color get surfaceVariant;
  Color get textPrimary;
  Color get textSecondary;
  Color get textHint;
  Color get inputFill;
  Color get border;
  Color get success;
  Color get info;
  Color get warning;
  Color get error;
}

/// Dark — OLED-friendly near-black with a violet accent.
class DarkColors implements AppColors {
  @override
  Color get primary => const Color(0xFFA78BFA); // violet-400 (pops on near-black)
  @override
  Color get onPrimary => const Color(0xFF1E1035); // deep violet, near-black
  @override
  Color get secondary => const Color(0xFFC4B5FD); // violet-300

  @override
  Color get scaffoldBackground => const Color(0xFF0B0D11);
  @override
  Color get surface => const Color(0xFF14171D);
  @override
  Color get surfaceVariant => const Color(0xFF1C2027);

  @override
  Color get textPrimary => const Color(0xFFEDEFF2);
  @override
  Color get textSecondary => const Color(0xFF9AA3B0);
  @override
  Color get textHint => const Color(0xFF626B79);

  @override
  Color get inputFill => const Color(0xFF1C2027);
  @override
  Color get border => const Color(0xFF262B34);

  @override
  Color get success => const Color(0xFF34D399);
  @override
  Color get info => const Color(0xFF60A5FA);
  @override
  Color get warning => const Color(0xFFFBBF24);
  @override
  Color get error => const Color(0xFFF87171);
}

/// Light — a calm alternative with the same violet accent.
class LightColors implements AppColors {
  @override
  Color get primary => const Color(0xFF7C3AED); // violet-600 (medium purple)
  @override
  Color get onPrimary => const Color(0xFFFFFFFF);
  @override
  Color get secondary => const Color(0xFF8B5CF6); // violet-500

  @override
  Color get scaffoldBackground => const Color(0xFFF7F8FA);
  @override
  Color get surface => const Color(0xFFFFFFFF);
  @override
  Color get surfaceVariant => const Color(0xFFEFF1F4);

  @override
  Color get textPrimary => const Color(0xFF15181E);
  @override
  Color get textSecondary => const Color(0xFF55606E);
  @override
  Color get textHint => const Color(0xFF98A1AE);

  @override
  Color get inputFill => const Color(0xFFEFF1F4);
  @override
  Color get border => const Color(0xFFE2E5EA);

  @override
  Color get success => const Color(0xFF059669);
  @override
  Color get info => const Color(0xFF2563EB);
  @override
  Color get warning => const Color(0xFFD97706);
  @override
  Color get error => const Color(0xFFDC2626);
}
