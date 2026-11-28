import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:sentinel/core/theme/app_colors.dart';

/// Monospace style used for telemetry labels, numbers and badges.
TextStyle mono({
  double size = 12,
  FontWeight weight = FontWeight.w500,
  Color color = AppColors.textPrimary,
  double spacing = 0,
}) =>
    GoogleFonts.jetBrainsMono(
        fontSize: size, fontWeight: weight, color: color, letterSpacing: spacing);
