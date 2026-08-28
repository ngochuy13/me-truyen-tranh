import 'package:flutter/material.dart';

import '../../services/download/auto_download.dart';

/// Cài đặt tải xuống: bật "Tự tải chương khi đọc" (chỉ WiFi, tự tải tiếp khi
/// có WiFi lại) + trạng thái mạng hiện tại.
class DownloadSettingsSection extends StatelessWidget {
  const DownloadSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AutoDownloadService.instance.enabled,
      builder: (context, enabled, _) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: const Icon(Icons.download_outlined),
        value: enabled,
        onChanged: (v) => AutoDownloadService.instance.setEnabled(v),
        title: const Text('Tự tải chương khi đọc'),
        subtitle: ValueListenableBuilder<bool>(
          valueListenable: AutoDownloadService.instance.wifiAllowed,
          builder: (context, wifi, _) => Text(
            enabled
                ? wifi
                      ? 'Chỉ tải khi có WiFi · đã tải đọc được cả khi offline'
                      : 'Không có WiFi — sẽ tự tải tiếp khi có WiFi'
                : 'Tắt — chương chỉ tải khi bấm nút tải',
          ),
        ),
      ),
    );
  }
}
