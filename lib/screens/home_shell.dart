import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import 'classics_index_screen.dart';
import 'directory_screen.dart';
import 'mine_screen.dart';
import 'search_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.repository,
    required this.appState,
  });

  final BencaoRepository repository;
  final AppState appState;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DirectoryScreen(
            repository: widget.repository,
            appState: widget.appState,
            onTapSearch: () => setState(() => _currentIndex = 1),
          ),
          SearchScreen(
            repository: widget.repository,
            appState: widget.appState,
          ),
          ClassicsIndexScreen(
            repository: widget.repository,
            appState: widget.appState,
          ),
          MineScreen(
            repository: widget.repository,
            appState: widget.appState,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: '目录',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.manage_search_rounded),
            label: '搜索',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: '典籍',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
