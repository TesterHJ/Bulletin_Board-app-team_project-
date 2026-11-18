
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
  });

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _emailController;

  final _authService = AuthService();

  bool _isLoading = false;
  bool _emailSent = false;

  @override
  void initState() {
    super.initState();

    _emailController = TextEditingController(
      text: widget.initialEmail,
    );
  }

  Future<void> _sendResetEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await _authService.sendPasswordResetEmail(
        email: _emailController.text,
      );

      if (!mounted) return;

      setState(() => _emailSent = true);
    } catch (error) {
      if (!mounted) return;

      // 계정 존재 여부를 드러내지 않도록
      // 해당 오류는 동일한 안내 화면을 표시
      if (error is Exception &&
          error.toString().contains('user-not-found')) {
        setState(() => _emailSent = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _authService.getErrorMessage(error),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('비밀번호 찾기'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _emailSent
              ? Column(
            crossAxisAlignment:
            CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.mark_email_read_outlined,
                size: 80,
                color: Color(0xFF1E60E6),
              ),

              const SizedBox(height: 24),

              const Text(
                '이메일을 확인해주세요',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                '입력한 이메일로 등록된 계정이 있다면\n'
                    '비밀번호 재설정 링크가 발송됩니다.\n\n'
                    '이메일을 확인한 후 새 비밀번호를 설정해주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  height: 1.6,
                ),
              ),

              const SizedBox(height: 32),

              FilledButton(
                onPressed: () =>
                    Navigator.pop(context),
                child: const Text(
                  '로그인 화면으로 돌아가기',
                ),
              ),
            ],
          )
              : Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.lock_reset,
                  size: 80,
                  color: Color(0xFF1E60E6),
                ),

                const SizedBox(height: 24),

                const Text(
                  '비밀번호 재설정',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),

                const Text(
                  '가입할 때 사용한 이메일을 입력해주세요.\n'
                      '비밀번호 재설정 링크를 보내드립니다.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 32),

                TextFormField(
                  controller: _emailController,
                  keyboardType:
                  TextInputType.emailAddress,
                  decoration:
                  const InputDecoration(
                    labelText: '가입한 이메일',
                    prefixIcon:
                    Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null ||
                        !RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value.trim())) {
                      return '올바른 이메일을 입력해주세요.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _isLoading
                      ? null
                      : _sendResetEmail,
                  child: Padding(
                    padding:
                    const EdgeInsets.all(12),
                    child: _isLoading
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child:
                      CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Text(
                      '재설정 이메일 발송',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
