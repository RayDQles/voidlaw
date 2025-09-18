import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../account/page_notification_settings.dart';
import '../providers/app_settings.dart';
import '../providers/favorite_provider.dart';

class SettingsDrawer extends StatelessWidget {
  const SettingsDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AppSettings>().isLoggedIn;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            AppBar(automaticallyImplyLeading: false),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  ListTile(
                    leading: const Icon(Icons.notifications),
                    title: const Text('通知设置'),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NotificationSettingsPage()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock),
                    title: const Text('隐私与安全'),
                    onTap: () {
                      final appSettings = context.read<AppSettings>();
                      if (appSettings.notificationsEnabled) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('隐私与安全开发中')));
                      }
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (isLoggedIn)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.logout),
                    label: const Text('退出登录'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(context: context, builder: (context) => const ConfirmLogoutDialog());
                      if (confirmed == true) {
                        final appSettings = context.read<AppSettings>();
                        await appSettings.logout();
                        context.read<FavoriteManager>().clearFavorites();
                        if (context.mounted) {
                          if (appSettings.notificationsEnabled) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已退出登录')));
                          }
                          Navigator.of(context).pop();
                        }
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ConfirmLogoutDialog extends StatelessWidget {
  const ConfirmLogoutDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('确认退出登录？'),
      content: const Text('退出后将清除当前账号信息。'),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('取消')),
        TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('确定')),
      ],
    );
  }
}
