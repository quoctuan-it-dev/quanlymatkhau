import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../security/vault.dart';
import '../theme.dart';
import '../widgets/passcode_pad.dart';
import 'home_screen.dart';

/// Màn hình 1: Tạo passcode (lần đầu) hoặc Nhập passcode (các lần sau).
class PasscodeScreen extends StatefulWidget {
  const PasscodeScreen({super.key, required this.isCreating});

  final bool isCreating;

  @override
  State<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends State<PasscodeScreen> {
  static const _length = 6;

  String _input = '';
  String? _firstEntry; // lần nhập đầu khi tạo passcode
  String? _message; // thông báo lỗi
  bool _busy = false;
  Duration _lockLeft = Duration.zero;
  Timer? _lockTimer;

  bool get _confirming => widget.isCreating && _firstEntry != null;
  bool get _locked => _lockLeft > Duration.zero;
  bool get _keypadEnabled => !_busy && !_locked;

  @override
  void initState() {
    super.initState();
    if (!widget.isCreating) _checkLock();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkLock() async {
    final left = await Vault.instance.lockRemaining();
    if (mounted) _startCountdown(left);
  }

  void _startCountdown(Duration left) {
    _lockTimer?.cancel();
    setState(() => _lockLeft = left);
    if (left <= Duration.zero) return;
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = _lockLeft - const Duration(seconds: 1);
      setState(() {
        _lockLeft = next > Duration.zero ? next : Duration.zero;
        if (!_locked) _message = null;
      });
      if (!_locked) timer.cancel();
    });
  }

  void _onDigit(String digit) {
    if (!_keypadEnabled || _input.length >= _length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _input += digit;
      _message = null;
    });
    if (_input.length == _length) _submit(_input);
  }

  void _onDelete() {
    if (!_keypadEnabled || _input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  Future<void> _submit(String code) async {
    if (widget.isCreating) {
      await _handleCreate(code);
    } else {
      await _handleUnlock(code);
    }
  }

  Future<void> _handleCreate(String code) async {
    if (_firstEntry == null) {
      if (isWeakPasscode(code)) {
        _showError('Passcode quá dễ đoán. Hãy chọn 6 số khác.');
        return;
      }
      setState(() {
        _firstEntry = code;
        _input = '';
      });
      return;
    }
    if (code != _firstEntry) {
      _firstEntry = null;
      _showError('Hai lần nhập không khớp. Hãy tạo lại từ đầu.');
      return;
    }
    setState(() => _busy = true);
    try {
      await Vault.instance.createPasscode(code);
      if (mounted) _goHome();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _firstEntry = null;
      });
      _showError('Không lưu được. Hãy thử lại.');
    }
  }

  Future<void> _handleUnlock(String code) async {
    setState(() => _busy = true);
    final result = await Vault.instance.unlock(code);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case UnlockSuccess():
        _goHome();
      case UnlockWrong(:final attemptsLeft):
        _showError('Sai passcode. Còn $attemptsLeft lần thử.');
      case UnlockLocked(:final remaining):
        _showError('Nhập sai nhiều lần, app tạm khóa.');
        _startCountdown(remaining);
    }
  }

  void _showError(String message) {
    HapticFeedback.heavyImpact();
    setState(() {
      _input = '';
      _message = message;
    });
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isCreating
        ? (_confirming ? 'Nhập lại passcode' : 'Tạo passcode')
        : 'Nhập passcode';
    final subtitle = widget.isCreating
        ? (_confirming ? 'Nhập lại 6 số vừa tạo' : 'Chọn 6 số bạn dễ nhớ')
        : 'Nhập 6 số để mở app';
    final bottomNote = widget.isCreating
        ? 'Quên passcode sẽ không lấy lại được.\nĐừng dùng ngày sinh.'
        : 'Nhập sai 5 lần sẽ bị khóa tạm 30 giây';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
          child: Column(
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: AppShadows.accent,
                ),
                child: const Icon(Icons.lock_outline_rounded,
                    color: Colors.white, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: AppColors.textSub),
              ),
              const SizedBox(height: 30),
              PasscodeDots(filled: _input.length, length: _length),
              SizedBox(height: 56, child: Center(child: _buildStatus())),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PasscodeKeypad(
                      enabled: _keypadEnabled,
                      onDigit: _onDigit,
                      onDelete: _onDelete,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                bottomNote,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15, color: AppColors.muted, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatus() {
    if (_busy) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(width: 12),
          Text('Đang kiểm tra...',
              style: TextStyle(fontSize: 17, color: AppColors.textSub)),
        ],
      );
    }
    final text = _locked ? 'Thử lại sau ${formatWait(_lockLeft)}' : _message;
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppColors.error,
      ),
    );
  }
}

/// "1 phút 5 giây" / "30 giây".
String formatWait(Duration d) {
  final minutes = d.inMinutes;
  final seconds = d.inSeconds % 60;
  return minutes > 0 ? '$minutes phút $seconds giây' : '$seconds giây';
}
