
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'screens/post_list_screen.dart';
import 'screens/login_screen.dart';
import 'screens/email_verification_screen.dart';

import 'services/auth_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  unawaited(
    NotificationService.instance.initialize().catchError(
          (Object error) {
        debugPrint('알림 초기화 실패: $error');
      },
    ),
  );

  runApp(const BoardApp());
}

class BoardApp extends StatelessWidget {
  const BoardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '테스트 게시판',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().userChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                '인증 상태를 확인할 수 없습니다.',
              ),
            ),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        return UserStatusCheckScreen(
          key: ValueKey(user.uid),
          user: user,
        );
      },
    );
  }
}

class UserStatusCheckScreen extends StatefulWidget {
  final User user;

  const UserStatusCheckScreen({
    super.key,
    required this.user,
  });

  @override
  State<UserStatusCheckScreen> createState() =>
      _UserStatusCheckScreenState();
}

class _UserStatusCheckScreenState
    extends State<UserStatusCheckScreen> {
  late Future<DocumentSnapshot<Map<String, dynamic>>>
  _userDocumentFuture;

  @override
  void initState() {
    super.initState();
    _loadUserDocument();
  }

  @override
  void didUpdateWidget(
      covariant UserStatusCheckScreen oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.user.uid != widget.user.uid) {
      _loadUserDocument();
    }
  }

  void _loadUserDocument() {
    _userDocumentFuture = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid)
        .get();
  }

  Future<void> _signOutBlockedUser() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (error) {
      debugPrint('차단된 사용자 로그아웃 실패: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      future: _userDocumentFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          debugPrint(
            '사용자 상태 확인 실패: ${snapshot.error}',
          );

          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '사용자 정보를 확인할 수 없습니다.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(_loadUserDocument);
                      },
                      child: const Text('다시 시도'),
                    ),
                    TextButton(
                      onPressed:
                          () => AuthService().signOut(),
                      child: const Text('로그아웃'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final document = snapshot.data;

        if (document == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // 회원가입 과정에서 Firestore 저장이
        // 완료되지 않았다면 게시판 진입을 차단한다.
        if (!document.exists) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '회원 정보가 등록되지 않았습니다.\n'
                          '관리자에게 문의해주세요.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(_loadUserDocument);
                      },
                      child: const Text('다시 확인'),
                    ),
                    TextButton(
                      onPressed:
                          () => AuthService().signOut(),
                      child: const Text('로그아웃'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final data = document.data() ?? {};

        final isDeleted = data['isDeleted'] == true;
        final isSuspended =
            data['isSuspended'] == true;

        final suspendedUntilValue =
        data['suspendedUntil'];

        final Timestamp? suspendedUntil =
        suspendedUntilValue is Timestamp
            ? suspendedUntilValue
            : null;

        bool suspendedActive = false;

        if (isSuspended) {
          if (suspendedUntil == null) {
            suspendedActive = true;
          } else if (DateTime.now().isBefore(
            suspendedUntil.toDate(),
          )) {
            suspendedActive = true;
          }
        }

        if (isDeleted || suspendedActive) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) {
            if (mounted) {
              _signOutBlockedUser();
            }
          });

          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  isDeleted
                      ? '삭제된 계정입니다.'
                      : '관리자에 의해 정지된 계정입니다.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          );
        }

        // 이메일 미인증 사용자 접근 제한
        if (!widget.user.emailVerified) {
          return const EmailVerificationScreen();
        }

        // 이메일 인증 완료 + 정상 계정
        return const PostListScreen();
      },
    );
  }
}
