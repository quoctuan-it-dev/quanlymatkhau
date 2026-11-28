import 'package:flutter/material.dart';

import '../services/app_channel.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/form_parts.dart';

/// Màn hình 4: Chọn app để thêm (các app đang có trên điện thoại).
/// Bấm "Chọn ..." thì trả app đã chọn về màn hình trước.
class PickAppScreen extends StatefulWidget {
  const PickAppScreen({super.key});

  @override
  State<PickAppScreen> createState() => _PickAppScreenState();
}

class _PickAppScreenState extends State<PickAppScreen> {
  late final Future<List<InstalledApp>> _apps = AppChannel.getLaunchableApps();
  InstalledApp? _selected;

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(
              title: 'Chọn app',
              subtitle: 'Các app đang có trên điện thoại',
            ),
            const SizedBox(height: 20),
            Expanded(child: _buildGrid()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: PrimaryButton(
                label: selected == null
                    ? 'Chọn một app'
                    : 'Chọn ${selected.label}',
                onPressed: selected == null
                    ? null
                    : () => Navigator.of(context).pop(selected),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid() {
    return FutureBuilder<List<InstalledApp>>(
      future: _apps,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Không lấy được danh sách app.',
              style: TextStyle(fontSize: 18, color: AppColors.error),
            ),
          );
        }
        final apps = snapshot.data ?? [];
        if (apps.isEmpty) {
          return const Center(
            child: Text(
              'Không tìm thấy app nào.',
              style: TextStyle(fontSize: 18, color: AppColors.textSub),
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 6,
            mainAxisExtent: 146,
          ),
          itemCount: apps.length,
          itemBuilder: (context, index) {
            final app = apps[index];
            return _AppChoice(
              app: app,
              selected: app.packageName == _selected?.packageName,
              onTap: () => setState(() => _selected = app),
            );
          },
        );
      },
    );
  }
}

/// Một ô app trong lưới; app đang chọn có vòng viền xanh và dấu ✓.
class _AppChoice extends StatelessWidget {
  const _AppChoice({
    required this.app,
    required this.selected,
    required this.onTap,
  });

  final InstalledApp app;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: selected ? AppColors.accent : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: AppIcon(
                      packageName: app.packageName,
                      label: app.label,
                      size: 68,
                    ),
                  ),
                  if (selected)
                    Positioned(
                      top: -6,
                      right: -6,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.background, width: 3),
                        ),
                        child: const Icon(Icons.check_rounded,
                            size: 16, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  app.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.accentText : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
