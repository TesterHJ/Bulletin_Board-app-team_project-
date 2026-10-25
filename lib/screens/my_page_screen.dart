import 'package:flutter/material.dart';

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key});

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
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: const Color(0xFFE8F1FD),
                    child: const Icon(
                      Icons.person,
                      size: 52,
                      color: Color(0xFF1E60E6),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '테스터3',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'tester3@a.ut.ac.kr',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF8A9098),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Divider(color: Color(0xFFF3F5F7), thickness: 8),
            const SizedBox(height: 8),

            // 메뉴 리스트
            _buildMenuItem(
              icon: Icons.article_outlined,
              title: '내가 쓴 글',
              trailingText: '??개',
              onTap: () {
                // 추후 '내가 쓴 글 목록' 페이지 연결
              },
            ),
            _buildDivider(),
            _buildMenuItem(
              icon: Icons.chat_bubble_outline,
              title: '내가 쓴 댓글',
              trailingText: '??개',
              onTap: () {
                // 추후 '내가 쓴 댓글 목록' 페이지 연결
              },
            ),
            _buildDivider(),
            _buildMenuItem(
              icon: Icons.settings_outlined,
              title: '계정 설정',
              onTap: () {},
            ),
            _buildDivider(),
            _buildMenuItem(
              icon: Icons.logout,
              title: '로그아웃',
              textColor: Colors.redAccent,
              iconColor: Colors.redAccent,
              onTap: () {},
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
      leading: Icon(icon, color: iconColor, size: 22),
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
          if (trailingText != null) const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFFC5C9CD)),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Divider(color: Color(0xFFECEFF1), height: 1),
    );
  }
}