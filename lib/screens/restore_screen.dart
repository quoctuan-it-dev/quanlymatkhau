import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/account_store.dart';
import '../data/backup_service.dart';
import '../services/app_channel.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/form_parts.dart';

/// Màn hình 10: Khôi phục – chọn file → nhập mật khẩu sao lưu → xem trước → khôi phục.
/// Đóng với kết quả true nếu đã khôi phục.
class RestoreScreen extends StatefulWidget {
  const RestoreScreen({super.key});

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  final _password = TextEditingController();
  Uint8List? _file;
  OpenedBackup? _opened; // nội dung đã giải mã, chỉ giữ trong lúc màn hình mở
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.clear();
    _password.dispose();
    _opened = null;
    _file = null;
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() => _error = null);
    try {
      final bytes = await AppChannel.openFile();
      if (bytes == null || !mounted) return; // bấm hủy
      setState(() {
        _file = bytes;
        _opened = null;
        _password.clear();
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Không đọc được file này.');
    }
  }

  Future<void> _openFile() async {
    FocusScope.of(context).unfocus();
    final file = _file;
    if (file == null) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Hãy nhập mật khẩu sao lưu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final opened = await BackupService.openBackup(file, _password.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _opened = opened;
        _password.clear();
      });
    } on BackupWrongPassword {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Sai mật khẩu sao lưu.';
      });
    } on BackupInvalidFile {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _file = null;
        _error = 'File này không phải file sao lưu của app, hoặc đã bị hỏng.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Có lỗi khi mở file. Hãy thử lại.';
      });
    }
  }

  Future<void> _restore() async {
    final opened = _opened;
    if (opened == null) return;
    final current = AccountStore.instance.items.length;
    if (current > 0) {
      final ok = await confirmDialog(
        context,
        title: 'Thay thế dữ liệu hiện có?',
        message: 'Toàn bộ $current tài khoản đang có trong máy sẽ bị thay bằng '
            '${opened.entries.length} tài khoản trong file. Không thể hoàn tác.',
        confirmText: 'Thay thế',
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await AccountStore.instance.replaceAll(opened.entries);
      if (!mounted) return;
      showAppSnack(context, 'Đã khôi phục ${opened.entries.length} tài khoản.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Không khôi phục được. Hãy thử lại.';
      });
    }
  }

  String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final opened = _opened;
    final String subtitle;
    final Widget bottom;
    final List<Widget> body;
    if (opened != null) {
      subtitle = 'Mở file thành công. Kiểm tra trước khi khôi phục.';
      body = _buildPreview(opened);
      bottom = Column(
        children: [
          PrimaryButton(
            label: 'Khôi phục ${opened.entries.length} tài khoản',
            busyText: _busy ? 'Đang khôi phục...' : null,
            onPressed: opened.entries.isEmpty ? null : _restore,
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              style: ghostButtonStyle(),
              child: const Text('Hủy'),
            ),
          ),
        ],
      );
    } else if (_file != null) {
      subtitle = 'Nhập mật khẩu đã đặt lúc sao lưu.';
      body = _buildPassword();
      bottom = PrimaryButton(
        label: 'Mở file',
        busyText: _busy ? 'Đang giải mã...' : null,
        onPressed: _openFile,
      );
    } else {
      subtitle = 'Lấy lại tài khoản từ file sao lưu đã tạo trước đó.';
      body = _buildPick();
      bottom = PrimaryButton(
        label: 'Chọn file sao lưu',
        icon: Icons.folder_open_rounded,
        onPressed: _pickFile,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeader(title: 'Khôi phục', subtitle: subtitle),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...body,
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: bottom,
            ),
          ],
        ),
      ),
    );
  }

  /// Bước 1: chưa chọn file.
  List<Widget> _buildPick() {
    return const [
      NoteBox(
        'File sao lưu có đuôi .qlmk, ví dụ quanlymatkhau-20261128.qlmk. '
        'Thường nằm trong Google Drive hoặc thư mục Tải xuống.',
      ),
    ];
  }

  /// Bước 2: đã chọn file, nhập mật khẩu sao lưu.
  List<Widget> _buildPassword() {
    return [
      AppCard(
        padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.description_outlined,
                  color: AppColors.accentText),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Text(
                'Đã chọn file sao lưu',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(
              onPressed: _busy ? null : _pickFile,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentText,
                minimumSize: const Size(0, 48),
              ),
              child: const Text('Đổi file', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const FieldLabel('Mật khẩu sao lưu'),
      TextField(
        controller: _password,
        obscureText: _obscure,
        enabled: !_busy,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.done,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w500),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _openFile(),
        decoration: appInputDecoration(
          suffix: IconButton(
            tooltip: _obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
            iconSize: 26,
            color: AppColors.textSub,
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(_obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined),
          ),
        ),
      ),
    ];
  }

  /// Bước 3: xem trước nội dung file.
  List<Widget> _buildPreview(OpenedBackup opened) {
    final count = opened.entries.length;
    final current = AccountStore.instance.items.length;
    final names = opened.entries.map((e) => e.appName).join(', ');
    return [
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.description_outlined,
                  color: AppColors.accentText),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Sao lưu ngày ${_formatDate(opened.createdAt)}',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      AppCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$count tài khoản trong file',
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700)),
            if (count > 0) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final e in opened.entries.take(12))
                    AppIcon(
                        packageName: e.packageName,
                        label: e.appName,
                        size: 52),
                ],
              ),
              const SizedBox(height: 12),
              Text(names,
                  style: const TextStyle(
                      fontSize: 15.5, color: AppColors.textSub, height: 1.45)),
            ],
          ],
        ),
      ),
      if (current > 0) ...[
        const SizedBox(height: 14),
        NoteBox('Sẽ thay thế $current tài khoản đang có trong máy.',
            kind: NoteKind.warn),
      ],
    ];
  }
}
