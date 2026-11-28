import 'package:flutter/material.dart';

import '../data/account.dart';
import '../data/account_store.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/form_parts.dart';

/// Màn hình 6: Nhập tài khoản (thêm mới) hoặc Sửa tài khoản.
/// Đóng màn hình với kết quả true nếu đã lưu.
/// (Bản 1.0.2: nút Xóa chuyển sang menu ⋯ trong cửa sổ sao chép.)
class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({
    super.key,
    required this.appName,
    required this.packageName,
    this.account,
  });

  final String appName;
  final String packageName;
  final Account? account; // có giá trị = đang sửa

  bool get isEditing => account != null;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _saving = false;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _loading = true;
      _loadSecret();
    }
  }

  @override
  void dispose() {
    _username.clear();
    _password.clear();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _loadSecret() async {
    try {
      final secret = await AccountStore.instance.readSecret(widget.account!);
      _username.text = secret.username;
      _password.text = secret.password;
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Không đọc được dữ liệu của tài khoản này.');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_saving || _loading) return;
    final password = _password.text;
    if (password.isEmpty) {
      setState(() => _passwordError = 'Hãy nhập mật khẩu');
      return;
    }
    final username = _username.text.trim();
    setState(() => _saving = true);
    try {
      final store = AccountStore.instance;
      if (widget.isEditing) {
        await store.update(widget.account!,
            username: username, password: password);
      } else {
        await store.add(
          appName: widget.appName,
          packageName: widget.packageName,
          username: username,
          password: password,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, 'Không lưu được. Hãy thử lại.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SquareIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        tooltip: 'Quay lại',
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        AppIcon(
                          packageName: widget.packageName,
                          label: widget.appName,
                          size: 66,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.isEditing
                                    ? 'Sửa tài khoản cho'
                                    : 'Thêm tài khoản cho',
                                style: const TextStyle(
                                    fontSize: 16, color: AppColors.textSub),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.appName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    if (_loading)
                      const Center(child: CircularProgressIndicator())
                    else
                      ..._buildFields(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                children: [
                  PrimaryButton(
                    label: 'Lưu',
                    busyText: _saving ? 'Đang lưu...' : null,
                    onPressed: _loading ? null : _save,
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: ghostButtonStyle(),
                      child: const Text('Hủy'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFields() {
    return [
      const FieldLabel('Tên đăng nhập'),
      TextField(
        controller: _username,
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w500),
        decoration: appInputDecoration(hint: 'Ví dụ: số điện thoại, email'),
        textInputAction: TextInputAction.next,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
      ),
      const SizedBox(height: 22),
      const FieldLabel('Mật khẩu'),
      TextField(
        controller: _password,
        obscureText: _obscure,
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w500),
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.done,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        onChanged: (_) {
          if (_passwordError != null) setState(() => _passwordError = null);
        },
        onSubmitted: (_) => _save(),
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
        ).copyWith(
          errorText: _passwordError,
          errorStyle: const TextStyle(fontSize: 16),
        ),
      ),
      const SizedBox(height: 18),
      const NoteBox('Có app chỉ cần mật khẩu, tên đăng nhập có thể để trống.'),
    ];
  }
}
