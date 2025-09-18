import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../api.dart';
import '../account/page_register.dart';
import '../providers/app_configuration.dart';
import '../account/page_browse_history.dart';

class AccountPage extends StatelessWidget {
  final VoidCallback? onLogin;
  final ValueChanged<String>? onRegisterSuccess;

  const AccountPage({super.key, required this.onLogin, this.onRegisterSuccess});

  void _showSnackBarIfAllowed(BuildContext context, String message) {
    final appSettings = context.read<AppSettings>();
    if (!appSettings.notificationsEnabled) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage(BuildContext context, int userId, void Function(String) onAvatarChanged) async {
    final picker = ImagePicker();
    try {
      // 1) 选来源（相册/相机）
      final src = await _chooseImageSource(context);
      if (src == null) return;

      // 2) 选图
      final pickedFile = await picker.pickImage(source: src);
      if (pickedFile == null) return;

      // 3) 裁剪（用户拖拽/缩放，1:1）
      final cropped = await _cropToAvatar(pickedFile.path);
      if (cropped == null) return;

      // 4) 可选压缩（更省流量/更快）
      final compressedBytes = await FlutterImageCompress.compressWithFile(
        cropped.path,
        minWidth: 300, // 头像建议 ≥256
        minHeight: 300,
        quality: 70,
        format: CompressFormat.jpeg,
      );

      String base64Avatar; // 用于存储最终上传的 Base64 字符串

      if (compressedBytes == null) {
        final originalBytes = await File(cropped.path).readAsBytes(); // 读取原图的字节数据
        base64Avatar = base64Encode(originalBytes); // 使用原图的 Base64 编码
      } else {
        base64Avatar = base64Encode(compressedBytes); // 使用压缩后的图片的 Base64 编码
      }

      // 5) 上传
      final response = await http.post(
        Uri.parse(updateAvatarAPI), //
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'user_id': userId.toString(), 'avatar': base64Avatar},
      );

      if (response.statusCode == 200) {
        onAvatarChanged(base64Avatar); // 立刻更新 UI 头像
        _showSnackBarIfAllowed(context, '头像上传成功');
      } else {
        _showSnackBarIfAllowed(context, '头像上传失败：${response.statusCode}');
      }
    } catch (e) {
      _showSnackBarIfAllowed(context, '选择/裁剪失败：$e');
    }
  }

  Future<ImageSource?> _chooseImageSource(BuildContext context) async {
    return await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('从相册选择'), //
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('拍照'), //
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
  }

  Future<CroppedFile?> _cropToAvatar(String path) {
    return ImageCropper().cropImage(
      sourcePath: path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1), // 头像 1:1
      uiSettings: [
        AndroidUiSettings(
          //
          toolbarTitle: '裁剪头像',
          toolbarColor: Colors.blue,
          toolbarWidgetColor: Colors.white,
          hideBottomControls: false,
          lockAspectRatio: true,
          initAspectRatio: CropAspectRatioPreset.square,
        ),
        IOSUiSettings(
          //
          title: '裁剪头像',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
  }

  void _goRegister(BuildContext context) async {
    final result = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const RegisterPage()));

    if (result != null && result.isNotEmpty) {
      final Map<String, dynamic> data = jsonDecode(result);

      final int userId = data['userid'];
      final String? username = data['username'];
      final String? avatarBase64 = data['avatar'] ?? data['avatarBase64'];

      if (username == null || username.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('注册返回缺少用户名')));
        return;
      }

      final appSettings = context.read<AppSettings>();
      await appSettings.login(
        //
        userId: userId,
        username: username,
        avatarBase64: avatarBase64,
      );

      onRegisterSuccess?.call(result);
    }
  }

  void _goHistory(BuildContext context, int userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LawHistoryPage(
          userId: userId,
          onLawSelected: (lawName) {
            // 可以在这里跳转全文页面
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appSettings = context.watch<AppSettings>();
    final bool isLoggedIn = appSettings.isLoggedIn;
    final int? userId = appSettings.userId;
    final String? username = appSettings.username;
    final String? avatarBase64 = appSettings.avatarBase64;

    final avatarWidget = Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: CircleAvatar(
        radius: 32,
        backgroundImage: (avatarBase64 != null && avatarBase64.isNotEmpty) ? MemoryImage(base64Decode(avatarBase64)) : null,
        backgroundColor: (avatarBase64 == null || avatarBase64.isEmpty) ? Colors.blue.shade200 : null,
        child: (avatarBase64 == null || avatarBase64.isEmpty) ? const Icon(Icons.person, size: 50, color: Colors.white) : null,
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      if (isLoggedIn && userId != null) {
                        _pickImage(context, userId, (base64) => appSettings.updateAvatar(base64));
                      }
                    },
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        avatarWidget,
                        if (isLoggedIn)
                          const CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.blue,
                            child: Icon(Icons.edit, size: 16, color: Colors.white),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        //
                        isLoggedIn ? (username ?? '无用户名用户') : '立即登录',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      if (isLoggedIn && userId != null)
                        //
                        Text(
                          //
                          'ID: $userId',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (isLoggedIn && username != null)
                ListTile(
                  //
                  leading: const Icon(Icons.history),
                  title: const Text('浏览记录'),
                  onTap: () => _goHistory(context, 1),
                ),

              const SizedBox(height: 32),

              if (!isLoggedIn) ...[
                ElevatedButton(
                  onPressed: onLogin,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                  child: const Text('登录'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => _goRegister(context),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                  child: const Text('注册'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
