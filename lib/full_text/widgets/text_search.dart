import 'package:flutter/material.dart';

class InlineSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final void Function(String) onChanged;
  final VoidCallback onClose;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final int currentIndex;
  final int totalCount;

  const InlineSearchBar({super.key, required this.controller, required this.onChanged, required this.onClose, required this.onPrevious, required this.onNext, required this.currentIndex, required this.totalCount});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      color: Theme.of(context).scaffoldBackgroundColor,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        child: Row(
          children: [
            const Icon(Icons.search),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(hintText: '输入关键词搜索', border: InputBorder.none),
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(icon: const Icon(Icons.arrow_upward), tooltip: '上一个', onPressed: totalCount > 0 ? onPrevious : null),
                Text('${totalCount == 0 ? 0 : currentIndex + 1} / $totalCount'),
                IconButton(icon: const Icon(Icons.arrow_downward), tooltip: '下一个', onPressed: totalCount > 0 ? onNext : null),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: '关闭搜索',
              onPressed: () {
                controller.clear();
                onChanged(''); // 清空搜索内容
                onClose(); // 关闭搜索
              },
            ),
          ],
        ),
      ),
    );
  }
}
