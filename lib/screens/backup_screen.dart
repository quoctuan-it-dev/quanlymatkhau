import 'package:flutter/material.dart';

import '../data/account_store.dart';
import '../data/backup_service.dart';
import '../services/app_channel.dart';
import '../theme.dart';
import '../widgets/form_parts.dart';

/// Màn hình 9: Sao lưu – tạo file sao lưu mã hóa.
/// (Bản 1.0.2: Khôi phục có mục riêng trong Cài đặt.)
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.clear();
    _confirm.clear();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String _fileName() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'quanlymatkhau-${now.year}${two(now.month)}${two(now.day)}.qlmk';
  }

  Future<void> _createBackup() async {
    FocusScope.of(context).unfocus();
    final password = _password.text;
    final count = AccountStore.instance.items.length;

    String? error;
    if (count == 0) {
      error = 'Chưa có tài khoản nào để sao lưu.';
    } else if (password.length < kMinBackupPasswordLength) {
      error = 'Mật khẩu sao lưu cần ít nhất $kMinBackupPasswordLength ký tự.';
    } else if (password != _confirm.text) {
      error = 'Hai lần nhập không khớp.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await BackupService.createBackup(password);
      final saved = await AppChannel.saveFile(_fileName(), bytes);
      if (!mounted) return;
      setState(() => _busy = false);
      if (saved) {
        _password.clear();
        _confirm.clear();
        await _showSavedDialog(count);
      } else {
        showAppSnack(context, 'Đã hủy, chưa lưu file sao lưu.');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Không tạo được file sao lưu. Hãy thử lại.';
      });
    }
  }

  Future<void> _showSavedDialog(int count) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        icon: const Icon(Icons.check_circle_rounded,
            color: AppColors.ok, size: 52),
        title: const Text('Đã sao lưu',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        content: Text(
          'Đã lưu $count tài khoản vào file.\n\n'
          'Nhớ cất mật khẩu sao lưu ở nơi an toàn. '
          'Quên mật khẩu thì không mở được file.',
          style: const TextStyle(fontSize: 17, height: 1.45),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: primaryButtonStyle(),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  Widget _passwordField(TextEditingController controller, bool isLast,
      {Widget? trailing}) {
    return TextField(
      controller: controller,
      obscureText: _obscure,
      enabled: !_busy,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w500),
      onChanged: (_) => setState(() => _error = null),
      onSubmitted: isLast ? (_) => _createBackup() : null,
      decoration: appInputDecoration(
        suffix: trailing ??
            IconButton(
              tooltip: _obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
              iconSize: 26,
              color: AppColors.textSub,
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = AccountStore.instance.items.length;
    final strength = _Strength.of(_password.text);
    final matches =
        _confirm.text.isNotEmpty && _confirm.text == _password.text;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeader(
                      title: 'Sao lưu',
                      subtitle:
                          'Xuất $count tài khoản ra một file đã mã hóa. '
                          'Bạn tự chọn nơi lưu, ví dụ Google Drive.',
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const FieldLabel('Mật khẩu sao lưu'),
                          _passwordField(_password, false),
                          const SizedBox(height: 12),
                          _StrengthBar(strength: strength),
                          const SizedBox(height: 22),
                          const FieldLabel('Nhập lại'),
                          _passwordField(
                            _confirm,
                            true,
                            trailing: matches
                                ? const Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(Icons.check_rounded,
                                        color: AppColors.ok, size: 28),
                                  )
                                : null,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          const NoteBox(
                            'Quên mật khẩu sao lưu thì không mở được file. '
                            'Hãy ghi ra giấy và cất riêng, tách khỏi điện thoại.',
                            kind: NoteKind.warn,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: PrimaryButton(
                label: 'Tạo file sao lưu',
                busyText: _busy ? 'Đang mã hóa...' : null,
                onPressed: _createBackup,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Đánh giá sơ bộ độ mạnh mật khẩu sao lưu (chỉ để gợi ý, tính ngay trên máy).
class _Strength {
  const _Strength(this.bars, this.label, this.color);

  final int bars; // 0–4 vạch
  final String label;
  final Color color;

  static _Strength of(String p) {
    if (p.isEmpty) {
      return const _Strength(0, 'Ít nhất 10 ký tự, nên là một câu dài',
          AppColors.textSub);
    }
    if (p.length < kMinBackupPasswordLength) {
      return _Strength(1, 'Quá ngắn · ${p.length}/$kMinBackupPasswordLength ký tự',
          AppColors.error);
    }
    var kinds = 0;
    if (RegExp(r'[a-z]').hasMatch(p)) kinds++;
    if (RegExp(r'[A-Z]').hasMatch(p)) kinds++;
    if (RegExp(r'[0-9]').hasMatch(p)) kinds++;
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(p)) kinds++;
    var score = 1;
    if (p.length >= 14) score++;
    if (p.length >= 20 || kinds >= 3) score++;
    return switch (score) {
      1 => _Strength(2, 'Tạm được · ${p.length} ký tự', AppColors.warnText),
      2 => _Strength(3, 'Khá mạnh · ${p.length} ký tự', AppColors.ok),
      _ => _Strength(4, 'Rất mạnh · ${p.length} ký tự', AppColors.ok),
    };
  }
}

class _StrengthBar extends StatelessWidget {
  const _StrengthBar({required this.strength});

  final _Strength strength;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i < strength.bars
                          ? strength.color
                          : const Color(0xFFD7DEE8),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            strength.label,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: strength.color,
            ),
          ),
        ],
      ),
    );
  }
}
