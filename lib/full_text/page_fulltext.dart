import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

import '../api.dart';
import '../providers/favorite_provider.dart';
import '../providers/app_settings.dart';

import 'widgets/text_setting.dart';
import 'widgets/text_catalog.dart';
import 'widgets/text_sidebar.dart';
import 'widgets/text_search.dart';

class LawFullTextPage extends StatefulWidget {
  final String lawType;
  final String lawId;
  final String lawName;
  final String? initialScrollPosition;

  const LawFullTextPage({
    //
    super.key,
    required this.lawType,
    required this.lawId,
    required this.lawName,
    this.initialScrollPosition,
  });

  @override
  State<LawFullTextPage> createState() => _LawFullTextPageState();
}

class _LawFullTextPageState extends State<LawFullTextPage> {
  // ------------------------ 数据相关 ------------------------
  Map<String, dynamic> documentInfo = {};
  String docType = 'law'; // 文档类型：'law':法律类 / 'decision':决定类
  dynamic textContent; // 文档内容（根据类型不同结构不同）
  bool isLoading = true; // 加载状态
  late FavoriteManager favoriteManager; // 收藏管理器

  // ------------------------ 滚动及定位相关 ------------------------
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _articleKeys = {}; // 条文定位Key
  String? _currentNumStr; // 当前屏幕顶部显示的条文编号
  int _totalArticles = 0; // 总条文数

  // ------------------------ UI 控制开关 ------------------------
  bool _showBottomBar = true; // 底部导航栏可见性
  bool _showSettingsPanel = false; // 设置面板可见性
  bool _showSearchBar = false; // 搜索栏可见性

  // ------------------------ 搜索相关 ------------------------
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _highlightedArticleNums = {}; // 高亮显示的条文编号
  int _currentHighlightIndex = 0; // 当前高亮条文索引
  List<String> _searchResults = []; // 搜索结果

