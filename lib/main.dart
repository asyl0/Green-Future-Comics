import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

// Minimal in-app localization without intl
enum AppLanguage { en, kk }

class AppStrings {
  static const Map<AppLanguage, Map<String, String>> values = {
    AppLanguage.en: {
      'app_title': 'Green Future Comics',
      'library': 'Library',
      'no_comics': 'No comics found',
      'load_error': 'Failed to load comics',
      'retry': 'Retry',
      'prev': 'Back',
      'next': 'Next',
      'page': 'Page',
      'of': 'of',
      'language': 'Language',
    },
    AppLanguage.kk: {
      'app_title': 'Жасыл Болашақ Комикстер',
      'library': 'Кітапхана',
      'no_comics': 'Комикстер табылмады',
      'load_error': 'Комикстерді жүктеу мүмкін болмады',
      'retry': 'Қайталау',
      'prev': 'Артқа',
      'next': 'Келесі',
      'page': 'Бет',
      'of': 'ішінен',
      'language': 'Тіл',
    },
  };

  static String t(AppLanguage lang, String key) {
    return values[lang]?[key] ?? key;
  }
}

// Data models
class Comic {
  final String id;
  final String titleEn;
  final String titleKk;
  final String cover;
  final List<String> pages;

  Comic({
    required this.id,
    required this.titleEn,
    required this.titleKk,
    required this.cover,
    required this.pages,
  });

  String localizedTitle(AppLanguage lang) =>
      lang == AppLanguage.kk ? titleKk : titleEn;

  factory Comic.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawPages = json['pages'] ?? [];
    return Comic(
      id: json['id'] ?? '',
      titleEn: json['title_en'] ?? '',
      titleKk: json['title_kk'] ?? '',
      cover: json['cover'] ?? (rawPages.isNotEmpty ? rawPages.first as String : ''),
      pages: rawPages.map((e) => e.toString()).toList(),
    );
  }
}

Future<List<Comic>> loadComicsManifest() async {
  try {
    final String jsonText = await rootBundle.loadString('assets/comics/manifest.json');
    final dynamic decoded = json.decode(jsonText);
    if (decoded is List) {
      return decoded.map((e) => Comic.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  } catch (_) {
    // Gracefully handle missing or malformed manifest
    return [];
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Green Future Comics',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2e7d32)),
        scaffoldBackgroundColor: const Color(0xFFF7F8F2),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: Color(0xFFF0F3E8),
          foregroundColor: Color(0xFF1B3C22),
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppLanguage _language = AppLanguage.en;

  @override
  Widget build(BuildContext context) {
    return HomeScreen(
      language: _language,
      onToggleLanguage: () {
        setState(() {
          _language = _language == AppLanguage.en ? AppLanguage.kk : AppLanguage.en;
        });
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  final AppLanguage language;
  final VoidCallback onToggleLanguage;

  const HomeScreen({super.key, required this.language, required this.onToggleLanguage});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Comic>> _comicsFuture;

  @override
  void initState() {
    super.initState();
    _comicsFuture = loadComicsManifest();
  }

  @override
  Widget build(BuildContext context) {
    final String appTitle = AppStrings.t(widget.language, 'app_title');
    final String libraryTitle = AppStrings.t(widget.language, 'library');
    return Scaffold(
      appBar: AppBar(
        title: Text('$appTitle · $libraryTitle',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Center(
              child: Text(
                widget.language == AppLanguage.en ? 'EN' : 'KK',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          IconButton(
            tooltip: AppStrings.t(widget.language, 'language'),
            icon: const Icon(Icons.translate),
            onPressed: widget.onToggleLanguage,
          ),
        ],
      ),
      body: FutureBuilder<List<Comic>>(
        future: _comicsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final List<Comic> comics = snapshot.data ?? [];
          if (comics.isEmpty) {
            return Center(
              child: Text(AppStrings.t(widget.language, 'no_comics')),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.66,
            ),
            itemCount: comics.length,
            itemBuilder: (context, index) {
              final Comic comic = comics[index];
              return _ComicCard(
                comic: comic,
                language: widget.language,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReaderScreen(
                        comic: comic,
                        language: widget.language,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _ComicCard extends StatelessWidget {
  final Comic comic;
  final AppLanguage language;
  final VoidCallback onTap;

  const _ComicCard({required this.comic, required this.language, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.hardEdge,
        child: Stack(
          children: [
            Positioned.fill(
              child: Hero(
                tag: 'cover_${comic.id}',
                child: _AssetImageSafe(path: comic.cover),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black54],
                  ),
                ),
                child: Text(
                  comic.localizedTitle(language),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    shadows: [Shadow(color: Colors.black26, blurRadius: 6)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReaderScreen extends StatefulWidget {
  final Comic comic;
  final AppLanguage language;

  const ReaderScreen({super.key, required this.comic, required this.language});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final PageController _pageController;
  int _currentPageIndex = 0;
  final TransformationController _zoomController = TransformationController();
  bool _uiVisible = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= widget.comic.pages.length) return;
    _pageController.animateToPage(index, duration: const Duration(milliseconds: 200), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final String pageText = AppStrings.t(widget.language, 'page');
    final String ofText = AppStrings.t(widget.language, 'of');
    final String prevText = AppStrings.t(widget.language, 'prev');
    final String nextText = AppStrings.t(widget.language, 'next');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.comic.localizedTitle(widget.language)),
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (i) => setState(() => _currentPageIndex = i),
            itemCount: widget.comic.pages.length,
            itemBuilder: (context, index) {
              final String path = widget.comic.pages[index];
              return GestureDetector(
                onDoubleTap: () {
                  // Simple double-tap zoom toggle
                  final Matrix4 m = _zoomController.value;
                  final bool zoomed = m.storage[0] > 1.01;
                  _zoomController.value = zoomed ? Matrix4.identity() : Matrix4.identity()..scale(2.0);
                },
                onTap: () => setState(() => _uiVisible = !_uiVisible),
                child: InteractiveViewer(
                  transformationController: _zoomController,
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Center(child: Hero(tag: 'cover_${widget.comic.id}', child: _AssetImageSafe(path: path))),
                ),
              );
            },
          ),
          // Edge tap zones for quick navigation
          Positioned.fill(
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _goToPage(_currentPageIndex - 1),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _goToPage(_currentPageIndex + 1),
                  ),
                ),
              ],
            ),
          ),
          if (_uiVisible)
            Positioned(
              left: 12,
              right: 12,
              bottom: 16,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$pageText ${_currentPageIndex + 1} $ofText ${widget.comic.pages.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilledButton.tonal(
                        onPressed: () => _goToPage(_currentPageIndex - 1),
                        child: Text(prevText),
                      ),
                      Expanded(
                        child: Slider(
                          value: (_currentPageIndex + 1).toDouble(),
                          min: 1,
                          max: widget.comic.pages.length.toDouble(),
                          divisions: widget.comic.pages.length - 1,
                          onChanged: (v) => setState(() => _currentPageIndex = v.round() - 1),
                          onChangeEnd: (v) => _goToPage(v.round() - 1),
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () => _goToPage(_currentPageIndex + 1),
                        child: Text(nextText),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// Image widget with placeholder for missing assets
class _AssetImageSafe extends StatelessWidget {
  final String path;
  const _AssetImageSafe({required this.path});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      path,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: Colors.grey.shade200,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.broken_image, size: 48, color: Colors.grey),
              const SizedBox(height: 8),
              Text(
                path,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}
