import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../api.dart';
import '../providers/app_settings.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool isLoading = false;

  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  void _showSnackBarIfAllowed(String message) {
    final appSettings = context.read<AppSettings>();
    if (!appSettings.notificationsEnabled) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _selectedImage = File(picked.path);
      });
    }
  }

  Future<void> _register() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      _showSnackBarIfAllowed('请输入用户名和密码');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      String? avatarBase64;
      if (_selectedImage != null) {
        // ✅ 压缩图片
        final compressedBytes = await FlutterImageCompress.compressWithFile(
          _selectedImage!.absolute.path,
          minWidth: 300,
          minHeight: 300,
          quality: 50, // 压缩质量（可调）
          format: CompressFormat.jpeg,
        );
        if (compressedBytes != null) {
          avatarBase64 = base64Encode(compressedBytes);
        }
      }

      final response = await http.post(Uri.parse(registerAPI), headers: {'Content-Type': 'application/x-www-form-urlencoded'}, body: {'username': username, 'password': password, if (avatarBase64 != null) 'avatar': avatarBase64});
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        _showSnackBarIfAllowed('注册成功');

        final result = jsonEncode({
          //
          'userid': data['userid'],
          'username': username,
          'avatar': avatarBase64 ?? '',
        });

        if (mounted) {
          Navigator.pop(context, result);
        }
      } else {
        final data = jsonDecode(response.body);
        _showSnackBarIfAllowed('注册失败：${data['detail'] ?? '未知错误'}');
      }
    } catch (e) {
      _showSnackBarIfAllowed('网络异常：$e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('注册新账号'),
        centerTitle: true, // 强制居中标题
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            if (_selectedImage != null)
              CircleAvatar(
                radius: 40,
                backgroundImage: FileImage(_selectedImage!), //显示用户已经选好的头像
              )
            else
              const CircleAvatar(
                radius: 40,
                child: Icon(Icons.person), //显示默认头像
              ),
            TextButton.icon(
              //
              icon: const Icon(Icons.image),
              label: const Text('上传头像'),
              onPressed: _pickImage,
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: '用户名'),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: '密码'),
              obscureText: true,
            ),
            const SizedBox(height: 24),

            isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _register,
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                    child: const Text('注册'),
                  ),
          ],
        ),
      ),
    );
  }
}
