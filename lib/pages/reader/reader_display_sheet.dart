import 'package:flutter/material.dart';

import '../../services/reader/reader_display.dart';
import '../../theme/tokens.dart';

/// Mở bảng cài đặt hiển thị trình đọc: màu nền canvas, kiểu khớp ảnh và
/// khoảng cách giữa các trang. Kéo/đổi là dải đọc đổi theo ngay (sống) qua
/// [onChanged] — không cần nút "Áp dụng".
Future<void> showReaderDisplay(BuildContext context) {
  // Toàn bộ sheet đọc trực tiếp từ store nên nó tự cập nhật khi dải đọc đổi —
  // chỉ cần bắn sự kiện "đã đóng" để trình đọc xoá lớp phủ live-preview.
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _ReaderDisplaySheet(),
  );
}

class _ReaderDisplaySheet extends StatelessWidget {
  const _ReaderDisplaySheet();

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.72),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 28 + media.viewPadding.bottom),
        child: ValueListenableBuilder<ReaderDisplay>(
          valueListenable: ReaderDisplayStore.instance.display,
          builder: (context, display, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel('Màu nền'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: AppSpace.tight,
                  runSpacing: AppSpace.tight,
                  children: [
                    for (final bg in kReaderBackgrounds)
                      _BackgroundSwatch(
                        background: bg,
                        selected: bg.id == display.backgroundId,
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                const _SectionLabel('Hiển thị ảnh'),
                const SizedBox(height: 4),
                _FitToggle(fit: display.fit),
                const SizedBox(height: 18),
                const _SectionLabel('Chế độ đọc'),
                const SizedBox(height: 4),
                _ModeToggle(mode: display.mode),
                const SizedBox(height: 18),
                const _SectionLabel('Khoảng cách trang'),
                const SizedBox(height: 4),
                _GapSlider(gap: display.gap),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

/// Một ô màu nền trong bảng. Chạm là áp sống ngay (dải đọc đổi theo), dấu
/// chọn là tick khi đang được dùng.
class _BackgroundSwatch extends StatelessWidget {
  final ReaderBackground background;
  final bool selected;

  const _BackgroundSwatch({required this.background, required this.selected});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppControl.radius),
      onTap: () => ReaderDisplayStore.instance.set(
        ReaderDisplayStore.instance.display.value.copyWith(
          backgroundId: background.id,
        ),
      ),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: background.color,
          borderRadius: BorderRadius.circular(AppControl.radius),
          border: Border.all(
            color: selected ? context.palette.accentOnSurface : Colors.grey,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: selected
            ? Icon(
                Icons.check_rounded,
                size: 20,
                // Tick phải đọc được trên cả nền tối lẫn sáng.
                color: background.color.computeLuminance() > 0.5
                    ? Colors.black87
                    : Colors.white,
              )
            : null,
      ),
    );
  }
}

/// Hai chế độ khớp ảnh dạng chọn, hiện mô tả ngắn cho từng lựa chọn.
class _FitToggle extends StatelessWidget {
  final ReaderFit fit;
  const _FitToggle({required this.fit});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.tight,
      runSpacing: AppSpace.tight,
      children: [
        _FitChoice(
          label: 'Theo chiều ngang',
          detail: 'Kín ngang, cao theo ảnh',
          icon: Icons.swap_vert_rounded,
          selected: fit == ReaderFit.width,
        ),
        _FitChoice(
          label: 'Khớp màn hình',
          detail: 'Thu cả trang vào tầm nhìn',
          icon: Icons.crop_free_rounded,
          selected: fit == ReaderFit.screen,
        ),
      ],
    );
  }
}

/// Chọn cách trình bày trang: dải dọc liên tục hay lật trang RTL kiểu sách.
class _ModeToggle extends StatelessWidget {
  final ReaderMode mode;
  const _ModeToggle({required this.mode});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.tight,
      runSpacing: AppSpace.tight,
      children: [
        _ModeChoice(
          label: 'Dải dọc',
          detail: 'Cuộn một mạch hết chương',
          icon: Icons.view_day_rounded,
          selected: mode == ReaderMode.vertical,
        ),
        _ModeChoice(
          label: 'Lật trang',
          detail: 'Đọc phải → trái từng trang',
          icon: Icons.menu_book_rounded,
          selected: mode == ReaderMode.paged,
        ),
      ],
    );
  }
}

class _ModeChoice extends StatelessWidget {
  final String label;
  final String detail;
  final IconData icon;
  final bool selected;

  const _ModeChoice({
    required this.label,
    required this.detail,
    required this.icon,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(AppControl.radius),
      onTap: () => ReaderDisplayStore.instance.set(
        ReaderDisplayStore.instance.display.value.copyWith(
          mode: selected ? ReaderMode.vertical : ReaderMode.paged,
        ),
      ),
      child: Container(
        width: 170,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.normal,
          vertical: AppSpace.normal,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppControl.radius),
          border: Border.all(
            color: selected ? p.accentOnSurface : Colors.grey,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? p.accentOnSurface : null),
            const SizedBox(width: AppSpace.tight),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(detail, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FitChoice extends StatelessWidget {
  final String label;
  final String detail;
  final IconData icon;
  final bool selected;

  const _FitChoice({
    required this.label,
    required this.detail,
    required this.icon,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(AppControl.radius),
      onTap: () => ReaderDisplayStore.instance.set(
        ReaderDisplayStore.instance.display.value.copyWith(
          fit: selected ? ReaderFit.width : ReaderFit.screen,
        ),
      ),
      child: Container(
        width: 170,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.normal,
          vertical: AppSpace.normal,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppControl.radius),
          border: Border.all(
            color: selected ? p.accentOnSurface : Colors.grey,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? p.accentOnSurface : null),
            const SizedBox(width: AppSpace.tight),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(detail, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slider khoảng cách giữa các trang (0 = dính liền, tối đa tách hẳn một dải
/// đệm). Giá trị sống: kéo là dải đọc đổi ngay.
class _GapSlider extends StatelessWidget {
  final double gap;
  const _GapSlider({required this.gap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 34, child: Icon(Icons.brightness_1, size: 18)),
        Expanded(
          child: Slider(
            value: gap.clamp(0, ReaderDisplay.maxGap),
            min: 0,
            max: ReaderDisplay.maxGap,
            divisions: (ReaderDisplay.maxGap / 4).round(),
            label: gap.round().toString(),
            onChanged: (v) => ReaderDisplayStore.instance.set(
              ReaderDisplayStore.instance.display.value.copyWith(gap: v),
            ),
          ),
        ),
        const SizedBox(width: 34, child: Icon(Icons.grain, size: 20)),
      ],
    );
  }
}
