import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Khối cuối dải đọc: cuộn hết chương là thấy ngay lối sang chương sau, khỏi
/// phải mò lại thanh điều khiển.
class ReaderChapterEnd extends StatelessWidget {
  final String chapterLabel;
  final VoidCallback? onNext;

  const ReaderChapterEnd({
    super.key,
    required this.chapterLabel,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final next = onNext;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.section,
        AppSpace.page,
        // Chừa chỗ cho thanh điều khiển dưới, không thì nó đè lên nút.
        AppSpace.page * 3,
      ),
      child: Column(
        children: [
          Text(
            'Hết $chapterLabel',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: AppSpace.loose),
          if (next == null)
            const Text(
              'Đây là chương mới nhất.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 13),
            )
          else
            FilledButton.icon(
              onPressed: next,
              icon: const Icon(Icons.skip_next),
              label: const Text('Chương sau'),
            ),
        ],
      ),
    );
  }
}
