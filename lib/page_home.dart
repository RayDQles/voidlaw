import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

import 'api.dart';
import '../providers/app_settings.dart';
import 'buttons/law_search.dart';
import 'buttons/qr_scan.dart';
import 'providers/favorite_provider.dart';
import 'full_text/page_fulltext.dart';
import 'page_favorites.dart';
import 'account/page_account.dart';
import 'account/page_login.dart';
import 'buttons/total_settings.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  bool isLoading = false; // 加载状态
  String errorMsg = ''; // 错误信息
  static const int limit = 10; // 每次加载的条目数
  static const int timeoutDuration = 10; // 超时时间，单位：秒

  // 为每个分类创建独立的 ScrollController
  final Map<String, ScrollController> _scrollControllers = {};
  final Map<String, double> _scrollPositions = {};
  final Map<String, RefreshIndicatorState?> _refreshIndicators = {};

  // 所有分类的法律数据
  Map<String, List<Map<String, dynamic>>> allLawsData = {};

  // 每个分类的数据加载状态（是否正在加载）
  Map<String, bool> categoryLoadingState = {'宪法': false, '法律法规': false, '行政法规': false, '监察法规': false, '司法解释': false, '地方性法规': false};

  // 每个分类已加载的条目数
  Map<String, int> loadedDataCount = {'宪法': 0, '法律法规': 0, '行政法规': 0, '监察法规': 0, '司法解释': 0, '地方性法规': 0};

  // 分类列表
  List<String> categories = ['宪法', '法律法规', '行政法规', '监察法规', '司法解释', '地方性法规'];

  // 当前选中的分类
  String selectedCategory = '宪法';

  @override
  void initState() {
    super.initState();
    for (var category in categories) {
      _scrollControllers[category] = ScrollController()
        ..addListener(() {
          // 更新当前位置
          _scrollPositions[category] = _scrollControllers[category]!.position.pixels;

          // 添加滚动到底部加载更多
          if (_scrollControllers[category]!.position.pixels == _scrollControllers[category]!.position.maxScrollExtent) {
            if (!categoryLoadingState[category]!) {
              fetchLawsForCategory(category);
            }
          }
        });
      // 初始化滚动位置
      _scrollPositions[category] = 0.0;
      // 初始化刷新指示器状态
      _refreshIndicators[category] = null;
    }
    fetchLawsForCategory(selectedCategory);
  }

  @override
  void dispose() {
    // 释放所有分类的 ScrollController
    _scrollControllers.forEach((key, controller) {
      controller.dispose();
    });
    super.dispose();
  }

  // 下拉刷新方法
  Future<void> _handleRefresh(String category) async {
    setState(() {
      loadedDataCount[category] = 0;
      allLawsData[category]?.clear();
      errorMsg = '';
    });

    // 保存当前滚动位置
    if (_scrollControllers[category]?.hasClients ?? false) {
      _scrollPositions[category] = _scrollControllers[category]!.position.pixels;
    }

    await fetchLawsForCategory(category);

    // 刷新后跳转到顶部
    if (_scrollControllers[category]?.hasClients ?? false) {
      _scrollControllers[category]!.jumpTo(0.0);
      _scrollPositions[category] = 0.0;
    }
  }

  // 加载指定分类的数据
  Future<void> fetchLawsForCategory(String category) async {
    if (categoryLoadingState[category] == true) return; // 如果正在加载数据，避免重复请求

    setState(() {
      categoryLoadingState[category] = true; // 设置为加载中
    });

    try {
      final response = await http
          .get(Uri.parse(getApiUrlForCategory(category, loadedDataCount[category]!)))
          .timeout(
            Duration(seconds: timeoutDuration),
            onTimeout: () {
              throw Exception("请求$category数据超时");
            },
          );

      if (response.statusCode == 200) {
        final List<dynamic> list = json.decode(response.body);

        // 提取所有法律的 name 字段，确保转换为 List<String>
        List<Map<String, dynamic>> laws = List<Map<String, dynamic>>.from(list);

        setState(() {
          if (loadedDataCount[category]! > 0 && allLawsData[category] != null) {
            // 如果不是第一次加载，拼接新数据
            allLawsData[category]!.addAll(laws);
          } else {
            // 如果是第一次加载，初始化数据
            allLawsData[category] = laws;
          }
          loadedDataCount[category] = loadedDataCount[category]! + limit; // 每次新加载limit条数据
        });
      } else {
        setState(() {
          errorMsg = '请求$category失败，状态码：${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        errorMsg = '请求异常: $e';
      });
    } finally {
      setState(() {
        categoryLoadingState[category] = false; // 加载完成
      });
    }
  }

  // 获取某个分类的API URL
  String getApiUrlForCategory(String category, int skipCount) {
    switch (category) {
      case '宪法':
        return '$xfflAPI?start=$skipCount&limit=$limit';
      case '法律法规':
        return '$flfgAPI?start=$skipCount&limit=$limit';
      case '行政法规':
        return '$xzfgAPI?start=$skipCount&limit=$limit';
      case '监察法规':
        return '$jcfgAPI?start=$skipCount&limit=$limit';
      case '司法解释':
        return '$sfjsAPI?start=$skipCount&limit=$limit';
      case '地方性法规':
        return '$dfxfgAPI?start=$skipCount&limit=$limit';
      default:
        return '';
    }
  }

  // 切换分类
  void onCategoryTap(String category) {
    if (selectedCategory == category) return;

    // 保存当前分类的滚动位置
    if (_scrollControllers[selectedCategory]?.hasClients ?? false) {
      _scrollPositions[selectedCategory] = _scrollControllers[selectedCategory]!.position.pixels;
    }

    setState(() {
      selectedCategory = category;
      errorMsg = '';
      // 仅当分类未加载过时才重置计数
      if (allLawsData[category] == null) {
        loadedDataCount[category] = 0;
      }
    });

    // 延迟执行以确保ListView已构建
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollControllers[category]?.hasClients ?? false) {
        final maxScroll = _scrollControllers[category]!.position.maxScrollExtent;
        final targetPosition = _scrollPositions[category]!.clamp(0.0, maxScroll);
        _scrollControllers[category]!.jumpTo(targetPosition);
      }

      // 仅当分类未加载过或数据为空时加载
      if (allLawsData[category] == null || allLawsData[category]!.isEmpty) {
        fetchLawsForCategory(category);
      }
    });
  }

  // 请求失败时的重试按钮
  void retryLoadData() {
    setState(() {
      errorMsg = ''; // 清除错误信息
    });
    fetchLawsForCategory(selectedCategory); // 重试加载数据
  }

  // 底部导航点击事件
  void _onNavBarTap(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  // 登录成功后的操作
  Future<void> _handleLoginSuccess() async {
    final appSettings = Provider.of<AppSettings>(context, listen: false);
    await appSettings.loadSettings();
    await context.read<FavoriteManager>().setUserId(appSettings.userId!);

    if (!mounted) return;
    setState(() {}); // 更新状态
  }

  // 注册成功后的操作
  Future<void> _handleRegisterSuccess(String result) async {
    final Map<String, dynamic> data = jsonDecode(result);
    final int userId = data['userid'];
    final String username = data['username'];
    final String? avatarBase64 = data['avatar'];

    final appSettings = Provider.of<AppSettings>(context, listen: false);
    await appSettings.login(userId: userId, username: username, avatarBase64: avatarBase64);

    if (!mounted) return;
    setState(() {}); // 更新状态
  }

  // 构建 AppBar
  AppBar _buildAppBar() {
    final theme = Theme.of(context);

    if (_currentIndex == 0) {
      return AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE9E4F0), // 淡紫色（#E9E4F0）
                Color(0xFFD3CCE3), // 浅紫色（#D3CCE3）
              ],
            ),
          ),
        ),
        title: GestureDetector(
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const LawSearchPage()));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.inputDecorationTheme.fillColor ?? theme.cardColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: theme.hintColor),
                const SizedBox(width: 8),
                Text('点击搜索法律内容', style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
              ],
            ),
          ),
        ),
      );
    } else if (_currentIndex == 1) {
      return AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE9E4F0), // 淡紫色（#E9E4F0）
                Color(0xFFD3CCE3), // 浅紫色（#D3CCE3）
              ],
            ),
          ),
        ),
        title: null,
        centerTitle: true,
        elevation: 1,
      );
    } else if (_currentIndex == 2) {
      return AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE9E4F0), // 淡紫色（#E9E4F0）
                Color(0xFFD3CCE3), // 浅紫色（#D3CCE3）
              ],
            ),
          ),
        ),
        centerTitle: true,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: '扫码二维码',
            onPressed: () async {
              final result = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const QRScannerPage()));
              if (!mounted) return;
              if (result != null && result.isNotEmpty) {
                final appSettings = context.read<AppSettings>();
                if (appSettings.notificationsEnabled) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('扫码结果：$result')));
                }
              }
            },
          ),
          IconButton(
            icon: Icon(context.watch<AppSettings>().isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: '切换主题',
            onPressed: () {
              context.read<AppSettings>().toggleDarkMode();
            },
          ),
        ],
      );
    } else {
      return AppBar(title: null, centerTitle: true, elevation: 1);
    }
  }

  // 主页的主体内容
  Widget _buildBody(bool isLoggedIn, String? username) {
    switch (_currentIndex) {
      case 0:
        return _buildHomeContent();
      case 1:
        return const FavoritesPage();
      case 2:
        return AccountPage(
          onLogin: () async {
            final loggedIn = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const LoginPage()));
            if (loggedIn == true) {
              await _handleLoginSuccess();
            }
          },
          onRegisterSuccess: _handleRegisterSuccess,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  // 主页内容构建
  Widget _buildHomeContent() {
    final favoriteManager = Provider.of<FavoriteManager>(context);

    return Column(
      children: [
        // 类别栏
        _buildCategoryList(),

        // 加载中的占位
        if (isLoading && (allLawsData[selectedCategory]?.isEmpty ?? true)) const Expanded(child: Center(child: CircularProgressIndicator())),

        // 错误信息
        if (errorMsg.isNotEmpty)
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(errorMsg, style: TextStyle(color: Colors.red, fontSize: 16)),
                SizedBox(height: 10),
                ElevatedButton(onPressed: retryLoadData, child: Text("点击重试")),
              ],
            ),
          ),

        // 法律列表（包含下拉刷新）
        if (!isLoading && errorMsg.isEmpty)
          Expanded(
            child: RefreshIndicator(
              key: _refreshIndicators[selectedCategory] != null ? ValueKey(selectedCategory) : null,
              onRefresh: () => _handleRefresh(selectedCategory),
              child: NotificationListener<ScrollNotification>(
                onNotification: (scrollNotification) {
                  if (scrollNotification is ScrollUpdateNotification && scrollNotification.metrics.pixels == scrollNotification.metrics.maxScrollExtent) {
                    if (!categoryLoadingState[selectedCategory]!) {
                      fetchLawsForCategory(selectedCategory);
                    }
                  }
                  return false;
                },
                child: _buildLawListView(favoriteManager),
              ),
            ),
          ),
      ],
    );
  }

  // 构建分类栏
  Widget _buildCategoryList() {
    return Container(
      height: 52,
      padding: const EdgeInsets.only(bottom: 0),
      child: Column(
        children: [
          // 分类标签
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: List.generate(categories.length, (index) {
                bool isSelected = selectedCategory == categories[index];
                return GestureDetector(
                  onTap: () => onCategoryTap(categories[index]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          categories[index],
                          style: TextStyle(
                            color: isSelected
                                // 如果选中就是是蓝色
                                ? Color.fromRGBO(0, 122, 255, 1.0)
                                // 如果未选中，暗黑模式为浅白色，亮模式为黑色
                                : (context.watch<AppSettings>().isDarkMode ? Colors.white70 : Colors.black),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // 构建法律列表视图
  Widget _buildLawListView(FavoriteManager favoriteManager) {
    if (allLawsData[selectedCategory] == null || allLawsData[selectedCategory]!.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          const Center(child: Text("暂无数据，下拉刷新")),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollControllers[selectedCategory],
      padding: const EdgeInsets.only(top: 0.0, left: 16.0, right: 16.0, bottom: 16.0),
      itemCount: (allLawsData[selectedCategory]?.length ?? 0) + 1,
      separatorBuilder: (context, index) => const Divider(),
      itemBuilder: (context, index) {
        if (index == (allLawsData[selectedCategory]?.length ?? 0)) {
          return categoryLoadingState[selectedCategory]! ? const Center(child: CircularProgressIndicator()) : const SizedBox.shrink();
        }

        var law = allLawsData[selectedCategory]![index];
        String lawType = law['category'].toString();
        String lawId = law['id'].toString();
        String lawName = law['name'].toString();
        String lawLevel = law['law_level'].toString();
        String publisher = (law['org'] ?? '未知发布者').toString();
        String pubDate = (law['pub_date'] ?? '未知年份').toString();
        String startDate = law['start_date'].toString();
        String statusCode = law['status_code'].toString();

        final isFavorite = favoriteManager.isLawFavorited(
          //
          lawId: lawId,
          lawType: lawType,
          lawName: lawName,
          lawLevel: lawLevel,
          publisher: publisher,
          pubDate: pubDate,
        );

        Color? backgroundColor;
        String validStatus;

        if (statusCode == '7') {
          backgroundColor = Colors.blue;
          validStatus = '正式决定';
        } else if (statusCode == '3') {
          if (DateTime.now().isBefore(DateTime.parse(startDate))) {
            backgroundColor = Colors.grey;
            validStatus = '尚未生效';
          } else {
            backgroundColor = Colors.green;
            validStatus = '现行生效';
          }
        } else if (statusCode == '1') {
          backgroundColor = Colors.green;
          validStatus = '现行生效';
        } else if (statusCode == '5') {
          backgroundColor = Colors.yellow[200];
          validStatus = '现已修改';
        } else if (statusCode == '9') {
          backgroundColor = Colors.red;
          validStatus = '现已废弃';
        } else {
          backgroundColor = Colors.pink;
          validStatus = '测试';
        }

        Widget validWidget = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: backgroundColor, borderRadius: BorderRadius.circular(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min, // 使Column的高度根据内容自适应
            children: validStatus.split('').map((char) {
              return Text(
                char,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                textAlign: TextAlign.center, // 保证文字居中对齐
              );
            }).toList(),
          ),
        );

        return Slidable(
          key: ValueKey(lawName),
          endActionPane: ActionPane(
            motion: const DrawerMotion(),
            extentRatio: 0.25,
            children: [
              SlidableAction(
                icon: isFavorite ? Icons.favorite_border : Icons.favorite,
                label: isFavorite ? '取消' : '收藏',
                backgroundColor: isFavorite ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
                borderRadius: BorderRadius.circular(12),
                // 添加圆角
                onPressed: (_) async {
                  final appSettings = context.read<AppSettings>();
                  if (!appSettings.isLoggedIn) {
                    if (appSettings.notificationsEnabled) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先登录以收藏法律')));
                    }
                    return;
                  }
                  if (isFavorite) {
                    await favoriteManager.removeFavoriteLaw(lawId: lawId, lawType: selectedCategory, lawName: lawName, lawLevel: lawLevel, publisher: publisher, pubDate: pubDate);
                  } else {
                    await favoriteManager.addFavoriteLaw(lawId: lawId, lawType: selectedCategory, lawName: lawName, lawLevel: lawLevel, publisher: publisher, pubDate: pubDate);
                  }
                  if (context.mounted) {
                    setState(() {});
                    if (appSettings.canShowFavoriteNotifications) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isFavorite ? '已取消收藏：$lawName' : '已收藏：$lawName')),
                      );
                    }
                  }
                },
              ),
            ],
          ),
          child: Row(
            children: [
              validWidget,
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 8.0),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          lawName,
                          style: TextStyle(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.visible, // 保证内容不被截断
                        ),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lawLevel, style: TextStyle(color: Colors.blue)),
                      Text('公布日期：$pubDate', style: TextStyle(fontStyle: FontStyle.italic)),
                      Text('制定机关：$publisher', style: TextStyle(fontStyle: FontStyle.italic)),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isFavorite) const Icon(Icons.favorite, color: Colors.red, size: 16),
                      const Icon(Icons.arrow_forward_ios, size: 16),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LawFullTextPage(lawType: selectedCategory, lawId: lawId, lawName: lawName),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appSettings = context.watch<AppSettings>();
    final isLoggedIn = appSettings.isLoggedIn;
    final username = appSettings.username;

    return Scaffold(
      drawer: _currentIndex == 2 ? const SettingsDrawer() : null,
      appBar: _buildAppBar(),
      body: _buildBody(isLoggedIn, username),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onNavBarTap,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: '主页'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: '收藏夹'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: '我的'),
        ],
      ),
    );
  }
}
