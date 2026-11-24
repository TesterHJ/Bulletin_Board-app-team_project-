import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'all_posts_screen.dart';
import 'post_search_screen.dart';
import 'my_page_screen.dart';

class PostListScreen extends StatefulWidget {
  const PostListScreen({super.key});

  @override
  State<PostListScreen> createState() => _PostListScreenState();
}

class _PostListScreenState extends State<PostListScreen> {
  int _currentNavIndex = 0;
  String _allPostsInitialCategory = '전체';
  final GlobalKey<MyPageScreenState> _myPageKey = GlobalKey<MyPageScreenState>();

  void _switchToCategory(String category) {
    setState(() {
      _allPostsInitialCategory = category;
      _currentNavIndex = 1; // 전체글 탭 인덱스
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(onNavigateToCategory: _switchToCategory),
      AllPostsScreen(initialCategory: _allPostsInitialCategory),
      const PostSearchScreen(),
      MyPageScreen(key: _myPageKey),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentNavIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Color(0xFFECEFF1),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentNavIndex,
          onTap: (index) {
            setState(() {
              _currentNavIndex = index;
            });
            if (index == 3) {
              _myPageKey.currentState?.refreshData();
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF1E60E6),
          unselectedItemColor: const Color(0xFF8A9098),
          selectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
          ),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_filled),
              label: '홈',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.article_outlined),
              label: '전체글',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search),
              label: '검색',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: '마이페이지',
            ),
          ],
        ),
      ),
    );
  }
}
