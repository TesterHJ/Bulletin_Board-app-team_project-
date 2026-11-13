
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'screens/post_list_screen.dart';
import 'screens/login_screen.dart';

import 'services/auth_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase 초기화
  await Firebase.initializeApp();

  // 알림 초기화는 앱 실행을 차단하지 않도록 처리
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
      stream: AuthService().authStateChanges,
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
        if (user != null) {
          return UserStatusCheckScreen(user: user);
        }

        return const LoginScreen();
      },
    );
  }
}

class UserStatusCheckScreen extends StatelessWidget {
  final User user;
  const UserStatusCheckScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          if (!snapshot.data!.exists) {
            // 회원 문서가 없는 경우 (방금 회원가입했거나 누락된 경우 자동 생성 후 통과)
            final isSuper = user.email == 'admin@test.com';
            FirebaseFirestore.instance.collection('users').doc(user.uid).set({
              'uid': user.uid,
              'email': user.email ?? '',
              'nickname': user.displayName ?? '사용자',
              'createdAt': FieldValue.serverTimestamp(),
              'isAdmin': isSuper,
              'role': isSuper ? 'admin' : 'user',
            });
            return const PostListScreen();
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final isDeleted = data['isDeleted'] == true;
          final isSuspended = data['isSuspended'] == true;
          Timestamp? suspendedUntil = data['suspendedUntil'];

          bool suspendedActive = false;
          if (isSuspended) {
            if (suspendedUntil == null) {
              suspendedActive = true; // 영구 정지
            } else if (DateTime.now().isBefore(suspendedUntil.toDate())) {
              suspendedActive = true; // 기간 정지 중
            }
          }

          if (isDeleted || suspendedActive) {
            FirebaseAuth.instance.signOut();

            WidgetsBinding.instance.addPostFrameCallback((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isDeleted
                      ? '삭제된 계정입니다.'
                      : '관리자에 의해 정지된 계정입니다.${suspendedUntil != null ? " (~${suspendedUntil.toDate().toString().split(" ")[0]})" : ""}'
                  ),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 4),
                ),
              );
            });

            return const LoginScreen();
          }
        }

        return const PostListScreen();
      },
    );
  }
}
