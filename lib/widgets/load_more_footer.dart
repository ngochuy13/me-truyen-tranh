import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Footer khi cuộn tải thêm: loading / đã hết.
class LoadMoreFooter extends StatelessWidget {
  final bool loading;

  const LoadMoreFooter({super.key, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.loose),
      child: Center(
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Text(
                'Đã hết',
                style: TextStyle(color: p.textFaint, fontSize: 13),
              ),
      ),
    );
  }
}
