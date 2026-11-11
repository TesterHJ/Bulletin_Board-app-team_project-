
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post_model.dart';
import '../services/auth_service.dart';

import 'post_detail_screen.dart';
import 'post_form_screen.dart';
import 'post_search_screen.dart';
import 'my_page_screen.dart';

class PostListScreen extends StatefulWidget {
  const PostListScreen({super.key});

  @override
  State<PostListScreen> createState() => _PostListScreenState();
}

class _PostListScreenState extends State<PostListScreen> {
  String _selectedCategory = '전체';
  int _currentNavIndex = 0;

  final AuthService _authService = AuthService();

  bool _isLoggingOut = false;

  // Firebase 로그아웃 처리
  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('로그아웃'),
          content: const Text('정말 로그아웃하시겠습니까?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                '로그아웃',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authService.signOut();

      // main.dart의 AuthGate가 인증 상태 변경을 감지하여
      // 로그인 화면으로 자동 전환한다.
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _authService.getErrorMessage(error),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Query query = FirebaseFirestore.instance
        .collection('posts')
        .orderBy('createdAt', descending: true);

    if (_selectedCategory != '전체') {
      query = query.where(
        'category',
        isEqualTo: _selectedCategory,
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // 상단 AppBar
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () {},
        ),

        title: const Text(
          '테스트 게시판',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),

        centerTitle: true,

        actions: [
          // 기존 알림 버튼
          IconButton(
            icon: const Icon(
              Icons.notifications_none_outlined,
              color: Colors.black87,
            ),
            onPressed: () {},
          ),

          // 새로 추가한 로그아웃 버튼
          IconButton(
            tooltip: '로그아웃',
            onPressed: _isLoggingOut ? null : _logout,
            icon: _isLoggingOut
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            )
                : const Icon(
              Icons.logout,
              color: Colors.black87,
            ),
          ),

          const SizedBox(width: 4),
        ],
      ),

      body: Column(
        children: [
          // 1. 상단 검색창
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PostSearchScreen(),
                ),
              ),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.search,
                      color: Color(0xFF9EA3A8),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      '게시글 검색...',
                      style: TextStyle(
                        color: Color(0xFF9EA3A8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. 카테고리 탭
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 6.0,
            ),
            child: Row(
              children: ['전체', '인기', '공지'].map((cat) {
                final isSelected =
                    _selectedCategory == cat;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.0,
                    ),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF1E60E6)
                              : const Color(0xFFF3F5F7),
                          borderRadius:
                          BorderRadius.circular(8),
                        ),
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.black87,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // 3. 게시글 리스트
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: query.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      '게시글을 불러오지 못했습니다.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      '게시글이 없습니다.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final post =
                    Post.fromFirestore(docs[index]);

                    return InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PostDetailScreen(
                            postId: post.id,
                          ),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        children: [
                          // 썸네일
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8ECEF),
                              borderRadius:
                              BorderRadius.circular(12),
                              image: post.imageUrl != null
                                  ? DecorationImage(
                                image: NetworkImage(
                                  post.imageUrl!,
                                ),
                                fit: BoxFit.cover,
                              )
                                  : null,
                            ),
                            child: post.imageUrl == null
                                ? const Icon(
                              Icons.image_outlined,
                              color: Colors.grey,
                            )
                                : null,
                          ),

                          const SizedBox(width: 14),

                          // 게시글 정보
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  post.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                Text(
                                  post.authorName,
                                  style: const TextStyle(
                                    color: Color(0xFF8A9098),
                                    fontSize: 13,
                                  ),
                                ),

                                const SizedBox(height: 2),

                                Row(
                                  children: [
                                    Text(
                                      '${post.createdAt.year}.'
                                          '${post.createdAt.month.toString().padLeft(2, '0')}.'
                                          '${post.createdAt.day.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: Color(0xFF8A9098),
                                        fontSize: 12,
                                      ),
                                    ),

                                    const Spacer(),

                                    const Icon(
                                      Icons.favorite_border,
                                      size: 14,
                                      color: Color(0xFF8A9098),
                                    ),

                                    const SizedBox(width: 3),

                                    Text(
                                      '${post.likeCount}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8A9098),
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    const Icon(
                                      Icons.chat_bubble_outline,
                                      size: 14,
                                      color: Color(0xFF8A9098),
                                    ),

                                    const SizedBox(width: 3),

                                    Text(
                                      '${post.commentCount}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8A9098),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      // 4. 글쓰기 플로팅 버튼
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          width: 54,
          height: 54,
          child: FloatingActionButton(
            backgroundColor: const Color(0xFF1E60E6),
            shape: const CircleBorder(),
            elevation: 4,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PostFormScreen(),
              ),
            ),
            child: const Icon(
              Icons.edit,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),

      // 5. 하단 네비게이션 바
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

            if (index == 0) {
              // 홈 화면 유지
            } else if (index == 1) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PostSearchScreen(),
                ),
              );
            } else if (index == 2) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PostFormScreen(),
                ),
              );
            } else if (index == 3) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MyPageScreen(),
                ),
              );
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
              icon: Icon(Icons.search),
              label: '검색',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.note_alt_outlined),
              label: '글쓰기',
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
