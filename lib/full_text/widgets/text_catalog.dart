import 'package:flutter/material.dart';

class LawCatalogDialog extends StatefulWidget {
  final List<dynamic> textContent;
  final double fontSize;
  final bool isDarkMode;
  final void Function(String numStr) onJumpToArticle;

  const LawCatalogDialog({super.key, required this.textContent, required this.fontSize, required this.isDarkMode, required this.onJumpToArticle});

  @override
  State<LawCatalogDialog> createState() => _LawCatalogDialogState();
}

class _LawCatalogDialogState extends State<LawCatalogDialog> {
  final Map<String, bool> _expansionStates = {};
  final Map<String, int> _positionMapping = {}; // 新增：保存每个条文的位置映射
  int _actualPositionCounter = 1; // 新增：实际条文位置计数器

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDarkMode ? Colors.white : Colors.black;
    _actualPositionCounter = 1; // 重置计数器

    return AlertDialog(
      backgroundColor: widget.isDarkMode ? Colors.grey[800] : Colors.white,
      title: Text('目录', style: TextStyle(color: textColor)),
      content: SizedBox(
        width: double.maxFinite,
        child: widget.textContent.isEmpty
            ? const Center(child: Text('暂无目录内容'))
            : SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _buildCatalog(textColor)),
              ),
      ),
    );
  }

  List<Widget> _buildCatalog(Color textColor) {
    final List<Widget> widgets = [];

    for (var i = 0; i < widget.textContent.length; i++) {
      final content = widget.textContent[i];

      if (content['part'] != null) {
        final part = content['part'] as Map;
        final partKey = 'part_$i';
        _expansionStates.putIfAbsent(partKey, () => false);

        if (part['part_num']?.isNotEmpty == true || part['part_name']?.isNotEmpty == true) {
          widgets.add(_buildExpandableTile(key: partKey, title: '${part['part_num']} ${part['part_name']}'.trim(), level: 0, textColor: textColor, children: _buildChapters(content['chapters'], textColor, partKey, 1)));
        } else {
          widgets.addAll(_buildChapters(content['chapters'], textColor, partKey, 0));
        }
      } else {
        widgets.addAll(_buildChapters(content['chapters'], textColor, 'root', 0));
      }
    }

    return widgets;
  }

  List<Widget> _buildChapters(List<dynamic>? chapters, Color textColor, String parentKey, int parentLevel) {
    final List<Widget> widgets = [];
    if (chapters == null) return widgets;

    for (var i = 0; i < chapters.length; i++) {
      final chapterData = chapters[i];
      final chapter = chapterData['chapter'] as Map? ?? {};
      final chapterKey = '${parentKey}_chapter_$i';
      _expansionStates.putIfAbsent(chapterKey, () => false);

      final currentLevel = parentLevel + 1;

      if (chapter['chapter_num']?.isNotEmpty == true || chapter['chapter_name']?.isNotEmpty == true) {
        widgets.add(_buildExpandableTile(key: chapterKey, title: '${chapter['chapter_num']} ${chapter['chapter_name']}'.trim(), level: currentLevel, textColor: textColor, children: _buildSections(chapterData['sections'], textColor, chapterKey, currentLevel)));
      } else {
        widgets.addAll(_buildSections(chapterData['sections'], textColor, chapterKey, parentLevel));
      }
    }

    return widgets;
  }

  List<Widget> _buildSections(List<dynamic>? sections, Color textColor, String parentKey, int parentLevel) {
    final List<Widget> widgets = [];
    if (sections == null) return widgets;

    for (var i = 0; i < sections.length; i++) {
      final sectionData = sections[i];
      final section = sectionData['section'] as Map? ?? {};
      final sectionKey = '${parentKey}_section_$i';
      _expansionStates.putIfAbsent(sectionKey, () => false);

      final currentLevel = parentLevel + 1;

      if (section['section_num']?.isNotEmpty == true || section['section_name']?.isNotEmpty == true) {
        widgets.add(_buildExpandableTile(key: sectionKey, title: '${section['section_num']} ${section['section_name']}'.trim(), level: currentLevel, textColor: textColor, children: _buildArticles(sectionData['articles'], textColor, currentLevel, sectionKey)));
      } else {
        widgets.addAll(_buildArticles(sectionData['articles'], textColor, parentLevel, sectionKey));
      }
    }

    return widgets;
  }

  List<Widget> _buildArticles(List<dynamic>? articles, Color textColor, int parentLevel, String parentKey) {
    final List<Widget> widgets = [];
    if (articles == null) return widgets;

    final currentLevel = parentLevel + 1;

    for (var i = 0; i < articles.length; i++) {
      final article = articles[i];
      final articleKey = '${parentKey}_article_$i';

      // 为每个条文创建唯一的位置映射
      _positionMapping[articleKey] = _actualPositionCounter++;

      widgets.add(
        Padding(
          padding: EdgeInsets.only(left: 16.0 * currentLevel, bottom: 4, top: 4),
          child: InkWell(
            onTap: () {
              widget.onJumpToArticle(_positionMapping[articleKey].toString());
              Navigator.pop(context);
            },
            child: Text(
              '${article['article']} ${article['content']?.split('\n').first ?? ''}'.trim(),
              style: TextStyle(fontSize: widget.fontSize, color: textColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  Widget _buildExpandableTile({required String key, required String title, required int level, required Color textColor, required List<Widget> children}) {
    final isExpanded = _expansionStates[key] ?? false;
    final leftPadding = 16.0 * level;
    final fontSize = widget.fontSize + (3 - level).clamp(0, 3).toDouble();
    final fontWeight = level == 0 ? FontWeight.bold : FontWeight.w500;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _expansionStates[key] = !isExpanded;
            });
          },
          child: Padding(
            padding: EdgeInsets.only(left: leftPadding, top: 8, bottom: 8),
            child: Row(
              children: [
                if (children.isNotEmpty) Icon(isExpanded ? Icons.expand_less : Icons.expand_more, size: fontSize, color: textColor),
                if (children.isNotEmpty) const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: fontSize, fontWeight: fontWeight, color: textColor),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) ...children,
      ],
    );
  }
}
