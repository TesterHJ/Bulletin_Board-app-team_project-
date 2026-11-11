
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'admin_dashboard_screen.dart';
import '../services/notification_service.dart';

class MyPageScreen extends StatefulWidget {
  const MyPageScreen({super.key});

  @override
  State<MyPageScreen> createState() => _MyPageScreenState();
}

class _MyPageScreenState extends State<MyPageScreen> {
  // TODO: 실제 사용자 role 기반 관리자 권한으로 변경
  // 기존 팀원 설정 유지
  static const bool isAdmin = true;

  bool _commentNotificationEnabled = true;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationSetting();
  }

  Future<void> _loadNotificationSetting() async {
    try {
      final enabled = await NotificationService.instance
          .getCommentNotificationEnabled();

      if (!mounted) return;

      setState(() {
        _commentNotificationEnabled = enabled;
      });
    } catch (e) {
      debugPrint('알림 설정 로드 실패: $e');
    }
  }

  Future<void> _toggleNotification(bool value) async {
    setState(() {
      _commentNotificationEnabled = value;
    });

    try {
      await NotificationService.instance
          .setCommentNotificationEnabled(value);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? '댓글 알림이 활성화되었습니다.'
                : '댓글 알림이 비활성화되었습니다.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('알림 설정 저장 실패: $e');

      if (!mounted) return;

      setState(() {
        _commentNotificationEnabled = !value;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('알림 설정 저장에 실패했습니다.'),
        ),
      );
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
      // Firebase 인증 로그아웃
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      // 마이페이지에서 게시판으로 돌아간 후,
      // 최상위 AuthGate가 로그인 화면으로 전환하도록 처리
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
                      const Text(
                        '테스터3',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      if (isAdmin) ...[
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
            const Divider(
              color: Color(0xFFF3F5F7),
              thickness: 8,
            ),
            const SizedBox(height: 8),

            // 내가 쓴 글
            _buildMenuItem(
              icon: Icons.article_outlined,
              title: '내가 쓴 글',
              trailingText: '??개',
              onTap: () {},
            ),
            _buildDivider(),

            // 내가 쓴 댓글
            _buildMenuItem(
              icon: Icons.chat_bubble_outline,
              title: '내가 쓴 댓글',
              trailingText: '??개',
              onTap: () {},
            ),
            _buildDivider(),

            // 계정 설정
            _buildMenuItem(
              icon: Icons.settings_outlined,
              title: '계정 설정',
              onTap: () {},
            ),

            // 댓글 알림 설정
            _buildDivider(),
            _buildNotificationToggle(),

            // 관리자 기능
            if (isAdmin) ...[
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

  Widget _buildNotificationToggle() {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 2,
      ),
      leading: Icon(
        _commentNotificationEnabled
            ? Icons.notifications_active_outlined
            : Icons.notifications_off_outlined,
        color: _commentNotificationEnabled
            ? const Color(0xFF1E60E6)
            : const Color(0xFF4A4E54),
        size: 22,
      ),
      title: const Text(
        '댓글 알림',
        style: TextStyle(
          color: Colors.black87,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        _commentNotificationEnabled
            ? '내 게시물에 댓글이 달리면 알림을 받습니다.'
            : '댓글 알림이 꺼져 있습니다.',
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF8A9098),
        ),
      ),
      trailing: Switch(
        value: _commentNotificationEnabled,
        onChanged: _toggleNotification,
        activeTrackColor: const Color(0xFF1E60E6),
        activeThumbColor: const Color(0xFFFFFFFF),
      ),
      onTap: () {
        _toggleNotification(!_commentNotificationEnabled);
      },
    );
  }
}
