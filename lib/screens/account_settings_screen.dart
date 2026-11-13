import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  bool _commentNotificationEnabled = true;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          '계정 설정',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              '알림 설정',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF8A9098),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E5EA)),
            ),
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              secondary: Icon(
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
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  _commentNotificationEnabled
                      ? '내 게시물에 댓글이 달리면 알림을 받습니다.'
                      : '댓글 알림이 꺼져 있습니다.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF8A9098)),
                ),
              ),
              value: _commentNotificationEnabled,
              onChanged: _toggleNotification,
            ),
          ),
        ],
      ),
    );
  }
}
