import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/account.dart';
import '../data/account_store.dart';
import '../services/app_channel.dart';
import '../theme.dart';
import 'app_icon.dart';
import 'form_parts.dart';

/// Kết quả khi đóng cửa sổ sao chép.
enum CopySheetResult { edit, deleted }

/// Màn hình 3: Cửa sổ sao chép, trượt từ dưới lên.
Future<CopySheetResult?> showCopySheet(BuildContext context, Account account) {
  return showModalBottomSheet<CopySheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    barrierColor: const Color(0x8C0E1F3D),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (_) => _CopySheet(account: account),
  );
}

enum _Field { username, password, oldPassword }

enum _MenuAction { edit, showOld, delete }

class _CopySheet extends StatefulWidget {
  const _CopySheet({required this.account});

  final Account account;

  @override
  State<_CopySheet> createState() => _CopySheetState();
}

class _CopySheetState extends State<_CopySheet> {
  AccountSecret? _secret; // chỉ giữ trong lúc cửa sổ đang mở
  bool _installed = true;
  bool _loading = true;
  String? _error;
  bool _obscure = true;
  bool _showOld = false;
  _Field? _copied;

  Account get _account => widget.account;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _secret = null;
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final secret = await AccountStore.instance.readSecret(_account);
      final installed = await AppChannel.isInstalled(_account.packageName);
      _secret = secret;
      _installed = installed;
    } catch (_) {
      _error = 'Không đọc được dữ liệu của tài khoản này.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _copy(_Field field, String value) async {
    try {
      await AppChannel.copySecret(value);
    } catch (_) {
      return;
    }
    HapticFeedback.mediumImpact();
    if (mounted) setState(() => _copied = field);
  }

  Future<void> _openApp() async {
    final ok = await AppChannel.launchApp(_account.packageName);
    if (!ok && mounted) setState(() => _installed = false);
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Xóa tài khoản ${_account.appName}?',
      message: 'Tên đăng nhập và mật khẩu đã lưu sẽ bị xóa khỏi máy. '
          'Không thể hoàn tác.',
      confirmText: 'Xóa',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await AccountStore.instance.delete(_account);
      if (mounted) Navigator.of(context).pop(CopySheetResult.deleted);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không xóa được. Hãy thử lại.');
    }
  }

  void _onMenu(_MenuAction action) {
    switch (action) {
      case _MenuAction.edit:
        Navigator.of(context).pop(CopySheetResult.edit);
      case _MenuAction.showOld:
        setState(() => _showOld = true);
      case _MenuAction.delete:
        _delete();
    }
  }

  String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  /// Che bớt tên đăng nhập, chỉ để lộ 4 ký tự cuối.
  String _mask(String s) {
    if (s.length <= 4) return s;
    return '${'•' * min(6, s.length - 4)}${s.substring(s.length - 4)}';
  }

  String get _copiedName => switch (_copied) {
        _Field.username => 'tên đăng nhập',
        _Field.password => 'mật khẩu',
        _Field.oldPassword => 'mật khẩu cũ',
        null => '',
      };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const SizedBox(height: 20),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: AppColors.error),
              ),
            )
          else
            ..._buildBody(_secret!),
        ],
      ),
    );
  }

  /// Biểu tượng + tên app + ngày đổi mật khẩu + nút ⋯ (menu Sửa / Xóa).
  Widget _buildHeader() {
    return Row(
      children: [
        AppIcon(
          packageName: _account.packageName,
          label: _account.appName,
          size: 62,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _account.appName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Đổi mật khẩu lần cuối: ${_formatDate(_account.passwordChangedAt)}',
                style:
                    const TextStyle(fontSize: 14.5, color: AppColors.textSub),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _buildMenuButton(),
      ],
    );
  }

  Widget _buildMenuButton() {
    final hasOld = _secret?.previousPassword != null;
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Thêm lựa chọn',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      enabled: !_loading && _error == null,
      onSelected: _onMenu,
      itemBuilder: (_) => [
        _menuItem(_MenuAction.edit, Icons.edit_outlined, 'Sửa tài khoản',
            AppColors.accentSoft, AppColors.accentText, AppColors.text),
        if (hasOld)
          _menuItem(_MenuAction.showOld, Icons.history_rounded,
              'Xem mật khẩu cũ', AppColors.background, AppColors.textSub,
              AppColors.text),
        const PopupMenuDivider(),
        _menuItem(_MenuAction.delete, Icons.delete_outline_rounded,
            'Xóa tài khoản', AppColors.errorSoft, AppColors.error,
            AppColors.error),
      ],
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.more_horiz_rounded,
            size: 28, color: AppColors.textSub),
      ),
    );
  }

  PopupMenuItem<_MenuAction> _menuItem(_MenuAction value, IconData icon,
      String text, Color iconBg, Color iconFg, Color textColor) {
    return PopupMenuItem<_MenuAction>(
      value: value,
      height: 60,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 21, color: iconFg),
          ),
          const SizedBox(width: 14),
          Text(
            text,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBody(AccountSecret s) {
    return [
      if (s.username.isNotEmpty) ...[
        _fieldCard(
          label: 'Tên đăng nhập',
          value: _mask(s.username),
          field: _Field.username,
          copyValue: s.username,
        ),
        const SizedBox(height: 12),
      ],
      _fieldCard(
        label: 'Mật khẩu',
        value: _obscure ? '••••••••••' : s.password,
        field: _Field.password,
        copyValue: s.password,
        eye: IconButton(
          tooltip: _obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
          iconSize: 26,
          color: AppColors.textSub,
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
        ),
        spaced: _obscure,
      ),
      if (_showOld && s.previousPassword != null) ...[
        const SizedBox(height: 12),
        _buildOldBox(s.previousPassword!),
      ],
      const SizedBox(height: 20),
      if (!_installed) ...[
        const NoteBox(
          'Chưa cài app này trên điện thoại. '
          'Bạn vẫn sao chép được tên đăng nhập và mật khẩu.',
          kind: NoteKind.warn,
        ),
        const SizedBox(height: 14),
      ],
      PrimaryButton(
        label: _installed
            ? 'Mở ${_account.appName}'
            : 'Chưa cài ${_account.appName}',
        icon: _installed ? Icons.north_east_rounded : null,
        onPressed: _installed ? _openApp : null,
      ),
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _copied == null
            ? const SizedBox.shrink()
            : Padding(
                key: ValueKey(_copied),
                padding: const EdgeInsets.only(bottom: 10),
                child: Center(child: _copiedPill()),
              ),
      ),
      if (_installed)
        const Text.rich(
          TextSpan(
            text: 'Bấm Mở, rồi giữ ngón tay vào ô và chọn ',
            children: [
              TextSpan(
                text: 'Dán',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.text),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style:
              TextStyle(fontSize: 15.5, color: AppColors.textSub, height: 1.45),
        ),
    ];
  }

  /// Viên thông báo "Đã chép ... · tự xóa sau 15 phút".
  Widget _copiedPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Đã chép $_copiedName · tự xóa sau $kClipboardClearMinutes phút',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Một ô thông tin: nhãn phía trên, giá trị + (con mắt) + nút Chép.
  Widget _fieldCard({
    required String label,
    required String value,
    required _Field field,
    required String copyValue,
    Widget? eye,
    bool spaced = false,
    bool subtle = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(label, style: AppText.smallLabel),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 8, 10, 8),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: subtle ? 19 : 22,
                    fontWeight: FontWeight.w600,
                    letterSpacing: spaced ? 3 : 0.5,
                    color: subtle ? AppColors.textSub : AppColors.text,
                  ),
                ),
              ),
              if (eye != null) eye,
              const SizedBox(width: 4),
              _copyButton(field, copyValue),
            ],
          ),
        ),
      ],
    );
  }

  /// Nút Chép; sau khi bấm đổi thành nút xanh "✓ Đã chép".
  Widget _copyButton(_Field field, String value) {
    final copied = _copied == field;
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const textStyle = TextStyle(
        fontFamily: kAppFont, fontSize: 17, fontWeight: FontWeight.w700);
    const padding = EdgeInsets.symmetric(horizontal: 14);
    return SizedBox(
      height: 48,
      child: copied
          ? FilledButton.icon(
              onPressed: () => _copy(field, value),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: shape,
                textStyle: textStyle,
                padding: padding,
              ),
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text('Đã chép'),
            )
          : OutlinedButton.icon(
              onPressed: () => _copy(field, value),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.accentText,
                side: const BorderSide(color: AppColors.accent, width: 2),
                shape: shape,
                textStyle: textStyle,
                padding: padding,
              ),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Chép'),
            ),
    );
  }

  /// Ô "Mật khẩu cũ" (mở từ menu ⋯ → Xem mật khẩu cũ).
  Widget _buildOldBox(String old) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mật khẩu cũ (dùng trước ${_formatDate(_account.passwordChangedAt)})',
                  style: AppText.smallLabel,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _showOld = false),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accentText,
                  minimumSize: const Size(48, 40),
                ),
                child: const Text('Ẩn', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 8, 10, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    old,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSub,
                    ),
                  ),
                ),
                _copyButton(_Field.oldPassword, old),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Chỉ dùng khi vừa đổi mật khẩu mà app báo chưa đổi được.',
              style: TextStyle(
                  fontSize: 14.5, color: AppColors.textSub, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
