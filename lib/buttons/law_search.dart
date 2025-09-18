import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import '../api.dart';
import '../providers/app_settings.dart';
import '../full_text/page_fulltext.dart';

class LawSearchPage extends StatefulWidget {
  const LawSearchPage({super.key});

  @override
  LawSearchPageState createState() => LawSearchPageState();
}

class LawSearchPageState extends State<LawSearchPage> {
  String keyword = '';
  Map<String, dynamic> results = {'matched_laws': [], 'matched_articles': []};
  bool isLoading = false;
  List<String> history = [];
  bool isExpanded = false; // 控制历史记录是否展开
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  Set<String> expandedLaws = {};
  Set<String> expandedChapters = {};
  Set<String> expandedArticles = {};

  @override
  void initState() {
    super.initState();
    fetchHistory();

    // 在页面加载时请求焦点，让键盘自动弹出
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_focusNode);
    });
  }

  final Map<String, Style> highlightHtmlStyle = {"mark": Style(backgroundColor: Colors.transparent, color: Colors.pink)};

  Future<void> fetchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList('search_history') ?? [];

    setState(() {
      this.history = history; // 更新视图显示的历史记录
    });
  }

  Future<void> saveKeywordToHistory(String keyword) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList('search_history') ?? [];

    // 如果关键词已存在，则移到最前面
    if (history.contains(keyword)) {
      history.remove(keyword); // 移除旧的关键词
    }

    // 将最新的关键词插入到历史记录的最前面
    history.insert(0, keyword);

    // 限制最大历史记录数量为10个
    if (history.length > 10) {
      history.removeLast(); // 删除最后一个记录，保持数量在 10 个以内
    }

    await prefs.setStringList('search_history', history); // 保存到本地缓存

    // 更新界面上的历史记录
    setState(() {
      this.history = history;
    });
  }

  Future<void> clearHistory() async {
    final appSettings = Provider.of<AppSettings>(context, listen: false);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          '确定要清空搜索历史吗？',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: appSettings.fontSize),
        ),
        actions: [
          // 取消按钮
          TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 40), // 设置按钮内边距
              backgroundColor: appSettings.isDarkMode
                  // 按钮背景颜色
                  ? Color.fromRGBO(43, 41, 48, 1)
                  : Color.fromRGBO(236, 230, 240, 1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20), // 设置圆角
                side: BorderSide(
                  color: appSettings.isDarkMode
                      // 边框颜色
                      ? Color.fromRGBO(236, 230, 240, 1)
                      : Color.fromRGBO(121, 116, 126, 1),
                  width: 1, // 边框宽度
                ),
              ),
            ),
            child: Text(
              '取消',
              style: TextStyle(
                color: appSettings.isDarkMode ? Colors.white : Colors.black, // 夜间模式白字，日间模式黑字
                fontSize: appSettings.fontSize,
              ),
            ),

            onPressed: () => Navigator.pop(context), // 关闭对话框
          ),
          // 确定按钮
          TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 40), // 设置按钮内边距
              backgroundColor: Colors.red, // 确认按钮始终为红底
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20), // 设置圆角
                side: BorderSide(
                  color: Colors.red, // 边框颜色
                  width: 1, // 边框宽度
                ),
              ),
            ),
            child: Text(
              '确定',
              style: TextStyle(
                color: Colors.white, // 确认按钮文字始终为白色
                fontSize: appSettings.fontSize,
              ),
            ),

            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('search_history'); // 删除历史记录
              setState(() {
                history = []; // 更新历史记录为空
              });
              if (mounted) {
                Navigator.pop(context); // 关闭对话框
              }
            },
          ),
        ],
        actionsAlignment: MainAxisAlignment.center, // 按钮居中显示
      ),
    );
  }

  Future<void> searchLaw() async {
    if (keyword.trim().isEmpty) {
      setState(() {
        results = {'matched_laws': [], 'matched_articles': []};
        expandedLaws.clear();
        expandedChapters.clear();
        expandedArticles.clear();
      });
      return;
    }

    setState(() {
      isLoading = true;
      results = {'matched_laws': [], 'matched_articles': []};
      expandedLaws.clear();
      expandedChapters.clear();
      expandedArticles.clear();
    });

    try {
      final response = await http.get(Uri.parse(searchAPI(keyword)));

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);

        // 安全地处理API返回的数据
        List<dynamic> matchedLawsRaw = decoded['matched_laws'] ?? [];
        List<dynamic> matchedArticlesRaw = decoded['matched_articles'] ?? [];

        // 转换为Map列表
        List<Map<String, dynamic>> matchedLaws = [];
        List<Map<String, dynamic>> matchedArticles = [];

        for (var item in matchedLawsRaw) {
          if (item is Map<String, dynamic>) {
            matchedLaws.add(item);
          }
        }

        for (var item in matchedArticlesRaw) {
          if (item is Map<String, dynamic>) {
            matchedArticles.add(item);
          }
        }

        setState(() {
          results = {'matched_laws': matchedLaws, 'matched_articles': matchedArticles};
        });

        // 保存历史搜索关键词
        await saveKeywordToHistory(keyword);
      } else {
        debugPrint('服务返回异常状态：${response.statusCode}');
      }
    } catch (e) {
      debugPrint('网络请求失败：$e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  String highlightKeyword(String text, String keyword) {
    if (keyword.isEmpty) return text;
    final pattern = RegExp(RegExp.escape(keyword), caseSensitive: false);
    return text.replaceAllMapped(pattern, (match) => '<mark>${match.group(0)}</mark>');
  }

  String stripMarkTags(String html) {
    return html.replaceAll(RegExp(r'</?mark>'), '');
  }

  String extractSnippet(String text, String keyword) {
    if (keyword.isEmpty) return '';

    final lowerText = text.toLowerCase();
    final lowerKeyword = keyword.toLowerCase();

    // 查找所有关键字出现的位置
    List<int> keywordPositions = [];
    int index = lowerText.indexOf(lowerKeyword);
    while (index != -1) {
      keywordPositions.add(index);
      index = lowerText.indexOf(lowerKeyword, index + 1);
    }

    if (keywordPositions.isEmpty) return '';

    // 合并相邻的关键字位置
    List<List<int>> mergedRanges = [];
    int currentStart = keywordPositions[0];
    int currentEnd = currentStart + keyword.length;

    for (int i = 1; i < keywordPositions.length; i++) {
      int pos = keywordPositions[i];
      // 如果当前关键字与前一个关键字重叠或接近（在10个字符内），则合并
      if (pos <= currentEnd + 20) {
        currentEnd = max(currentEnd, pos + keyword.length);
      } else {
        mergedRanges.add([currentStart, currentEnd]);
        currentStart = pos;
        currentEnd = pos + keyword.length;
      }
    }
    mergedRanges.add([currentStart, currentEnd]);

    // 为每个合并的范围创建片段
    List<String> snippets = [];
    for (var range in mergedRanges) {
      int start = range[0];
      int end = range[1];

      // 扩展范围以包含上下文（前后各10个字符）
      int expandedStart = max(0, start - 10);
      int expandedEnd = min(text.length, end + 10);

      // 创建片段
      String snippet = text.substring(expandedStart, expandedEnd);
      if (expandedStart > 0) snippet = '...$snippet';
      if (expandedEnd < text.length) snippet = '$snippet...';

      snippets.add(snippet);
    }

    return snippets.join('\n');
  }

  // 将匹配的条文按照法律和章节分组
  Map<String, Map<String, List<Map<String, dynamic>>>> groupArticlesByLawAndChapter(List<Map<String, dynamic>> articles) {
    final Map<String, Map<String, List<Map<String, dynamic>>>> grouped = {};

    for (var article in articles) {
      final lawName = article['law_name'] ?? '未知法律';
      final chapterNum = article['chapter_num']?.toString() ?? '';
      final chapterName = article['chapter_name']?.toString() ?? '';
      final chapterKey = '$chapterNum $chapterName'.trim();

      if (!grouped.containsKey(lawName)) {
        grouped[lawName] = {};
      }

      if (!grouped[lawName]!.containsKey(chapterKey)) {
        grouped[lawName]![chapterKey] = [];
      }

      grouped[lawName]![chapterKey]!.add(article);
    }

    return grouped;
  }

  /// 复制到剪切板
  void _copyToClipboard(BuildContext context, String content) async {
    // 保存当前的 BuildContext
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    // 将文本设置到剪切板
    await Clipboard.setData(ClipboardData(text: content));

    // 使用保存的 scaffoldMessenger 来显示 SnackBar
    final appSettings = context.read<AppSettings>();
    if (appSettings.notificationsEnabled) {
      scaffoldMessenger.showSnackBar(SnackBar(content: Text('内容已复制到剪切板')));
    }
  }

  void showArticleDialog(String title, String content) {
    final appSettings = Provider.of<AppSettings>(context, listen: false);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Html(
          data: title,
          style: {
            "body": Style(
              //
              fontSize: FontSize(appSettings.fontSize),
              color: appSettings.isDarkMode
                  //
                  ? Color.fromRGBO(236, 230, 240, 1)
                  : Color.fromRGBO(34, 33, 34, 1),
              fontWeight: FontWeight.bold,
            ),
            ...highlightHtmlStyle,
          },
        ),
        content: SingleChildScrollView(
          child: Html(
            data: highlightKeyword(content, keyword).replaceAll('\n', '<br>'),
            style: {
              "body": Style(
                //
                fontSize: FontSize(appSettings.fontSize),
                color: appSettings.isDarkMode
                    //
                    ? Color.fromRGBO(236, 230, 240, 1)
                    : Color.fromRGBO(34, 33, 34, 1),
              ),
              ...highlightHtmlStyle,
            },
          ),
        ),
        actions: [
          TextButton(
            // 复制按钮
            onPressed: () {
              _copyToClipboard(context, content);
            },
            child: const Text('复制'),
          ),

          TextButton(
            // 关闭按钮
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  // 构建搜索历史显示区域
  Widget buildSearchHistory() {
    return Column(
      children: [
        if (history.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("搜索历史", style: TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: clearHistory,
                icon: const Icon(Icons.delete, color: Colors.grey),
              ),
            ],
          ),
        if (history.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft, // 始终居左对齐
            child: Wrap(
              spacing: 8,
              children: [
                ...history.take(isExpanded ? history.length : 5).map((keyword) {
                  return ActionChip(
                    label: Text(keyword),
                    onPressed: () {
                      setState(() {
                        this.keyword = keyword;
                        _controller.text = keyword;
                      });
                      searchLaw();
                    },
                  );
                }),
                if (history.length > 5)
                  IconButton(
                    icon: Icon(isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
                    onPressed: () {
                      setState(() {
                        isExpanded = !isExpanded;
                      });
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // 构建条文列表
  Widget buildArticleList(List<Map<String, dynamic>> articles, String lawName, String chapterName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: articles.map((article) {
        final articleNum = article['article'] ?? '';
        final articleNumHLed = highlightKeyword(articleNum, keyword);

        final articleContent = article['content'] ?? '';
        final articleContentHLed = highlightKeyword(articleContent, keyword);

        final articleContentPreview = extractSnippet(articleContent, keyword);
        final articleContentPreviewHLed = highlightKeyword(articleContentPreview, keyword);

        final articleId = '$lawName||$chapterName||$articleNum';
        final isExpanded = expandedArticles.contains(articleId);

        final appSettings = Provider.of<AppSettings>(context, listen: false);

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: Column(
            children: [
              // 第x条
              Container(
                padding: const EdgeInsets.only(left: 48, right: 0), // 第X条缩进48

                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.max, // 使Row占用最大空间
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => showArticleDialog(articleNumHLed, articleContent),
                        child: Html(
                          data: articleNumHLed,
                          style: {
                            "body": Style(
                              //
                              fontSize: FontSize(appSettings.fontSize),
                              fontWeight: FontWeight.w600,
                              margin: Margins.zero,
                              padding: HtmlPaddings.all(0),
                            ),
                            ...highlightHtmlStyle,
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more, size: 20),
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        setState(() {
                          if (isExpanded) {
                            expandedArticles.remove(articleId);
                          } else {
                            expandedArticles.add(articleId);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),

              // 条文内容预览
              if (!isExpanded && articleContentPreview.isNotEmpty)
                GestureDetector(
                  onTap: () => showArticleDialog(articleNumHLed, articleContent),
                  child: Container(
                    padding: const EdgeInsets.only(left: 10, right: 10, top: 10, bottom: 10),
                    child: Html(
                      data: articleContentPreviewHLed.replaceAll('\n', '<br>'),
                      style: {
                        "body": Style(
                          //
                          fontSize: FontSize(appSettings.fontSize),
                          color: Color.fromRGBO(98, 98, 98, 1),
                          margin: Margins.zero,
                          padding: HtmlPaddings.all(0),
                          // lineHeight: LineHeight(1.3),
                        ),
                        ...highlightHtmlStyle,
                      },
                    ),
                  ),
                ),
              // 条文内容全文
              if (isExpanded)
                GestureDetector(
                  onTap: () => showArticleDialog(articleNumHLed, articleContent),
                  child: Container(
                    padding: const EdgeInsets.only(left: 10, right: 10, top: 10, bottom: 10),
                    child: Html(
                      data: articleContentHLed.replaceAll('\n', '<br>'),
                      style: {
                        "body": Style(
                          //
                          fontSize: FontSize(appSettings.fontSize),
                          color: appSettings.isDarkMode
                              //
                              ? Color.fromRGBO(236, 230, 240, 1)
                              : Color.fromRGBO(34, 33, 34, 1),
                          margin: Margins.zero,
                          padding: HtmlPaddings.all(0),
                          // lineHeight: LineHeight(1.4),
                        ),
                        ...highlightHtmlStyle,
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // 构建搜索结果
  Widget buildSearchResults() {
    // 安全地获取数据
    final matchedLaws = (results['matched_laws'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final matchedArticles = (results['matched_articles'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    // 匹配的法律和条文都无结果时
    if (matchedLaws.isEmpty && matchedArticles.isEmpty) {
      return const Center(child: Text('暂无搜索结果'));
    }

    // 将匹配的条文按照法律和章节分组
    final groupedArticles = groupArticlesByLawAndChapter(matchedArticles);

    final appSettings = Provider.of<AppSettings>(context, listen: false);

    return ListView(
      children: [
        // 匹配的法律部分
        if (matchedLaws.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('匹配的法律', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              ...matchedLaws.map((law) {
                final lawName = law['law_name'] ?? '未知法律'; // 获取法律名称
                final lawType = law['law_type'] ?? '未知类型'; // 获取法律类型
                final lawId = law['law_id'] ?? '未知ID'; // 获取法律ID
                final lawNameHighlighted = highlightKeyword(lawName, keyword);

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: ListTile(
                    title: Html(
                      data: lawNameHighlighted,
                      style: {
                        "body": Style(fontSize: FontSize(16), fontWeight: FontWeight.w600),
                        ...highlightHtmlStyle,
                      },
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.arrow_forward_ios, size: 16),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            // 跳转全文页面
                            builder: (_) => LawFullTextPage(
                              lawType: lawType.toString(),
                              lawId: lawId.toString(),
                              lawName: stripMarkTags(lawName), // 去除标记标签
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }),
            ],
          ),

        // 匹配的条文部分
        if (matchedArticles.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('匹配的条文', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              ...groupedArticles.entries.map((lawEntry) {
                final lawName = lawEntry.key;
                final chapters = lawEntry.value;
                final isLawExpanded = expandedLaws.contains(lawName);
                final lawNameHighlighted = highlightKeyword(lawName, keyword);

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      // 所属法律
                      ListTile(
                        contentPadding: const EdgeInsets.only(left: 12, right: 0), //XX法律缩进12
                        title: Html(
                          data: lawNameHighlighted,
                          style: {
                            "body": Style(
                              //
                              fontSize: FontSize(appSettings.fontSize),
                              fontWeight: FontWeight.bold,
                            ),
                            ...highlightHtmlStyle,
                          },
                        ),
                        trailing: IconButton(
                          icon: Icon(isLawExpanded ? Icons.expand_less : Icons.expand_more),
                          onPressed: () {
                            setState(() {
                              if (isLawExpanded) {
                                expandedLaws.remove(lawName);
                                expandedChapters.removeWhere((key) => key.startsWith('$lawName||'));
                                expandedArticles.removeWhere((key) => key.startsWith('$lawName||'));
                              } else {
                                expandedLaws.add(lawName);
                              }
                            });
                          },
                        ),
                      ),

                      // 法律下的章节和条文
                      if (isLawExpanded)
                        ...chapters.entries.map((chapterEntry) {
                          final chapterName = chapterEntry.key;
                          final articles = chapterEntry.value;
                          final chapterKey = '$lawName||$chapterName';
                          final isChapterExpanded = expandedChapters.contains(chapterKey);
                          final chapterHighlighted = highlightKeyword(chapterName, keyword);

                          return Column(
                            children: [
                              // 所属章节
                              ListTile(
                                contentPadding: const EdgeInsets.only(left: 24, right: 0), //第X章缩进24
                                title: Html(
                                  data: chapterHighlighted,
                                  style: {
                                    "body": Style(
                                      //
                                      fontSize: FontSize(appSettings.fontSize),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    ...highlightHtmlStyle,
                                  },
                                ),
                                trailing: IconButton(
                                  icon: Icon(isChapterExpanded ? Icons.expand_less : Icons.expand_more),
                                  onPressed: () {
                                    setState(() {
                                      if (isChapterExpanded) {
                                        expandedChapters.remove(chapterKey);
                                        expandedArticles.removeWhere((key) => key.startsWith('$lawName||$chapterName||'));
                                      } else {
                                        expandedChapters.add(chapterKey);
                                      }
                                    });
                                  },
                                ),
                              ),

                              if (isChapterExpanded)
                                // 匹配的条文正文
                                buildArticleList(articles, lawName, chapterName),
                            ],
                          );
                        }),
                    ],
                  ),
                );
              }),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new), onPressed: () => Navigator.pop(context)),
        title: Row(
          children: [
            Flexible(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.inputDecorationTheme.fillColor ?? theme.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 20, right: 0),
                      child: Icon(Icons.search, color: Theme.of(context).hintColor),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        decoration: const InputDecoration(
                          //
                          hintText: '请输入关键词',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(12),
                        ),

                        onChanged: (v) {
                          setState(() {
                            keyword = v; // 更新输入框中的关键词
                          });
                        },

                        onSubmitted: (_) => searchLaw(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(onPressed: searchLaw, child: const Text('搜索')),
          ],
        ),
        automaticallyImplyLeading: false,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 10),
              buildSearchHistory(), // 调用搜索历史区域的构建方法
              const SizedBox(height: 10),
              isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Expanded(
                      //
                      child: buildSearchResults(),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
