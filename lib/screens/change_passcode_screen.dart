import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../security/vault.dart';
import '../theme.dart';
import '../widgets/form_parts.dart';
import '../widgets/passcode_pad.dart';
import 'passcode_screen.dart' show formatWait;

/// Màn hình 8: Đổi passcode – 3 bước:
/// 1. nhập passcode hiện tại (tính vào số lần sai như lúc mở app),
/// 2. nhập passcode mới, 3. nhập lại passcode mới.
class ChangePasscodeScreen extends StatefulWidget {
  const ChangePasscodeScreen({super.key});

  @override
  State<ChangePasscodeScreen> createState() => _ChangePasscodeScreenState();
}

class _ChangePasscodeScreenState extends State<ChangePasscodeScreen> {
  static const _length = 6;

  int _step = 0; // 0 = passcode hiện tại, 1 = mới, 2 = nhập lại
  String _input = '';
  String? _newCode;
  String? _message;
  bool _busy = false;
  Duration _lockLeft = Duration.zero;
  Timer? _lockTimer;

  bool get _locked => _lockLeft > Duration.zero;
  bool get _enabled => !_busy && !_locked;

  @override
  void initState() {
    super.initState();
    _checkLock();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _newCode = null;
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
    if (!_enabled || _input.length >= _length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _input += digit;
      _message = null;
    });
    if (_input.length == _length) _submit(_input);
  }

  void _onDelete() {
    if (!_enabled || _input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  Future<void> _submit(String code) async {
    switch (_step) {
      case 0:
        await _checkCurrent(code);
      case 1:
        if (isWeakPasscode(code)) {
          _error('Passcode quá dễ đoán. Hãy chọn 6 số khác.');
          return;
        }
        setState(() {
          _newCode = code;
          _input = '';
          _step = 2;
        });
      default:
        if (code != _newCode) {
          setState(() {
            _newCode = null;
            _step = 1;
          });
          _error('Hai lần nhập không khớp. Hãy nhập passcode mới lại.');
          return;
        }
        await _save(code);
    }
  }

  Future<void> _checkCurrent(String code) async {
    setState(() => _busy = true);
    final result = await Vault.instance.unlock(code);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case UnlockSuccess():
        setState(() {
          _input = '';
          _step = 1;
        });
      case UnlockWrong(:final attemptsLeft):
        _error('Sai passcode. Còn $attemptsLeft lần thử.');
      case UnlockLocked(:final remaining):
        _error('Nhập sai nhiều lần, tạm khóa.');
        _startCountdown(remaining);
    }
  }

  Future<void> _save(String code) async {
    setState(() => _busy = true);
    try {
      await Vault.instance.changePasscode(code);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          icon: const Icon(Icons.check_circle_rounded,
              color: AppColors.ok, size: 52),
          title: const Text('Đã đổi passcode',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          content: const Text(
            'Lần sau mở app, hãy dùng passcode mới.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, height: 1.45),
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
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _newCode = null;
        _step = 1;
      });
      _error('Không lưu được. Passcode cũ vẫn dùng được. Hãy thử lại.');
    }
  }

  void _error(String message) {
    HapticFeedback.heavyImpact();
    setState(() {
      _input = '';
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Passcode hiện tại', 'Passcode mới', 'Nhập lại passcode mới'];
    const subtitles = [
      'Nhập 6 số bạn đang dùng.\nSau đó đặt passcode mới 2 lần.',
      'Chọn 6 số mới bạn dễ nhớ.\nĐừng dùng ngày sinh.',
      'Nhập lại 6 số vừa chọn.',
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            children: [
              Row(
                children: [
                  SquareIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    tooltip: 'Quay lại',
                    onPressed:
                        _busy ? null : () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 3; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 34,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i <= _step
                                  ? AppColors.accent
                                  : const Color(0xFFCBD5E3),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 52),
                ],
              ),
              const SizedBox(height: 28),
              Pill(text: 'Bước ${_step + 1} / 3'),
              const SizedBox(height: 14),
              Text(
                titles[_step],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitles[_step],
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 17, color: AppColors.textSub, height: 1.45),
              ),
              const SizedBox(height: 26),
              PasscodeDots(filled: _input.length, length: _length),
              SizedBox(height: 56, child: Center(child: _buildStatus())),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PasscodeKeypad(
                      enabled: _enabled,
                      onDigit: _onDigit,
                      onDelete: _onDelete,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatus() {
    if (_busy) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(width: 12),
          Text(_step == 2 ? 'Đang lưu...' : 'Đang kiểm tra...',
              style: const TextStyle(fontSize: 17, color: AppColors.textSub)),
        ],
      );
    }
    final text = _locked ? 'Thử lại sau ${formatWait(_lockLeft)}' : _message;
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 16.5,
        fontWeight: FontWeight.w600,
        color: AppColors.error,
      ),
    );
  }
}
