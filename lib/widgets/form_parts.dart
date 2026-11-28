import 'package:flutter/material.dart';

import '../theme.dart';

/// Các mảnh giao diện dùng chung (giao diện mới 1.0.2).

/// Kiểu ô nhập chữ lớn, viền bo tròn, sáng viền xanh khi đang nhập.
InputDecoration appInputDecoration({String? hint, Widget? suffix}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: 2),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.muted, fontSize: 19),
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
    enabledBorder: border(AppColors.border),
    disabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.accent),
    errorBorder: border(AppColors.error),
    focusedErrorBorder: border(AppColors.error),
    suffixIcon: suffix,
  );
}

/// Nút chính (nền xanh).
ButtonStyle primaryButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: AppColors.accent,
    foregroundColor: Colors.white,
    disabledBackgroundColor: const Color(0xFFA8C0F5),
    disabledForegroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    textStyle: const TextStyle(
        fontFamily: kAppFont, fontSize: 19, fontWeight: FontWeight.w700),
  );
}

/// Nút phụ nền xanh nhạt.
ButtonStyle softButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: AppColors.accentSoft,
    foregroundColor: AppColors.accentText,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    textStyle: const TextStyle(
        fontFamily: kAppFont, fontSize: 18, fontWeight: FontWeight.w700),
  );
}

/// Nút chữ (Hủy...).
ButtonStyle ghostButtonStyle() {
  return TextButton.styleFrom(
    foregroundColor: AppColors.textSub,
    minimumSize: const Size(0, 52),
    textStyle: const TextStyle(
        fontFamily: kAppFont, fontSize: 18, fontWeight: FontWeight.w600),
  );
}

/// Nút chính cao 64, có thể hiện "Đang ...".
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busyText,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? busyText; // khác null = đang xử lý
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && busyText == null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: enabled ? AppShadows.accent : null,
      ),
      child: SizedBox(
        height: 64,
        width: double.infinity,
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          style: primaryButtonStyle(),
          child: busyText != null
              ? busyLabel(busyText!)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(label,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: 10),
                      Icon(icon, size: 24),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// Chữ "Đang ..." kèm vòng xoay, đặt trong nút khi đang xử lý.
Widget busyLabel(String text) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
      ),
      const SizedBox(width: 12),
      Text(text),
    ],
  );
}

/// Thẻ trắng bo góc lớn có bóng mờ.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

/// Nút vuông bo góc 52×52 (nút quay lại...).
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppShadows.card,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Icon(icon, color: AppColors.text, size: 24),
          ),
        ),
      ),
    );
  }
}

/// Đầu trang: nút quay lại, tiêu đề lớn và dòng phụ.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBack)
            SquareIconButton(
              icon: Icons.arrow_back_ios_new_rounded,
              tooltip: 'Quay lại',
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
          SizedBox(height: showBack ? 18 : 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(title, style: AppText.pageTitle),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(subtitle!, style: AppText.subtitle),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kiểu chữ dùng chung.
class AppText {
  static const pageTitle = TextStyle(
    fontSize: 31,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: AppColors.text,
  );
  static const bigTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.7,
    color: AppColors.text,
  );
  static const subtitle =
      TextStyle(fontSize: 17, color: AppColors.textSub, height: 1.4);
  static const label = TextStyle(
      fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text);
  static const smallLabel = TextStyle(
      fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textSub);
}

/// Nhãn đậm phía trên ô nhập.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(text, style: AppText.label),
    );
  }
}

enum NoteKind { info, warn, ok }

/// Khung ghi chú màu: thông tin (xanh), cảnh báo (cam), yên tâm (xanh lá).
class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key, this.kind = NoteKind.info});

  final String text;
  final NoteKind kind;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (kind) {
      NoteKind.info => (
          AppColors.accentSoft,
          const Color(0xFF1E3A8A),
          Icons.info_outline_rounded
        ),
      NoteKind.warn => (
          AppColors.warnSoft,
          AppColors.warnText,
          Icons.warning_amber_rounded
        ),
      NoteKind.ok => (
          AppColors.okSoft,
          AppColors.okText,
          Icons.verified_user_outlined
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 15.5, color: fg, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nhãn nhỏ dạng viên thuốc (ví dụ "Bước 1 / 3", "An toàn").
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.text,
    this.icon,
    this.background = AppColors.accentSoft,
    this.foreground = AppColors.accentText,
  });

  final String text;
  final IconData? icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: foreground),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hộp hỏi xác nhận dùng chung. Trả về true nếu người dùng đồng ý.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      title: Text(title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
      content: Text(message, style: const TextStyle(fontSize: 17, height: 1.45)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          style: ghostButtonStyle(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: danger ? AppColors.error : AppColors.accent,
            minimumSize: const Size(0, 52),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(
                fontFamily: kAppFont,
                fontSize: 18,
                fontWeight: FontWeight.w700),
          ),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Hiện thông báo nhỏ ở cuối màn hình.
void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
}
