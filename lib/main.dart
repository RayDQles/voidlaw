import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'page_splash.dart';
import 'providers/app_configuration.dart';
import 'providers/favorite_provider.dart';

void main() async {
  // 确保插件绑定初始化
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化设置（提前加载避免UI闪烁）
  final appSettings = AppSettings();
  await appSettings.loadSettings();

  // 初始化收藏管理器，并在已登录时加载收藏缓存
  final favoriteManager = FavoriteManager(appSettings: appSettings);
  if (appSettings.isLoggedIn && appSettings.userId != null) {
    await favoriteManager.setUserId(appSettings.userId!);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppSettings>(create: (_) => appSettings),
        ChangeNotifierProvider<FavoriteManager>(create: (_) => favoriteManager),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appSettings = Provider.of<AppSettings>(context);

    return MaterialApp(
      title: '法律条文查询',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.light,
        textTheme: TextTheme(bodyMedium: TextStyle(fontSize: appSettings.fontSize)),
      ),
      darkTheme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark,
        textTheme: TextTheme(bodyMedium: TextStyle(fontSize: appSettings.fontSize)),
      ),
      themeMode: appSettings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      debugShowCheckedModeBanner: false,
      home: const SplashPage(),
    );
  }
}
