import 'dart:math';

import 'package:flutter/material.dart';

import '../data/account.dart';
import '../data/account_store.dart';
import '../services/app_channel.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/copy_sheet.dart';
import '../widgets/form_parts.dart';
import 'account_form_screen.dart';
import 'pick_app_screen.dart';
import 'settings_screen.dart';

/// Khung chính sau khi mở khóa: 2 thẻ "Tài khoản" và "Cài đặt"
/// với thanh điều hướng nổi ở dưới cùng.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0; // 0 = Tài khoản, 1 = Cài đặt
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await AccountStore.instance.load();
    } catch (_) {
      _error = 'Không đọc được dữ liệu đã lưu.';
    }
    if (mounted) setState(() => _loading = false);
  }

  /// Thêm app: chọn app → nhập tài khoản → lưu.
  Future<void> _addAccount() async {
    final app = await Navigator.of(context).push<InstalledApp>(
      MaterialPageRoute(builder: (_) => const PickAppScreen()),
    );
    if (app == null || !mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AccountFormScreen(
          appName: app.label,
          packageName: app.packageName,
        ),
      ),
    );
    if (saved == true && mounted) setState(() {});
  }

  /// Bấm vào một app: mở cửa sổ sao chép.
  Future<void> _openAccount(Account account) async {
    final result = await showCopySheet(context, account);
    if (!mounted) return;
    if (result == CopySheetResult.deleted) {
      setState(() {});
      showAppSnack(context, 'Đã xóa tài khoản ${account.appName}.');
      return;
    }
    if (result == CopySheetResult.edit) {
      final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => AccountFormScreen(
            appName: account.appName,
            packageName: account.packageName,
            account: account,
          ),
        ),
      );
      if (changed == true && mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _tab,
              children: [
                SafeArea(bottom: false, child: _buildAccounts()),
                SafeArea(
                  bottom: false,
                  child: SettingsScreen(
                    onDataChanged: () {
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 16),
              child: _BottomNav(
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccounts() {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
          sliver: SliverToBoxAdapter(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tài khoản', style: AppText.bigTitle),
                      SizedBox(height: 6),
                      Text('Bấm vào app để lấy mật khẩu',
                          style: AppText.subtitle),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Pill(
                    text: 'An toàn',
                    icon: Icons.verified_user_outlined,
                    background: AppColors.okSoft,
                    foreground: AppColors.ok,
                  ),
                ),
              ],
            ),
          ),
        ),
        ..._buildGrid(),
        const SliverToBoxAdapter(child: SizedBox(height: 130)),
      ],
    );
  }

  List<Widget> _buildGrid() {
    if (_loading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, color: AppColors.error),
            ),
          ),
        ),
      ];
    }
    final items = AccountStore.instance.items;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(14, 30, 14, 0),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 18,
            crossAxisSpacing: 8,
            mainAxisExtent: 140,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index == items.length) return _AddTile(onTap: _addAccount);
              final account = items[index];
              return _AccountTile(
                account: account,
                onTap: () => _openAccount(account),
              );
            },
            childCount: items.length + 1,
          ),
        ),
      ),
    ];
  }
}

/// Thanh điều hướng nổi: Tài khoản / Cài đặt.
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.raised,
      ),
      child: Row(
        children: [
          _item(0, Icons.grid_view_rounded, 'Tài khoản'),
          const SizedBox(width: 8),
          _item(1, Icons.settings_outlined, 'Cài đặt'),
        ],
      ),
    );
  }

  Widget _item(int i, IconData icon, String label) {
    final on = index == i;
    final color = on ? AppColors.accentText : AppColors.textSub;
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        child: Material(
          color: on ? AppColors.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => onChanged(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Một app đã lưu: biểu tượng thật có viền xanh phát sáng + tên app bên dưới
/// (nằm thẳng trên nền, giống màn hình Chọn app).
class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account, required this.onTap});

  final Account account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(21),
                boxShadow: const [
                  // viền sáng mảnh
                  BoxShadow(color: Color(0x8C6094FF), spreadRadius: 1.5),
                  // vòng sáng nhạt
                  BoxShadow(color: Color(0x142563EB), spreadRadius: 5),
                  // quầng sáng xanh
                  BoxShadow(color: Color(0x613B82F6), blurRadius: 20),
                ],
              ),
              child: AppIcon(
                packageName: account.packageName,
                label: account.appName,
                size: 70,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Text(
                account.appName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ô "Thêm app": ô vuông viền nét đứt màu xanh, có dấu +.
class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          children: [
            CustomPaint(
              foregroundPainter: _DashedBorderPainter(),
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: const Color(0xCCE9F0FF),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: const Icon(Icons.add_rounded,
                    size: 36, color: AppColors.accent),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Thêm app',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.accentText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(21),
    ).deflate(1.25);
    final stroke = Paint()
      ..color = const Color(0xFF9DB8F2)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = min(distance + 8, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), stroke);
        distance += 14;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
