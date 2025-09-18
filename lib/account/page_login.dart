import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../api.dart';
import 'package:provider/provider.dart';
import '../providers/app_configuration.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  String? _errorMsg;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMsg = null;
    });

    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    try {
      final response = await http.post(
        //
        Uri.parse(loginAPI),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'username': username, 'password': password},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final int userId = data['userid'];
        final String username = data['username'] ?? '';
        final String? avatarBase64 = data['avatar'];

        // 这里调用AppSettings.login，更新状态并通知UI刷新
        final appSettings = context.read<AppSettings>();
        await appSettings.login(
          //
          userId: userId,
          username: username,
          avatarBase64: avatarBase64,
        );

        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        try {
          final data = jsonDecode(response.body);
          setState(() {
            _errorMsg = data['detail'] ?? '用户名或密码错误';
            _loading = false;
          });
        } catch (_) {
          setState(() {
            _errorMsg = '请求失败，状态码：${response.statusCode}，且响应非JSON格式';
            _loading = false;
          });
        }
      }
    } catch (e) {
      setState(() {
        _errorMsg = '网络异常：$e';
        _loading = false;
      });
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
      appBar: AppBar(title: const Text('登录')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(labelText: '用户名', prefixIcon: Icon(Icons.person)),
                validator: (v) => (v == null || v.trim().isEmpty) ? '请输入用户名' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: '密码', prefixIcon: Icon(Icons.lock)),
                obscureText: true,
                validator: (v) => (v == null || v.isEmpty) ? '请输入密码' : null,
              ),
              const SizedBox(height: 16),
              if (_errorMsg != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _errorMsg!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _login,
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                      child: const Text('登录'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
