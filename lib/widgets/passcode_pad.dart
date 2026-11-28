import 'package:flutter/material.dart';

import '../theme.dart';

/// 6 chấm tròn: chấm đặc là đã nhập, chấm viền là chưa.
class PasscodeDots extends StatelessWidget {
  const PasscodeDots({super.key, required this.filled, this.length = 6});

  final int filled;
  final int length;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Đã nhập $filled trên $length số',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(length, (i) {
          final isFilled = i < filled;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 16,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled ? AppColors.accent : Colors.transparent,
              border: Border.all(
                color: isFilled ? AppColors.accent : AppColors.dotEmpty,
                width: 2,
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Bàn phím số do app tự vẽ: phím vuông bo tròn, 1–9, hàng cuối: trống, 0, xóa.
class PasscodeKeypad extends StatelessWidget {
  const PasscodeKeypad({
    super.key,
    required this.enabled,
    required this.onDigit,
    required this.onDelete,
  });

  final bool enabled;
  final void Function(String digit) onDigit;
  final VoidCallback onDelete;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['', '0', 'del'],
  ];
  static const double _w = 96;
  static const double _h = 76;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final key in row)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    child: _buildKey(key),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildKey(String key) {
    if (key.isEmpty) return const SizedBox(width: _w, height: _h);

    if (key == 'del') {
      return SizedBox(
        width: _w,
        height: _h,
        child: IconButton(
          tooltip: 'Xóa số vừa nhập',
          onPressed: enabled ? onDelete : null,
          icon: const Icon(Icons.backspace_outlined, size: 32),
          color: AppColors.text,
        ),
      );
    }

    final radius = BorderRadius.circular(24);
    return Container(
      width: _w,
      height: _h,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? () => onDigit(key) : null,
          child: Center(
            child: Text(
              key,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w600,
                color: enabled ? AppColors.text : AppColors.dotEmpty,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
