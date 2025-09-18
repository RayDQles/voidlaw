import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../api.dart';
import 'app_configuration.dart';

class FavoriteManager extends ChangeNotifier {
  final AppSettings appSettings;

  FavoriteManager({required this.appSettings});

  int? get _userId => appSettings.userId;

  // 收藏缓存：结构化存储
  List<Map<String, dynamic>> _favoriteLaws = [];
  List<Map<String, dynamic>> _favoriteArticles = [];

  List<Map<String, dynamic>> get favoriteLaws => _favoriteLaws;

  List<Map<String, dynamic>> get favoriteArticles => _favoriteArticles;

  Future<void> setUserId(int userId) async {
    await fetchFavoriteLaws(); // 从后端加载法律收藏
    await fetchFavoriteArticles(); // 从后端加载条文收藏
    notifyListeners();
  }

  void clearFavorites() {
    _favoriteLaws.clear();
    _favoriteArticles.clear();
    notifyListeners();
  }

  // ---------- 整部法律 ----------

  Future<void> addFavoriteLaw({
    //
    required String lawId,
    required String lawType,
    required String lawName,
    required String lawLevel,
    required String publisher,
    required String pubDate,
  }) async {
    if (_userId == null) return;
    try {
      final response = await http.post(
        Uri.parse(addFavoriteLawAPI),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          //
          'user_id': _userId.toString(),
          'law_id': lawId.toString(),
          'law_type': lawType.toString(),
          'law_name': lawName.toString(),
          'law_level': lawLevel.toString(),
          'publisher': publisher.toString(),
          'pub_date': pubDate.toString(),
        },
      );
      if (response.statusCode == 200) {
        _favoriteLaws.add(<String, String>{
          //
          'law_id': lawId.toString(),
          'law_type': lawType.toString(),
          'law_name': lawName.toString(),
          'law_level': lawLevel.toString(),
          'publisher': publisher.toString(),
          'pub_date': pubDate.toString()
        });
        notifyListeners();
      }
    } catch (e) {
      debugPrint('添加收藏法律失败: $e');
    }
  }

  Future<void> removeFavoriteLaw({
    //
    required String lawId,
    required String lawType,
    required String lawName,
    required String lawLevel,
    required String publisher,
    required String pubDate,
  }) async {
    if (_userId == null) return;
    try {
      final response = await http.post(
        Uri.parse(removeFavoriteLawAPI),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          //
          'user_id': _userId.toString(),
          'law_id': lawId.toString(),
          'law_type': lawType.toString(),
          'law_name': lawName.toString(),
          'law_level': lawLevel.toString(),
          'publisher': publisher.toString(),
          'pub_date': pubDate.toString(),
        },
      );
      if (response.statusCode == 200) {
        _favoriteLaws.removeWhere(
          (favoriteLaw) =>
              favoriteLaw['law_id'].toString() == lawId.toString() &&
              favoriteLaw['law_type'].toString() == lawType.toString() &&
              favoriteLaw['law_name'].toString() == lawName.toString() &&
              favoriteLaw['law_level'].toString() == lawLevel.toString() &&
              favoriteLaw['publisher'].toString() == publisher.toString() &&
              favoriteLaw['pub_date'].toString() == pubDate.toString(),
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('移除收藏法律失败: $e');
    }
  }

  Future<void> clearFavoriteLaws() async {
    if (_userId == null) return;
    try {
      final response = await http.delete(Uri.parse('$clearFavoriteLawsAPI?user_id=$_userId'));
      if (response.statusCode == 200) {
        _favoriteLaws.clear();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('清空收藏法律失败: $e');
    }
  }

  Future<void> fetchFavoriteLaws() async {
    if (_userId == null) return;
    try {
      final response = await http.get(Uri.parse(getFavoriteLawsAPI(_userId!)));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _favoriteLaws = List<Map<String, dynamic>>.from(data['favorite_laws'])
            .map(
              (law) => {
                //
                'law_id': law['law_id'].toString(),
                'law_type': law['law_type'].toString(),
                'law_name': law['law_name'].toString(),
                'law_level': law['law_level'].toString(),
                'publisher': law['publisher'].toString(),
                'pub_date': law['pub_date'].toString(),
              },
            )
            .toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('获取收藏法律失败: $e');
    }
  }

  bool isLawFavorited({
    //
    required String lawId,
    required String lawType,
    required String lawName,
    required String lawLevel,
    required String publisher,
    required String pubDate,
  }) {
    return _favoriteLaws.any(
      (favoriteLaw) =>
          //
          favoriteLaw['law_id'].toString() == lawId.toString() &&
          favoriteLaw['law_type'].toString() == lawType.toString() &&
          favoriteLaw['law_name'].toString() == lawName.toString() &&
          favoriteLaw['law_level'].toString() == lawLevel.toString() &&
          favoriteLaw['publisher'].toString() == publisher.toString() &&
          favoriteLaw['pub_date'].toString() == pubDate.toString(),
    );
  }

  // ---------- 条文 ----------

  Future<void> addFavoriteArticle({
    //
    required String lawId,
    required String lawType,
    required String lawName,
    required String lawLevel,
    required String publisher,
    required String pubDate,
    required int articleNumber,
  }) async {
    if (_userId == null) return;
    try {
      final response = await http.post(
        Uri.parse(addFavoriteArticleAPI),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          //
          'user_id': _userId.toString(),
          'law_id': lawId.toString(),
          'law_type': lawType.toString(),
          'law_name': lawName.toString(),
          'law_level': lawLevel.toString(),
          'publisher': publisher.toString(),
          'pub_date': pubDate.toString(),
          'article_number': articleNumber.toString(),
        },
      );
      if (response.statusCode == 200) {
        _favoriteArticles.add({
          'law_id': lawId.toString(), //
          'law_type': lawType.toString(),
          'law_name': lawName.toString(),
          'law_level': lawLevel.toString(),
          'publisher': publisher.toString(),
          'pub_date': pubDate.toString(),
          'article_number': articleNumber,
        });
        notifyListeners();
      }
    } catch (e) {
      debugPrint('添加收藏条文失败: $e');
    }
  }

  Future<void> removeFavoriteArticle({required String lawId, required String lawType, required String lawName, required String lawLevel, required String publisher, required String pubDate, required int articleNumber}) async {
    if (_userId == null) return;
    try {
      final response = await http.post(
        Uri.parse(removeFavoriteArticleAPI),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          //
          'user_id': _userId.toString(),
          'law_id': lawId.toString(),
          'law_type': lawType.toString(),
          'law_name': lawName.toString(),
          'law_level': lawLevel.toString(),
          'publisher': publisher.toString(),
          'pub_date': pubDate.toString(),
          'article_number': articleNumber.toString(),
        },
      );
      if (response.statusCode == 200) {
        _favoriteArticles.removeWhere(
          (favoriteArticle) =>
              favoriteArticle['law_id'].toString() == lawId.toString() &&
              favoriteArticle['law_type'].toString() == lawType.toString() &&
              favoriteArticle['law_name'].toString() == lawName.toString() &&
              favoriteArticle['law_level'].toString() == lawLevel.toString() &&
              favoriteArticle['publisher'].toString() == publisher.toString() &&
              favoriteArticle['pub_date'].toString() == pubDate.toString() &&
              favoriteArticle['article_number'].toString() == articleNumber.toString(),
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('移除收藏条文失败: $e');
    }
  }

  Future<void> clearFavoriteArticles() async {
    if (_userId == null) return;
    try {
      final response = await http.delete(Uri.parse('$clearFavoriteArticlesAPI?user_id=$_userId'));
      if (response.statusCode == 200) {
        _favoriteArticles.clear();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('清空收藏条文失败: $e');
    }
  }

  Future<void> fetchFavoriteArticles() async {
    if (_userId == null) return;
    try {
      final response = await http.get(Uri.parse(getFavoriteArticlesAPI(_userId!)));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _favoriteArticles = List<Map<String, dynamic>>.from(data['favorite_articles'])
            .map(
              (a) => {
                'law_id': a['law_id'].toString(),
                'law_type': a['law_type'].toString(),
                'law_name': a['law_name'].toString(),
                'law_level': a['law_level'].toString(),
                'publisher': a['publisher'].toString(),
                'pub_date': a['pub_date'].toString(),
                'article_number': a['article_number'] is int
                    ? a['article_number'] //
                    : int.tryParse(a['article_number'].toString()) ?? -1, //
              },
            )
            .toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('获取收藏条文失败: $e');
    }
  }

  bool isArticleFavorited(
    //
    String lawType,
    String lawId,
    int articleNumber,
  ) {
    return _favoriteArticles.any(
      (favoriteArticle) =>
          favoriteArticle['law_type'].toString() == lawType.toString() && //
          favoriteArticle['law_id'].toString() == lawId.toString() &&
          favoriteArticle['article_number'].toString() == articleNumber.toString(),
    );
  }
}
