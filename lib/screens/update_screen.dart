import 'package:flutter/material.dart';

import '../services/app_channel.dart';
import '../services/update_service.dart';
import '../theme.dart';
import '../widgets/form_parts.dart';
import 'backup_screen.dart';

enum _Stage { idle, checking, upToDate, available, downloading, error }

/// Màn hình 11: Cập nhật app – kiểm tra GitHub → tải → kiểm tra → cài đè.
class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  ({String name, int code})? _current;
  _Stage _stage = _Stage.idle;
  UpdateInfo? _info;
  double? _progress;
  int _lastPercent = -1;
  String? _error;

  bool get _busy =>
      _stage == _Stage.checking || _stage == _Stage.downloading;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final v = await AppChannel.getAppVersion();
      if (mounted) setState(() => _current = v);
    } catch (_) {}
  }

  /// Chỉ lúc này app mới kết nối Internet.
  Future<void> _check() async {
    setState(() {
      _stage = _Stage.checking;
      _error = null;
    });
    try {
      final info = await UpdateService.fetchLatest();
      final currentCode = _current?.code ?? 0;
      if (!mounted) return;
      setState(() {
        _info = info;
        _stage = info.versionCode > currentCode
            ? _Stage.available
            : _Stage.upToDate;
      });
    } on UpdateException catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.error;
        _error = e.message;
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    final info = _info;
    if (info == null) return;

    // Lần đầu: phải cho phép app này mở trình cài đặt.
    if (!await AppChannel.canInstallPackages()) {
      if (!mounted) return;
      final ok = await confirmDialog(
        context,
        title: 'Cần cho phép cài bản cập nhật',
        message: 'Ở màn hình tiếp theo, hãy bật "Cho phép từ nguồn này", '
            'rồi quay lại đây và bấm "Tải về và cài đặt" lần nữa.\n\n'
            'Chỉ cần làm một lần.',
        confirmText: 'Mở cài đặt',
      );
      if (ok) await AppChannel.openInstallPermissionSettings();
      return;
    }

    setState(() {
      _stage = _Stage.downloading;
      _progress = null;
      _lastPercent = -1;
      _error = null;
    });
    try {
      final path = await UpdateService.download(info, (p) {
        final percent = (p * 100).floor();
        if (percent != _lastPercent && mounted) {
          _lastPercent = percent;
          setState(() => _progress = p);
        }
      });
      if (!mounted) return;
      // Quay về trạng thái "có bản mới" để lỡ bấm hủy thì cài lại được.
      setState(() => _stage = _Stage.available);
      await AppChannel.installApk(path);
    } on UpdateException catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.error;
        _error = e.message;
      });
    }
  }

  Future<void> _openBackup() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const BackupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageHeader(title: 'Cập nhật app'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _versionCard(),
                          const SizedBox(height: 14),
                          ..._buildStage(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: _bottomButtons(),
            ),
          ],
        ),
      ),
    );
  }

  /// Thẻ "Đang dùng 1.0.2 → Bản mới 1.0.3".
  Widget _versionCard() {
    final info = _info;
    final hasNew = _stage == _Stage.available ||
        (_stage == _Stage.downloading && info != null);
    Widget column(String label, String value, Color color) => Expanded(
          child: Column(
            children: [
              Text(label, style: AppText.smallLabel),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: color,
                ),
              ),
            ],
          ),
        );
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 22),
      child: Row(
        children: [
          column('Đang dùng', _current?.name ?? '...',
              hasNew ? AppColors.textSub : AppColors.text),
          if (hasNew) ...[
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.muted, size: 30),
            column('Bản mới', info!.versionName, AppColors.accentText),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildStage() {
    switch (_stage) {
      case _Stage.idle:
      case _Stage.checking:
        return const [
          NoteBox('Chỉ lúc bấm "Kiểm tra bản mới" app mới kết nối Internet.'),
        ];
      case _Stage.upToDate:
        return const [
          NoteBox('Bạn đang dùng bản mới nhất.', kind: NoteKind.ok),
        ];
      case _Stage.available:
        final info = _info!;
        return [
          if (info.notes.isNotEmpty) ...[
            AppCard(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Có gì mới',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(info.notes,
                      style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textSub,
                          height: 1.5)),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          const NoteBox(
            'Mật khẩu đã lưu vẫn giữ nguyên sau khi cập nhật. '
            'Tải xong, Android sẽ hỏi "Cập nhật ứng dụng này?" → bấm Cập nhật.',
            kind: NoteKind.ok,
          ),
        ];
      case _Stage.downloading:
        final percent = _progress == null ? null : (_progress! * 100).round();
        return [
          AppCard(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Đang tải...',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                    Text(
                      percent == null ? '' : '$percent%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 12,
                    backgroundColor: AppColors.accentSoft,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Tự kiểm tra file an toàn trước khi cài',
                    style: TextStyle(fontSize: 14.5, color: AppColors.textSub)),
              ],
            ),
          ),
        ];
      case _Stage.error:
        return [
          NoteBox(_error ?? 'Có lỗi xảy ra.', kind: NoteKind.warn),
        ];
    }
  }

  Widget _bottomButtons() {
    final Widget primary = switch (_stage) {
      _Stage.idle => PrimaryButton(label: 'Kiểm tra bản mới', onPressed: _check),
      _Stage.checking =>
        PrimaryButton(label: '', busyText: 'Đang kiểm tra...', onPressed: null),
      _Stage.upToDate => PrimaryButton(label: 'Kiểm tra lại', onPressed: _check),
      _Stage.available => PrimaryButton(
          label: 'Tải về và cài đặt',
          icon: Icons.download_rounded,
          onPressed: _downloadAndInstall),
      _Stage.downloading =>
        PrimaryButton(label: '', busyText: 'Đang tải...', onPressed: null),
      _Stage.error => PrimaryButton(label: 'Thử lại', onPressed: _check),
    };
    return Column(
      children: [
        SizedBox(
          height: 58,
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _busy ? null : _openBackup,
            style: softButtonStyle(),
            icon: const Icon(Icons.cloud_upload_outlined, size: 24),
            label: const Text('Sao lưu trước'),
          ),
        ),
        const SizedBox(height: 10),
        primary,
      ],
    );
  }
}
