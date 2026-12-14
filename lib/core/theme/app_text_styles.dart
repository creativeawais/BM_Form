import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

// Noto Nastaliq Urdu is tall, so line-heights are generous to avoid clipping.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle get h1 => GoogleFonts.notoNastaliqUrdu(
        fontSize: 28,
        height: 2.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textMain,
      );

  static TextStyle get h2 => GoogleFonts.notoNastaliqUrdu(
        fontSize: 22,
        height: 2.0,
        fontWeight: FontWeight.w700,
        color: AppColors.textMain,
      );

  static TextStyle get title => GoogleFonts.notoNastaliqUrdu(
        fontSize: 18,
        height: 1.9,
        fontWeight: FontWeight.w600,
        color: AppColors.textMain,
      );

  static TextStyle get body => GoogleFonts.notoNastaliqUrdu(
        fontSize: 16,
        height: 1.85,
        fontWeight: FontWeight.w400,
        color: AppColors.textMain,
      );

  static TextStyle get caption => GoogleFonts.notoNastaliqUrdu(
        fontSize: 13,
        height: 1.8,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  static TextStyle get button => GoogleFonts.notoNastaliqUrdu(
        fontSize: 16,
        height: 1.75,
        fontWeight: FontWeight.w600,
        color: AppColors.white,
      );
}