  @override
  void initState() {
    super.initState();
    // 获取依赖对象
    favoriteManager = Provider.of<FavoriteManager>(context, listen: false);

    // 加载数据
    fetchFullText();

    // 添加滚动监听
    _scrollController.addListener(_onScroll);

    // 添加浏览记录（如果已登录）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appSettings = context.read<AppSettings>();
      if (appSettings.isLoggedIn && (appSettings.username?.isNotEmpty ?? false)) {
        _addLawHistory(appSettings.userId!);
      }
    });
  }

  /// 添加浏览历史记录
  Future<void> _addLawHistory(int userId) async {
    try {
      final response = await http.post(
        Uri.parse(addBrowseHistoryAPI),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          //
          'user_id': userId.toString(),
          'law_type': widget.lawType,
          'law_id': widget.lawId.toString(),
          'law_name': widget.lawName,
        },
      );
      if (response.statusCode != 200) {
        debugPrint('添加浏览记录失败，状态码：${response.statusCode}');
      }
    } catch (e) {
      debugPrint('添加浏览记录异常: $e');
    }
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 监听收藏状态变化
    favoriteManager.addListener(_updateFavorites);
  }

  @override
  void dispose() {
    // 清理资源
    favoriteManager.removeListener(_updateFavorites);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// 更新收藏状态
  void _updateFavorites() {
    if (mounted) setState(() {});
  }

  // ------------------------ 网络请求 ------------------------

  /// 获取法律全文内容
  Future<void> fetchFullText() async {
    try {
      final response = await http.get(Uri.parse(lawFulltextAPI(widget.lawType, widget.lawId, widget.lawName)));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        documentInfo = data['document_info'];
        docType = documentInfo['doc_type'] ?? 'law';
        textContent = data['text_content'];

        // 检查内容是否为空
        if (textContent.isEmpty) throw Exception('该法律没有正文内容');

        // 初始化Key映射
        _articleKeys.clear();
        _totalArticles = docType == 'decision'
            ? _initDecisionKeys() // 决定类初始化
            : _initLawKeys(); // 法律类初始化

        setState(() => isLoading = false);

        // 滚动到初始位置
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (widget.initialScrollPosition != null) {
            scrollToArticle(widget.initialScrollPosition!);
          }
        });
      } else {
        throw Exception('HTTP错误: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('加载失败详情: $e');
      if (mounted) {
        final appSettings = context.read<AppSettings>();
        if (appSettings.notificationsEnabled) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('加载失败: ${e.toString()}'), duration: const Duration(seconds: 3)),
          );
        }
        setState(() => isLoading = false);
      }
    }
  }

  /// 初始化决定类文档Key
  int _initDecisionKeys() {
    for (int i = 0; i < textContent.length; i++) {
      _articleKeys[(i + 1).toString()] = GlobalKey();
    }
    return textContent.length;
  }

  /// 初始化法律类文档Key
  int _initLawKeys() {
    int counter = 1;
    for (var part in textContent) {
      for (var chapter in part['chapters'] ?? []) {
        for (var section in chapter['sections'] ?? []) {
          for (var article in section['articles'] ?? []) {
            _articleKeys[counter.toString()] = GlobalKey();
            counter++;
          }
        }
      }
    }
    return counter - 1;
  }

  // ------------------------ 滚动 & 文章定位 ------------------------

  /// 滚动监听处理
  void _onScroll() {
    for (var entry in _articleKeys.entries) {
      final context = entry.value.currentContext;
      if (context != null) {
        final box = context.findRenderObject() as RenderBox;
        final pos = box.localToGlobal(Offset.zero);
        // 检测当前位于屏幕顶部的条文
        if (pos.dy >= 0 && _currentNumStr != entry.key) {
          setState(() => _currentNumStr = entry.key);
          break;
        }
      }
    }
  }

  /// 滚动到指定条文
  void scrollToArticle(String numStr) {
    final key = _articleKeys[numStr];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(key!.currentContext!, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut, alignment: 0.3);
    }
  }

  // ------------------------ 收藏功能 ------------------------

  /// 检查条文是否已收藏
  bool _isArticleFavorited(int articleNumber) {
    return favoriteManager.isArticleFavorited(widget.lawType, widget.lawId, articleNumber);
  }

  /// 切换收藏状态
  void _toggleFavoriteArticle(int articleNumber) {
    final meta = documentInfo;
    final lawName = widget.lawName;
    final lawType = widget.lawType;
    final lawId = widget.lawId;
    final lawLevel = meta['law_level'] ?? '';
    final publisher = meta['publisher'] ?? '';
    final pubDate = meta['pub_date'] ?? '';

    if (_isArticleFavorited(articleNumber)) {
      favoriteManager.removeFavoriteArticle(lawId: lawId, lawType: lawType, lawName: lawName, lawLevel: lawLevel, publisher: publisher, pubDate: pubDate, articleNumber: articleNumber);
    } else {
      favoriteManager.addFavoriteArticle(lawId: lawId, lawType: lawType, lawName: lawName, lawLevel: lawLevel, publisher: publisher, pubDate: pubDate, articleNumber: articleNumber);
    }
    if (context.mounted) setState(() {});
  }

  // ------------------------ 搜索功能 ------------------------

  /// 切换搜索栏可见性
  void _toggleSearchBar() => setState(() => _showSearchBar = !_showSearchBar);

  /// 执行搜索
  void _onSearch(String keyword) {
    _highlightedArticleNums.clear();
    if (keyword.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _currentHighlightIndex = 0;
      });
      return;
    }

    _searchResults = [];
    if (docType == 'decision') {
      _searchDecision(keyword);
    } else {
      _searchLaw(keyword);
    }

    // 在搜索结果不为空时，更新currentIndex和totalCount
    if (_searchResults.isNotEmpty) {
      setState(() {
        _currentHighlightIndex = 0; // 重置为第一页
      });
      scrollToArticle(_searchResults[0]); // 跳转到第一个匹配的条目
    } else {
      setState(() {
        _currentHighlightIndex = 0; // 如果没有搜索结果，确保currentIndex为0
      });
    }
  }

  /// 在决定类文档中搜索
  void _searchDecision(String keyword) {
    for (int i = 0; i < textContent.length; i++) {
      final item = textContent[i];
      final content = '${item['seq'] ?? ''}\n${item['content'] ?? ''}';
      if (content.contains(keyword)) {
        final numStr = (i + 1).toString();
        _searchResults.add(numStr);
        _highlightedArticleNums.add(numStr);
      }
    }
  }

  /// 在法律类文档中搜索
  void _searchLaw(String keyword) {
    int counter = 1;
    for (var part in textContent) {
      for (var chapter in part['chapters'] ?? []) {
        for (var section in chapter['sections'] ?? []) {
          for (var article in section['articles'] ?? []) {
            final content = '${article['article'] ?? ''}\n${article['content'] ?? ''}';
            if (content.contains(keyword)) {
              final numStr = counter.toString();
              _searchResults.add(numStr);
              _highlightedArticleNums.add(numStr);
            }
            counter++;
          }
        }
      }
    }
  }

  /// 导航到上一个/下一个搜索结果
  void _goToResult(int delta) {
    if (_searchResults.isEmpty) return;
    setState(() {
      _currentHighlightIndex = (_currentHighlightIndex + delta + _searchResults.length) % _searchResults.length;
    });
    scrollToArticle(_searchResults[_currentHighlightIndex]);
  }

  // ------------------------ UI交互状态控制 ------------------------

  /// 切换底部导航栏可见性
  void _toggleBottomBar() => setState(() {
    _showBottomBar = !_showBottomBar;
    if (!_showBottomBar) _showSettingsPanel = false;
  });

  /// 切换设置面板可见性
  void _toggleSettingsPanel() => setState(() {
    _showSettingsPanel = !_showSettingsPanel;
    if (_showSettingsPanel) _showBottomBar = true;
  });

  // ------------------------ 内容构建辅助方法 ------------------------
  /// 格式化条文内容，给每行前面加两个空格
  String _formatContent(String content) {
    // 如果内容为空，直接返回
    if (content.trim().isEmpty) {
      return content;
    }

    // 将内容按换行符拆分为行
    List<String> lines = content.split('\n');

    // 在每一行的开头加上两个空格
    List<String> formattedLines = lines.map((line) {
      return '　　$line'; // 加两个空格
    }).toList();

    // 将处理后的行重新合并为一个字符串
    return formattedLines.join('\n');
  }

  /// 构建标题组件
  Widget _buildTitle(String text, double size, FontWeight weight) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: TextStyle(fontSize: size, fontWeight: weight, color: Theme.of(context).textTheme.bodyLarge?.color),
      ),
    );
  }

  /// 构建条文卡片（通用）
  Widget _buildArticleCard({required AppSettings appSettings, required String title, required String content, required bool isHighlighted, required bool isFavorited, required int globalPosition}) {
    return Container(
      key: _articleKeys[globalPosition.toString()],
      margin: const EdgeInsets.only(bottom: 12),
      decoration: isHighlighted ? BoxDecoration(color: Colors.yellow.withValues(alpha: 1)) : null,
      child: Slidable(
        // 左滑操作
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.43, // 保持整体宽度不变
          children: [
            // 收藏按钮
            SlidableAction(
              icon: isFavorited ? Icons.favorite : Icons.favorite_border,
              label: isFavorited ? '取消' : '收藏',
              backgroundColor: isFavorited ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
              // 移除按钮间的间距
              spacing: 0,
              // 添加圆角
              borderRadius: BorderRadius.circular(12),
              onPressed: (_) => _toggleFavoriteArticle(globalPosition),
            ),
            // 分享按钮
            SlidableAction(
              icon: Icons.copy,
              label: '复制',
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              // 移除按钮间的间距
              spacing: 0,
              // 添加圆角
              borderRadius: BorderRadius.circular(12),
              onPressed: (_) {
                _copyToClipboard(context, content);
              },
            ),
          ],
        ),
        // 条文内容
        child: Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, // 确保’第x条‘和红心图标分别在两端
                  children: [
                    // '第x条'
                    Text(
                      title,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: appSettings.fontSize + 1, color: appSettings.isDarkMode ? Colors.white : Colors.black),
                    ),
                    // 红心图标
                    if (isFavorited)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Icon(Icons.favorite, color: Colors.red, size: appSettings.fontSize * 1.1),
                      ),
                  ],
                ),
                // 为下方预留空间
                const SizedBox(height: 4),
                // 条目内容
                Text(_formatContent(content), style: TextStyle(fontSize: appSettings.fontSize)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 构建决定类文档内容
  Widget _buildDecisionContent(AppSettings appSettings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 文档标题
        Text(
          documentInfo['title'] ?? widget.lawName,
          style: TextStyle(fontSize: appSettings.fontSize + 4, fontWeight: FontWeight.bold),
        ),

        // 正文内容
        for (int i = 0; i < textContent.length; i++)
          _buildArticleCard(
            //
            appSettings: appSettings,
            title: textContent[i]['seq'] ?? '',
            content: textContent[i]['content'] ?? '',
            isHighlighted: _highlightedArticleNums.contains((i + 1).toString()),
            isFavorited: _isArticleFavorited(i + 1),
            globalPosition: i + 1,
          ),
      ],
    );
  }

  /// 构建法律类文档内容
  Widget _buildLawContent(AppSettings appSettings) {
    int globalCounter = 1;

    // 格式化标题（拼接编号和名称）
    String formatTitle(String? number, String name) => (number == null || number.isEmpty) ? name : '$number $name';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 文档标题
        Text(
          documentInfo['title'] ?? widget.lawName,
          style: TextStyle(fontSize: appSettings.fontSize + 4, fontWeight: FontWeight.bold),
        ),

        // 遍历法律结构
        for (var part in textContent) ...[
          // 编标题
          if (part['part']?['part_name'] != null && part['part']['part_name'].isNotEmpty) _buildTitle(formatTitle(part['part']['part_num'], part['part']['part_name']), appSettings.fontSize + 3, FontWeight.bold),

          for (var chapter in part['chapters'] ?? []) ...[
            // 章标题
            if (chapter['chapter']?['chapter_name'] != null && chapter['chapter']['chapter_name'].isNotEmpty) _buildTitle(formatTitle(chapter['chapter']['chapter_num'], chapter['chapter']['chapter_name']), appSettings.fontSize + 2, FontWeight.w600),

            for (var section in chapter['sections'] ?? []) ...[
              // 节标题
              if (section['section']?['section_name'] != null && section['section']['section_name'].isNotEmpty) _buildTitle(formatTitle(section['section']['section_num'], section['section']['section_name']), appSettings.fontSize + 1, FontWeight.w500),

              // 条文内容
              for (var article in section['articles'] ?? [])
                _buildArticleCard(
                  //
                  appSettings: appSettings,
                  title: article['article'] ?? '',
                  content: article['content'] ?? '',
                  isHighlighted: _highlightedArticleNums.contains(globalCounter.toString()),
                  isFavorited: _isArticleFavorited(globalCounter),
                  globalPosition: globalCounter++,
                ),
            ],
          ],
        ],
      ],
    );
  }

  // ------------------------ 主UI构建 ------------------------

  @override
  Widget build(BuildContext context) {
    final appSettings = Provider.of<AppSettings>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lawName),
        actions: [
          // 目录按钮（仅法律类文档显示）
          if (docType == 'law' && !isLoading)
            IconButton(
              icon: const Icon(Icons.list),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => LawCatalogDialog(textContent: textContent, fontSize: appSettings.fontSize, isDarkMode: appSettings.isDarkMode, onJumpToArticle: scrollToArticle),
              ),
            ),
        ],
      ),
      backgroundColor: appSettings.isDarkMode ? Colors.grey[900] : Colors.white,
      body: Stack(
        children: [
          // 主内容区域
          Row(
            children: [
              // 法律文本内容
              Expanded(
                child: GestureDetector(
                  onTap: _toggleBottomBar,
                  behavior: HitTestBehavior.opaque,
                  child: isLoading ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(controller: _scrollController, padding: const EdgeInsets.all(16), child: docType == 'decision' ? _buildDecisionContent(appSettings) : _buildLawContent(appSettings)),
                ),
              ),

              // 右侧边滑动栏
              if (_totalArticles > 0) TextSidebar(scrollController: _scrollController, articleKeys: _articleKeys, currentNumStr: _currentNumStr, totalArticles: _totalArticles, isDarkMode: appSettings.isDarkMode, onJumpToArticle: scrollToArticle),
            ],
          ),

          // 文内搜索栏
          if (_showSearchBar)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: InlineSearchBar(controller: _searchController, onChanged: _onSearch, onClose: _toggleSearchBar, currentIndex: _searchResults.isEmpty ? 0 : _currentHighlightIndex, totalCount: _searchResults.length, onPrevious: () => _goToResult(-1), onNext: () => _goToResult(1)),
            ),
        ],
      ),

      // 底部导航栏
      bottomNavigationBar: _showBottomBar
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 设置面板
                if (_showSettingsPanel) SettingsPanel(bottomPadding: MediaQuery.of(context).padding.bottom),

                // 导航栏按钮
                BottomNavigationBar(
                  items: const [
                    BottomNavigationBarItem(icon: Icon(Icons.search), label: '文内搜索'),
                    BottomNavigationBarItem(icon: Icon(Icons.settings), label: '设置'),
                  ],
                  onTap: (index) {
                    if (index == 0) {
                      _toggleSearchBar();
                    } else if (index == 1) {
                      _toggleSettingsPanel();
                    }
                  },
                ),
              ],
            )
          : null,
    );
  }
}
