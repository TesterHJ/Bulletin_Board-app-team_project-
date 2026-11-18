
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class EmailVerificationScreen
    extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends State<EmailVerificationScreen> {
  final _authService = AuthService();

  bool _isChecking = false;
  bool _isSending = false;

  Future<void> _checkVerification() async {
    if (_isChecking) return;

    setState(() => _isChecking = true);

    try {
      final verified =
      await _authService.checkEmailVerified();

      if (!mounted) return;

      if (verified) {
        // AuthGate가 인증 상태를 확인하고
        // 게시판 화면으로 전환하도록 처리
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '이메일 인증이 완료되었습니다.',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '아직 이메일 인증이 완료되지 않았습니다.',
            ),
          ),
        );
      }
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
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _resendEmail() async {
    if (_isSending) return;

    setState(() => _isSending = true);

    try {
      await _authService.sendVerificationEmail();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '인증 메일 발송을 요청했습니다. 이메일을 확인해주세요.',
          ),
        ),
      );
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
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _logout() async {
    try {
      await _authService.signOut();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _authService.getErrorMessage(error),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final email =
        _authService.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('이메일 인증'),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.mark_email_unread_outlined,
                size: 84,
                color: Color(0xFF1E60E6),
              ),

              const SizedBox(height: 24),

              const Text(
                '이메일 인증이 필요합니다',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF1E60E6),
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                '입력한 이메일로 인증 링크를 발송했습니다.\n'
                    '이메일에서 인증 링크를 클릭한 후\n'
                    '아래 인증 완료 확인 버튼을 눌러주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  height: 1.6,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 32),

              FilledButton(
                onPressed: _isChecking
                    ? null
                    : _checkVerification,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _isChecking
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('인증 완료 확인'),
                ),
              ),

              const SizedBox(height: 12),

              OutlinedButton(
                onPressed:
                _isSending ? null : _resendEmail,
                child: const Text('인증 메일 재발송'),
              ),

              const SizedBox(height: 12),

              TextButton(
                onPressed: _logout,
                child: const Text(
                  '다른 계정으로 로그인',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
