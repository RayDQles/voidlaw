import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'dart:convert';

import '../api.dart';
import '../full_text/page_fulltext.dart';
import '../providers/app_settings.dart';

/// 定义浏览历史记录项
class LawHistoryItem {
  final String lawType; // 法律类型
  final String lawId; // 法律ID
  final String lawName; // 法律名称
  final int timestamp; // 时间戳(秒)

  LawHistoryItem({required this.lawType, required this.lawId, required this.lawName, required this.timestamp});

  // 从JSON中生成LawHistoryItem
  factory LawHistoryItem.fromJson(Map<String, dynamic> json) {
    return LawHistoryItem(lawType: json['law_type'] ?? '', lawId: '${json['law_id'] ?? ''}', lawName: json['law_name'] ?? '', timestamp: json['timestamp'] ?? 0);
  }
}

class LawHistoryPage extends StatefulWidget {
  final int userId; // ✅ 改成 userId
  final void Function(String lawName)? onLawSelected; // 可选回调

  const LawHistoryPage({super.key, required this.userId, this.onLawSelected});

  @override
  State<LawHistoryPage> createState() => _LawHistoryPageState();
}

class _LawHistoryPageState extends State<LawHistoryPage> {
  List<LawHistoryItem> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  /// 获取浏览历史记录（按 user_id）
  Future<void> _fetchHistory() async {
    try {
      // ✅ 直接用 user_id 查询；等你把 api.dart 的方法改好也可以改用封装函数
      final uri = Uri.parse('$baseUrl/user/browse_history/list?user_id=${widget.userId}&limit=50');
      final response = await http.get(uri);

      if (!mounted) return;

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _history = data.map((e) => LawHistoryItem.fromJson(e)).toList();
          _loading = false;
        });
      } else {
        throw Exception('请求失败: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      final appSettings = context.read<AppSettings>();
      if (appSettings.notificationsEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('加载浏览记录失败：$e')));
      }
    }
  }

  /// 格式化时间戳为日期时间
  String _formatTimestamp(int ts) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
    return DateFormat('yyyy-MM-dd HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('浏览记录')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_history.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('浏览记录')),
        body: const Center(child: Text('暂无浏览记录')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('浏览记录')),
      body: ListView.separated(
        itemCount: _history.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = _history[index];
          return ListTile(
            title: Text(item.lawName),
            subtitle: Text('浏览时间: ${_formatTimestamp(item.timestamp)}'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () async {
              // 🔄 本地更新浏览顺序（移除旧条目，添加新条目到顶部）
              setState(() {
                _history.removeAt(index);
                _history.insert(
                  0,
                  LawHistoryItem(
                    lawType: item.lawType, //
                    lawId: item.lawId,
                    lawName: item.lawName,
                    timestamp: DateTime.now().millisecondsSinceEpoch ~/ 1000,
                  ),
                );
              });

              // 📖 跳转到全文页面
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LawFullTextPage(
                    //
                    lawType: item.lawType,
                    lawId: item.lawId,
                    lawName: item.lawName,
                  ),
                ),
              );

              // ✅ 返回后刷新一次，确保顺序与时间戳与后端一致
              if (mounted) _fetchHistory();
              // 回调（可选）
              widget.onLawSelected?.call(item.lawName);
            },
          );
        },
      ),
    );
  }
}
