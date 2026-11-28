import 'package:flutter/material.dart';

import 'package:sentinel/core/theme/app_colors.dart';

Color classColor(String c) => switch (c) {
      'Normal' => AppColors.success,
      'DoS' => AppColors.primary,
      'Probe' => AppColors.info,
      'R2L' => AppColors.purple,
      'U2R' => AppColors.danger,
      _ => AppColors.textMuted,
    };
