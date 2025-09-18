import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_settings.dart';

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appSettings = context.watch<AppSettings>();

    return Scaffold(
      appBar: AppBar(title: const Text('通知设置')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('启用通知'),
            subtitle: const Text('控制是否接收应用内通知或提示'),
            value: appSettings.notificationsEnabled,
            onChanged: (value) async {
              await context.read<AppSettings>().setNotificationsEnabled(value);
            },
          ),
          SwitchListTile(
            title: const Text('收藏更新提醒'),
            subtitle: const Text('在收藏或取消收藏时显示提示'),
            value: appSettings.favoriteUpdatesEnabled,
            onChanged: appSettings.notificationsEnabled
                ? (value) async {
                    await context.read<AppSettings>().setFavoriteUpdatesEnabled(value);
                  }
                : null,
          ),
          if (!appSettings.notificationsEnabled)
            const ListTile(
              title: Text('所有通知已关闭'),
              subtitle: Text('重新启用通知后可管理单项提醒'),
            ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('说明'),
            subtitle: Text('关闭通知后，收藏提醒和部分应用提示将不再显示。'),
          ),
        ],
      ),
    );
  }
}
