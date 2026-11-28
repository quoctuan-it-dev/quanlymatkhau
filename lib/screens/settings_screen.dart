import 'package:flutter/material.dart';

import '../services/app_channel.dart';
import '../theme.dart';
import '../widgets/form_parts.dart';
import 'backup_screen.dart';
import 'change_passcode_screen.dart';
import 'restore_screen.dart';
import 'update_screen.dart';

/// Màn hình 7: Cài đặt – Đổi passcode, Sao lưu, Khôi phục, Cập nhật app,
/// và số phiên bản đang dùng.
/// (Không tự lên mạng để kiểm tra bản mới: chỉ khi bấm "Cập nhật app".)
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.onDataChanged});

  /// Gọi khi danh sách tài khoản thay đổi (sau khi khôi phục).
  final VoidCallback onDataChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '...';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final v = await AppChannel.getAppVersion();
      if (mounted) setState(() => _version = v.name);
    } catch (_) {}
  }

  Future<void> _open(Widget screen) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => screen),
    );
    if (changed == true) widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 130),
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Text('Cài đặt', style: AppText.bigTitle),
        ),
        const _Section('Bảo mật'),
        AppCard(
          child: Column(
            children: [
              _SettingsRow(
                icon: Icons.key_rounded,
                iconBg: AppColors.accentSoft,
                iconFg: AppColors.accentText,
                title: 'Đổi passcode',
                subtitle: 'Đổi 6 số mở app',
                onTap: () => _open(const ChangePasscodeScreen()),
              ),
            ],
          ),
        ),
        const _Section('Dữ liệu'),
        AppCard(
          child: Column(
            children: [
              _SettingsRow(
                icon: Icons.cloud_upload_outlined,
                iconBg: const Color(0xFFE6F4FA),
                iconFg: const Color(0xFF0E7490),
                title: 'Sao lưu',
                subtitle: 'Xuất file mã hóa, ví dụ lên Drive',
                onTap: () => _open(const BackupScreen()),
              ),
              const Divider(height: 1, color: AppColors.border),
              _SettingsRow(
                icon: Icons.restore_rounded,
                iconBg: const Color(0xFFF1ECFF),
                iconFg: const Color(0xFF5B3FD1),
                title: 'Khôi phục',
                subtitle: 'Lấy lại tài khoản từ file sao lưu',
                onTap: () => _open(const RestoreScreen()),
              ),
            ],
          ),
        ),
        const _Section('Ứng dụng'),
        AppCard(
          child: Column(
            children: [
              _SettingsRow(
                icon: Icons.system_update_alt_rounded,
                iconBg: AppColors.okSoft,
                iconFg: AppColors.ok,
                title: 'Cập nhật app',
                subtitle: 'Kiểm tra bản mới trên mạng',
                onTap: () => _open(const UpdateScreen()),
              ),
              const Divider(height: 1, color: AppColors.border),
              _SettingsRow(
                icon: Icons.info_outline_rounded,
                iconBg: AppColors.background,
                iconFg: AppColors.textSub,
                title: 'Phiên bản',
                subtitle: 'Quản lý mật khẩu',
                trailing: Text(
                  _version,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 24, 6, 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

/// Một dòng trong Cài đặt: biểu tượng màu, tiêu đề, dòng phụ, mũi tên.
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconFg, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(subtitle,
                          style: const TextStyle(
                              fontSize: 14.5, color: AppColors.textSub)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                trailing ??
                    (onTap != null
                        ? const Icon(Icons.chevron_right_rounded,
                            color: AppColors.muted, size: 28)
                        : const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
