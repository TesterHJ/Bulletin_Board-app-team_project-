
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import 'delete_account_dialog.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() =>
      _AccountSettingsScreenState();
}

class _AccountSettingsScreenState
    extends State<AccountSettingsScreen> {
  final _authService = AuthService();

  bool _commentNotificationEnabled = true;
  bool _popularNotificationEnabled = true;
  bool _isSendingVerification = false;
  bool _isCheckingVerification = false;
  bool _isSendingPasswordReset = false;

  bool _emailVerified = false;

  @override
  void initState() {
    super.initState();
    _emailVerified = _authService.isEmailVerified;
    _loadNotificationSetting();
  }

  Future<void> _loadNotificationSetting() async {
    try {
      final commentEnabled = await NotificationService.instance
          .getCommentNotificationEnabled();
      final popularEnabled = await NotificationService.instance
          .getPopularNotificationEnabled();

      if (!mounted) return;

      setState(() {
        _commentNotificationEnabled = commentEnabled;
        _popularNotificationEnabled = popularEnabled;
      });
    } catch (error) {
      debugPrint('알림 설정 로드 실패: $error');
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
    } catch (error) {
      debugPrint('알림 설정 저장 실패: $error');

      if (!mounted) return;

      setState(() {
        _commentNotificationEnabled = !value;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '알림 설정 저장에 실패했습니다.',
          ),
        ),
      );
    }
  }

  Future<void> _togglePopularNotification(bool value) async {
    setState(() {
      _popularNotificationEnabled = value;
    });

    try {
      await NotificationService.instance
          .setPopularNotificationEnabled(value);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? '인기글 알림이 활성화되었습니다.'
                : '인기글 알림이 비활성화되었습니다.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      debugPrint('인기글 알림 설정 저장 실패: $error');

      if (!mounted) return;

      setState(() {
        _popularNotificationEnabled = !value;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '알림 설정 저장에 실패했습니다.',
          ),
        ),
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // 이메일 인증 상태 새로고침
  Future<void> _checkEmailVerification() async {
    if (_isCheckingVerification) return;

    setState(() {
      _isCheckingVerification = true;
    });

    try {
      final verified =
      await _authService.checkEmailVerified();

      if (!mounted) return;

      setState(() {
        _emailVerified = verified;
      });

      _showMessage(
        verified
            ? '이메일 인증이 완료되었습니다.'
            : '아직 이메일 인증이 완료되지 않았습니다.',
      );
    } catch (error) {
      _showMessage(
        _authService.getErrorMessage(error),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingVerification = false;
        });
      }
    }
  }

  // 이메일 인증 메일 재발송
  Future<void> _sendVerificationEmail() async {
    if (_isSendingVerification) return;

    setState(() {
      _isSendingVerification = true;
    });

    try {
      await _authService.sendVerificationEmail();

      _showMessage(
        '인증 메일 발송을 요청했습니다. 이메일을 확인해주세요.',
      );
    } catch (error) {
      _showMessage(
        _authService.getErrorMessage(error),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSendingVerification = false;
        });
      }
    }
  }

  // 비밀번호 변경 링크 발송
  Future<void> _sendPasswordResetEmail() async {
    if (_isSendingPasswordReset) return;

    final email = _authService.currentUser?.email;

    if (email == null || email.isEmpty) {
      _showMessage(
        '계정 이메일을 확인할 수 없습니다.',
      );
      return;
    }

    setState(() {
      _isSendingPasswordReset = true;
    });

    try {
      await _authService.sendPasswordResetEmail(
        email: email,
      );

      _showMessage(
        '비밀번호 변경 링크 발송을 요청했습니다. 이메일을 확인해주세요.',
      );
    } catch (error) {
      _showMessage(
        _authService.getErrorMessage(error),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSendingPasswordReset = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final email =
        _authService.currentUser?.email ?? '이메일 없음';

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
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        children: [
          // =========================
          // 계정 정보
          // =========================
          const Padding(
            padding: EdgeInsets.only(
              left: 4,
              bottom: 10,
            ),
            child: Text(
              '계정 정보',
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
              border: Border.all(
                color: const Color(0xFFE2E5EA),
              ),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.email_outlined,
                    color: Color(0xFF1E60E6),
                  ),
                  title: const Text(
                    '이메일',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(email),
                ),

                const Divider(height: 1),

                ListTile(
                  leading: Icon(
                    _emailVerified
                        ? Icons.verified_outlined
                        : Icons.mark_email_unread_outlined,
                    color: _emailVerified
                        ? Colors.green
                        : Colors.orange,
                  ),
                  title: const Text(
                    '이메일 인증 상태',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    _emailVerified
                        ? '인증 완료'
                        : '인증되지 않음',
                  ),
                  trailing: _isCheckingVerification
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(
                    Icons.refresh,
                    color: Color(0xFF8A9098),
                  ),
                  onTap: _isCheckingVerification
                      ? null
                      : _checkEmailVerification,
                ),

                if (!_emailVerified) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.outgoing_mail,
                      color: Color(0xFF1E60E6),
                    ),
                    title: const Text(
                      '인증 메일 재발송',
                    ),
                    trailing: _isSendingVerification
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child:
                      CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(
                      Icons.chevron_right,
                    ),
                    onTap: _isSendingVerification
                        ? null
                        : _sendVerificationEmail,
                  ),
                ],

                const Divider(height: 1),

                ListTile(
                  leading: const Icon(
                    Icons.lock_reset,
                    color: Color(0xFF1E60E6),
                  ),
                  title: const Text(
                    '비밀번호 변경',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    '이메일로 비밀번호 변경 링크 받기',
                  ),
                  trailing: _isSendingPasswordReset
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(
                    Icons.chevron_right,
                  ),
                  onTap: _isSendingPasswordReset
                      ? null
                      : _sendPasswordResetEmail,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // =========================
          // 알림 설정 (기존 기능 유지)
          // =========================
          const Padding(
            padding: EdgeInsets.only(
              left: 4,
              bottom: 10,
            ),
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
              border: Border.all(
                color: const Color(0xFFE2E5EA),
              ),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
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
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8A9098),
                      ),
                    ),
                  ),
                  value: _commentNotificationEnabled,
                  onChanged: _toggleNotification,
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Color(0xFFF0F2F5),
                ),
                SwitchListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  secondary: Icon(
                    _popularNotificationEnabled
                        ? Icons.local_fire_department
                        : Icons.local_fire_department_outlined,
                    color: _popularNotificationEnabled
                        ? Colors.deepOrange
                        : const Color(0xFF4A4E54),
                    size: 22,
                  ),
                  title: const Text(
                    '인기글 알림',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      _popularNotificationEnabled
                          ? '내 게시물이 실시간 인기글에 등록되면 알림을 받습니다.'
                          : '인기글 알림이 꺼져 있습니다.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8A9098),
                      ),
                    ),
                  ),
                  value: _popularNotificationEnabled,
                  onChanged: _togglePopularNotification,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32), // 간격 띄우기

          // =========================
          // 추가된 회원 탈퇴 버튼
          // =========================
          Center(
            child: TextButton(
              onPressed: () => showUserWithdrawalDialog(context),
              child: const Text(
                '계정 탈퇴',
                style: TextStyle(
                  color: Color(0xFF8A9098),
                  fontSize: 13,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
