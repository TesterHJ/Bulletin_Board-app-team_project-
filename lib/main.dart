
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'screens/post_list_screen.dart';
import 'screens/login_screen.dart';

import 'services/auth_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase 초기화
  await Firebase.initializeApp();

  // FCM 및 로컬 알림 초기화
  await NotificationService.instance.initialize();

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

// Firebase 로그인 상태에 따른 화면 전환
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        // 로그인 상태 확인 중
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // 인증 상태 확인 오류
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                '인증 상태를 확인할 수 없습니다.',
              ),
            ),
          );
        }

        // 로그인된 사용자
        if (snapshot.hasData) {
          return const PostListScreen();
        }

        // 로그인되지 않은 사용자
        return const LoginScreen();
      },
    );
  }
}
