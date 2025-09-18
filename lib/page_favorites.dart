import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'full_text/page_fulltext.dart';
import 'providers/favorite_provider.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  late FavoriteManager favoriteManager;
  final Map<String, bool> _expandedGroups = {};

  @override
  void initState() {
    super.initState();
    favoriteManager = Provider.of<FavoriteManager>(context, listen: false);
    favoriteManager.addListener(_onFavoritesChanged);
  }

  @override
  void dispose() {
    favoriteManager.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) setState(() {});
  }

  Map<String, List<Map<String, dynamic>>> _groupArticlesByLaw() {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final article in favoriteManager.favoriteArticles) {
      final key = '${article['law_type']}|${article['law_id']}|${article['law_name']}';
      grouped.putIfAbsent(key, () => []).add(article);
      _expandedGroups.putIfAbsent(key, () => true);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final favoriteLaws = favoriteManager.favoriteLaws;
    final groupedArticles = _groupArticlesByLaw();

    if (favoriteLaws.isEmpty && groupedArticles.isEmpty) {
      return const Center(child: Text('暂无收藏', style: TextStyle(fontSize: 18)));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (favoriteLaws.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('收藏的法律', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          ...favoriteLaws.map(_buildFavoriteLawTile),
          const SizedBox(height: 24),
        ],
        if (groupedArticles.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('收藏的条文', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          ...groupedArticles.entries.map((entry) => _buildLawGroup(entry.key, entry.value)),
        ],
      ],
    );
  }

  Widget _buildFavoriteLawTile(Map<String, dynamic> law) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      elevation: 2,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        leading: const Icon(Icons.book, color: Colors.blue),
        title: Text(law['law_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: IconButton(
          icon: const Icon(Icons.cancel, color: Colors.red),
          onPressed: () => favoriteManager.removeFavoriteLaw(
            //
            lawId: law['law_id'].toString(),
            lawType: law['law_type'].toString(),
            lawName: law['law_name'].toString(),
            lawLevel: law['law_level'].toString(),
            publisher: law['publisher'].toString(),
            pubDate: law['pub_date'].toString(),
          ),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LawFullTextPage(
              //
              lawType: law['law_type'].toString(),
              lawId: law['law_id'].toString(),
              lawName: law['law_name'].toString(),
              initialScrollPosition: null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFavoriteArticleTile(Map<String, dynamic> article) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      elevation: 2,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        title: Text('第 ${article['article_number']} 条'),
        // subtitle: article['chapterIndex'] != null ? Text('第 ${article['chapterIndex'] + 1} 章') : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.cancel, size: 20, color: Colors.red),
              onPressed: () => favoriteManager.removeFavoriteArticle(
                //
                lawId: article['law_id'].toString(),
                lawType: article['law_type'].toString(),
                lawName: article['law_name'].toString(),
                lawLevel: article['law_level'].toString(),
                publisher: article['publisher'].toString(),
                pubDate: article['pub_date'].toString(),
                articleNumber: int.parse(article['article_number'].toString().trim()),
              ),
            ),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LawFullTextPage(
              //
              lawType: article['law_type'].toString(),
              lawId: article['law_id'].toString(),
              lawName: article['law_name'].toString(),
              initialScrollPosition: article['article_number'].toString(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLawGroup(String key, List<Map<String, dynamic>> articles) {
    final isExpanded = _expandedGroups[key] ?? true;
    final parts = key.split('|');
    final lawType = parts[0];
    final lawId = parts[1];
    final lawName = parts[2];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      elevation: 3,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: ValueKey(key),
          initiallyExpanded: isExpanded,
          onExpansionChanged: (expanded) => setState(() => _expandedGroups[key] = expanded),
          leading: const Icon(Icons.book, color: Colors.blue),
          title: Text(lawName, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('共收藏 ${articles.length} 条'),
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Column(children: articles.map(_buildFavoriteArticleTile).toList()),
            ),
          ],
        ),
      ),
    );
  }
}
