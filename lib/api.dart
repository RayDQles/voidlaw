// const String serverAddress = '47.115.45.91'; // 服务器公网ip
// const String serverDomain = 'voidlaw.com';
const String serverAddress = '10.0.2.2'; //测试用ip

const int serverPort = 8001;

const String baseUrl = 'http://$serverAddress:$serverPort';
// const String baseUrl = 'http://$serverDomain:$serverPort';

/// 根目录，测试用
const String rootAPI = '$baseUrl/';

/// ---------- 法律相关 ----------
const String xfflAPI = '$baseUrl/laws/xffl';
const String flfgAPI = '$baseUrl/laws/flfg';
const String xzfgAPI = '$baseUrl/laws/xzfg';
const String jcfgAPI = '$baseUrl/laws/jcfg';
const String sfjsAPI = '$baseUrl/laws/sfjs';
const String dfxfgAPI = '$baseUrl/laws/dfxfg';
const String allLawsAPI = '$baseUrl/laws/all';

String lawFulltextAPI(String lawType, String lawId, String lawName) => '$baseUrl/law/fulltext?law_type=$lawType&law_id=$lawId&law_name=$lawName'; // 法律全文(GET)

String searchAPI(String keyword) => '$baseUrl/laws/search?keyword=$keyword'; // 搜索接口(POST)

/// ---------- 用户账号系统 ----------
// ---------- 账户相关 ----------
const String registerAPI = '$baseUrl/user/register'; // 注册接口 (POST: username, password, avatar可选)
const String loginAPI = '$baseUrl/user/login'; // 登录接口 (POST: username, password)
const String updateAvatarAPI = '$baseUrl/user/update_avatar'; // 头像更新接口 (POST: user_id, avatar)

// ---------- 浏览历史相关 ----------
const String addBrowseHistoryAPI = '$baseUrl/user/browse_history/add'; // 添加浏览历史(POST: username, law_type, law_id, law_name)
const String clearBrowseHistoryAPI = '$baseUrl/user/browse_history/clear'; // 清空浏览历史
String getBrowseHistoryAPI([int? userId, int limit = 10]) {
  if (userId == null) {
    return '$baseUrl/user/browse_history/list?limit=$limit';
  }
  return '$baseUrl/user/browse_history/list?user_id=$userId&limit=$limit';
}

// ---------------- 收藏法律相关 ----------------
const String addFavoriteLawAPI = '$baseUrl/user/favorite_law/add';
const String removeFavoriteLawAPI = '$baseUrl/user/favorite_law/remove';
String getFavoriteLawsAPI(int userId) => '$baseUrl/user/favorite_laws?user_id=$userId';
String clearFavoriteLawsAPI(int userId) => '$baseUrl/user/favorite_laws/clear?user_id=$userId';

// ---------------- 收藏条文相关 ----------------
const String addFavoriteArticleAPI = '$baseUrl/user/favorite_article/add';
const String removeFavoriteArticleAPI = '$baseUrl/user/favorite_article/remove';
String getFavoriteArticlesAPI(int userId) => '$baseUrl/user/favorite_articles?user_id=$userId';
String clearFavoriteArticlesAPI(int userId) => '$baseUrl/user/favorite_articles/clear?user_id=$userId';
