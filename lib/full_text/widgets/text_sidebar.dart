import 'package:flutter/material.dart';

class TextSidebar extends StatelessWidget {
  final ScrollController scrollController;
  final Map<String, GlobalKey> articleKeys;
  final String? currentNumStr;
  final bool isDarkMode;
  final void Function(String numStr) onJumpToArticle;
  final int totalArticles; // 添加这个参数

  const TextSidebar({
    super.key,
    required this.scrollController,
    required this.articleKeys,
    required this.currentNumStr,
    required this.isDarkMode,
    required this.onJumpToArticle,
    required this.totalArticles, // 传入这个参数
  });

  void _handleSidebarScroll(double dy, double containerHeight) {
    if (scrollController.hasClients) {
      final maxScroll = scrollController.position.maxScrollExtent;
      double percent = dy / containerHeight;
      percent = percent.clamp(0.0, 1.0);
      final targetOffset = percent * maxScroll;
      scrollController.jumpTo(targetOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    const itemHeight = 24.0;
    final totalItems = articleKeys.length;

    // 如果没有数据，直接返回空容器，避免后续逻辑出错
    if (totalItems == 0) {
      return Container(width: 30);
    }

    final keysList = articleKeys.keys.toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenHeight = constraints.maxHeight;
        final availableSlots = (screenHeight / (itemHeight * 2)).floor();

        int interval = 1;
        if (totalItems > availableSlots && availableSlots > 1) {
          interval = (totalItems / (availableSlots - 1)).ceil();
        }

        List<int> indices = [];
        for (int i = 0; i < totalItems; i += interval) {
          indices.add(i);
        }

        // 确保最后一个元素被包含且不重复添加 -1
        if (indices.isEmpty || indices.last != totalItems - 1) {
          indices.add(totalItems - 1);
        }

        // 计算总内容高度（数字和圆点）
        final contentHeight = indices.length * itemHeight * 2 - itemHeight;

        return Container(
          width: 30,
          height: constraints.maxHeight,
          color: Colors.transparent,
          alignment: Alignment.topCenter,
          // 内容顶对齐
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // GestureDetector包裹数字和圆点区域，控制滑动
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanDown: (details) {
                  if (details.localPosition.dy <= contentHeight) {
                    _handleSidebarScroll(details.localPosition.dy, contentHeight);
                  }
                },
                onPanUpdate: (details) {
                  if (details.localPosition.dy <= contentHeight) {
                    _handleSidebarScroll(details.localPosition.dy, contentHeight);
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < indices.length; i++) ...[
                      if (indices[i] >= 0 && indices[i] < keysList.length)
                        InkWell(
                          onTap: () => onJumpToArticle(keysList[indices[i]]),
                          child: Container(
                            height: itemHeight,
                            alignment: Alignment.center,
                            child: Text(
                              keysList[indices[i]],
                              style: TextStyle(fontSize: 10, color: currentNumStr == keysList[indices[i]] ? Colors.red : (isDarkMode ? Colors.white : Colors.blue), fontWeight: currentNumStr == keysList[indices[i]] ? FontWeight.bold : FontWeight.normal),
                            ),
                          ),
                        ),
                      if (i != indices.length - 1)
                        Container(
                          height: itemHeight,
                          alignment: Alignment.center,
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: (indices[i] >= 0 && indices[i] < keysList.length && currentNumStr == keysList[indices[i]]) ? Colors.red : (isDarkMode ? Colors.white : Colors.blue)),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              // 空白区域，不响应触摸事件
              Expanded(child: Container()),
            ],
          ),
        );
      },
    );
  }
}
