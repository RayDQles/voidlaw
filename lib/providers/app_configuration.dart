import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings with ChangeNotifier {
  // —— 显示与主题 ——
  double _fontSize = 14.0;
  bool _isDarkMode = false;

  // —— 用户信息 ——
  int? _userId;
  String? _username;
  String? _avatarBase64;
  bool _isLoggedIn = false;

  bool _notificationsEnabled = true;
  bool _favoriteUpdatesEnabled = true;

  // —— SharedPreferences Keys ——
  static const String _fontSizeKey = 'font_size';
  static const String _isDarkModeKey = 'is_dark_mode';
  static const String _userIdKey = 'user_id';
  static const String _usernameKey = 'username';
  static const String _avatarKey = 'avatarBase64';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _favoriteUpdatesEnabledKey = 'favorite_updates_enabled';

  // —— Getters ——
  double get fontSize => _fontSize; //
  bool get isDarkMode => _isDarkMode; //
  int? get userId => _userId; //
  String? get username => _username; //
  String? get avatarBase64 => _avatarBase64; //
  bool get isLoggedIn => _isLoggedIn; //
  bool get notificationsEnabled => _notificationsEnabled; //
  bool get favoriteUpdatesEnabled => _favoriteUpdatesEnabled; //
  bool get canShowFavoriteNotifications => _notificationsEnabled && _favoriteUpdatesEnabled; //

  /// 初始化设置（启动时调用）
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _fontSize = prefs.getDouble(_fontSizeKey) ?? 14.0;
    _isDarkMode = prefs.getBool(_isDarkModeKey) ?? false;
    _userId = prefs.getInt(_userIdKey);
    _username = prefs.getString(_usernameKey);
    _avatarBase64 = prefs.getString(_avatarKey);
    _isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;
    _notificationsEnabled = prefs.getBool(_notificationsEnabledKey) ?? true;
    _favoriteUpdatesEnabled = prefs.getBool(_favoriteUpdatesEnabledKey) ?? true;

    notifyListeners();
  }

  /// 字号修改
  Future<void> setFontSize(double size) async {
    _fontSize = size;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontSizeKey, size);
    notifyListeners();
  }

  /// 暗黑模式切换
  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isDarkModeKey, _isDarkMode);
    notifyListeners();
  }

  /// 通知开关
  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsEnabledKey, enabled);
    notifyListeners();
  }

  /// 收藏更新提醒开关
  Future<void> setFavoriteUpdatesEnabled(bool enabled) async {
    _favoriteUpdatesEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_favoriteUpdatesEnabledKey, enabled);
    notifyListeners();
  }

  /// 登录
  Future<void> login({
    //
    required int userId,
    required String username,
    String? avatarBase64,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    // 标记为已登录
    _isLoggedIn = true;
    await prefs.setBool(_isLoggedInKey, true);

    // 写入用户id
    _userId = userId;
    await prefs.setInt(_userIdKey, userId);

    // 写入用户名
    await prefs.setString(_usernameKey, username);
    _username = username;

    // 如有头像
    if (avatarBase64 != null) {
      await prefs.setString(_avatarKey, avatarBase64);
      _avatarBase64 = avatarBase64;
    }

    notifyListeners();
  }

  /// 登出
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, false);
    await prefs.remove(_userIdKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_avatarKey);

    // 清理与登录相关的数据
    _isLoggedIn = false;
    _userId = null;
    _username = null;
    _avatarBase64 = null;
    notifyListeners();
  }

  /// 修改头像
  Future<void> updateAvatar(String base64) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_avatarKey, base64);
    _avatarBase64 = base64;
    notifyListeners();
  }
}
