import 'package:flutter/material.dart';

/// Bảng màu giao diện mới (bản 1.0.2) – nền xám xanh nhạt, thẻ trắng, xanh công nghệ.
class AppColors {
  static const accent = Color(0xFF2563EB); // nút chính, ổ khóa, chấm passcode
  static const accentText = Color(0xFF1D4ED8); // chữ màu nhấn trên nền sáng
  static const accentSoft = Color(0xFFE9F0FF); // nền nhạt màu nhấn
  static const background = Color(0xFFF3F6FB); // nền màn hình
  static const surface = Color(0xFFFFFFFF); // thẻ, ô nhập
  static const text = Color(0xFF0F1B2D); // chữ chính
  static const textSub = Color(0xFF566377); // chữ phụ
  static const muted = Color(0xFF8B97A8); // chữ rất phụ, mũi tên
  static const border = Color(0xFFE2E8F1); // viền, đường kẻ
  static const error = Color(0xFFC0262D); // báo lỗi, nút xóa
  static const errorSoft = Color(0xFFFDECEC);
  static const ok = Color(0xFF15803D); // thành công
  static const okSoft = Color(0xFFE7F6EC);
  static const okText = Color(0xFF14532D);
  static const warnSoft = Color(0xFFFFF4E2); // khung cảnh báo
  static const warnText = Color(0xFF8A4B06);
  static const navy = Color(0xFF0E1F3D); // thông báo nổi
  static const dotEmpty = Color(0xFFA9B4C4); // chấm passcode chưa nhập
}

/// Bóng đổ mềm cho các thẻ.
class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0D0F1B2D), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0F0F1B2D), blurRadius: 20, offset: Offset(0, 6)),
  ];
  static const raised = [
    BoxShadow(color: Color(0x1F0F1B2D), blurRadius: 30, offset: Offset(0, 10)),
  ];
  static const accent = [
    BoxShadow(color: Color(0x472563EB), blurRadius: 20, offset: Offset(0, 8)),
  ];
}

const String kAppFont = 'Inter';

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: kAppFont,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: AppColors.surface,
      error: AppColors.error,
    ),
    scaffoldBackgroundColor: AppColors.background,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.navy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
