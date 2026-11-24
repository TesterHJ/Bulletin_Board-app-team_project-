import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_dashboard_screen.dart';
import 'account_settings_screen.dart';
import 'my_posts_screen.dart';
import 'my_comments_screen.dart';

class MyPageScreen extends StatefulWidget {
  const MyPageScreen({super.key});

  @override
  State<MyPageScreen> createState() => MyPageScreenState();
}

class MyPageScreenState extends State<MyPageScreen> {
  // 실제 로그인한 사용자 정보 기반으로 동적 표시
  String _nickname = '로딩 중...';
  String _email = '';
  bool _isAdmin = false;
  bool _isSuperAdmin = false;

  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> refreshData() async {
    await _loadUserInfo();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final email = user.email ?? '';
      String nickname = user.displayName ?? '사용자';
      bool isAdmin = false;
      bool isSuperAdmin = false;

      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          if (data['nickname'] != null) {
            nickname = data['nickname'];
          }
          if (data['isSuperAdmin'] == true || data['role'] == 'super_admin') {
            isSuperAdmin = true;
            isAdmin = true;
          } else if (data['isAdmin'] == true || data['role'] == 'admin') {
            isAdmin = true;
          }
        }
      } catch (e) {
        debugPrint('사용자 정보 로드 실패: $e');
      }

      if (!mounted) return;

      setState(() {
        _nickname = nickname;
        _email = email;
        _isAdmin = isAdmin;
        _isSuperAdmin = isSuperAdmin;
      });
    }
  }

  Future<int> _fetchMyCommentCount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 0;
    try {
      final postsSnap = await FirebaseFirestore.instance.collection('posts').get();
      int count = 0;
      for (var postDoc in postsSnap.docs) {
        final commentsSnap = await postDoc.reference
            .collection('comments')
            .where('authorId', isEqualTo: user.uid)
            .get();
        count += commentsSnap.docs.length;
      }
      return count;
    } catch (e) {
      return 0;
    }
  }

  // Firebase 로그아웃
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
                style: TextStyle(color: Colors.redAccent),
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
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).popUntil(
            (route) => route.isFirst,
      );
    } catch (e) {
      debugPrint('로그아웃 실패: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('로그아웃에 실패했습니다. 다시 시도해 주세요.'),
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          '마이페이지',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 24),

            // 프로필 아이콘 및 계정 정보
            Center(
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 42,
                    backgroundColor: Color(0xFFE8F1FD),
                    child: Icon(
                      Icons.person,
                      size: 52,
                      color: Color(0xFF1E60E6),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _nickname,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      if (_isSuperAdmin) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '최상위 관리자',
                            style: TextStyle(
                              color: Colors.purple.shade800,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ] else if (_isAdmin) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E60E6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            '관리자',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _email,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF8A9098),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            const Divider(
              color: Color(0xFFF3F5F7),
              thickness: 8,
            ),
            const SizedBox(height: 8),

            // 내가 쓴 글
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .where('authorId', isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '')
                  .snapshots(),
              builder: (context, snapshot) {
                final count = snapshot.data?.docs.length ?? 0;
                return _buildMenuItem(
                  icon: Icons.article_outlined,
                  title: '내가 쓴 글',
                  trailingText: '$count개',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyPostsScreen(),
                      ),
                    );
                  },
                );
              },
            ),
            _buildDivider(),

            // 내가 쓴 댓글
            FutureBuilder<int>(
              future: _fetchMyCommentCount(),
              builder: (context, snapshot) {
                final count = snapshot.data ?? 0;
                return _buildMenuItem(
                  icon: Icons.chat_bubble_outline,
                  title: '내가 쓴 댓글',
                  trailingText: '$count개',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyCommentsScreen(),
                      ),
                    );
                  },
                );
              },
            ),
            _buildDivider(),

            // 계정 설정
            _buildMenuItem(
              icon: Icons.settings_outlined,
              title: '계정 설정',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AccountSettingsScreen(),
                  ),
                );
              },
            ),

            // 관리자 기능
            if (_isAdmin) ...[
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.admin_panel_settings_outlined,
                title: '관리자 기능',
                textColor: const Color(0xFF1E60E6),
                iconColor: const Color(0xFF1E60E6),
                trailingText: '관리자',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                      const AdminDashboardScreen(),
                    ),
                  );
                },
              ),
            ],

            _buildDivider(),

            // 로그아웃
            _buildMenuItem(
              icon: Icons.logout,
              title: _isLoggingOut ? '로그아웃 중...' : '로그아웃',
              textColor: Colors.redAccent,
              iconColor: Colors.redAccent,
              onTap: () {
                if (!_isLoggingOut) {
                  _logout();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    String? trailingText,
    Color textColor = Colors.black87,
    Color iconColor = const Color(0xFF4A4E54),
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 2,
      ),
      leading: Icon(
        icon,
        color: iconColor,
        size: 22,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: textColor,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(
              trailingText,
              style: const TextStyle(
                color: Color(0xFF8A9098),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          if (trailingText != null)
            const SizedBox(width: 8),
          const Icon(
            Icons.arrow_forward_ios,
            size: 14,
            color: Color(0xFFC5C9CD),
          ),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Divider(
        color: Color(0xFFECEFF1),
        height: 1,
      ),
    );
  }
}
