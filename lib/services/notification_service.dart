
import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
    ) async {
  // 백그라운드 알림은 FCM에서 처리
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
  NotificationService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;

  bool _initialized = false;
  bool _permissionGranted = false;

  static const AndroidNotificationChannel _channel =
  AndroidNotificationChannel(
    'comment_notifications',
    '댓글 알림',
    description: '내 게시물에 새 댓글이 달렸을 때 알림을 받습니다.',
    importance: Importance.high,
  );

  static const String _prefKey =
      'comment_notification_enabled';
  static const String _popularPrefKey =
      'popular_notification_enabled';

  // 알림 서비스 초기화
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    // 로그인 상태 감지
    _authSubscription = _auth.authStateChanges().listen(
          (user) {
        if (user != null && _permissionGranted) {
          unawaited(_saveTokenSafely(user));
        }
      },
      onError: (Object error) {
        print('인증 상태 확인 오류: $error');
      },
    );

    // FCM 토큰 갱신 감지
    _tokenSubscription = _fcm.onTokenRefresh.listen(
          (token) {
        final user = _auth.currentUser;

        if (user != null && _permissionGranted) {
          unawaited(_updateTokenSafely(user, token));
        }
      },
      onError: (Object error) {
        print('FCM 토큰 갱신 오류: $error');
      },
    );

    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      _permissionGranted =
          settings.authorizationStatus ==
              AuthorizationStatus.authorized ||
              settings.authorizationStatus ==
                  AuthorizationStatus.provisional;

      if (!_permissionGranted) {
        print('알림 권한이 허용되지 않았습니다.');
        return;
      }

      // Android 알림 채널 생성
      await _localNotifications
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      // 로컬 알림 초기화
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        ),
        iOS: DarwinInitializationSettings(),
      );

      await _localNotifications.initialize(
        settings: initSettings,
      );

      // 포그라운드 알림 수신
      _messageSubscription =
          FirebaseMessaging.onMessage.listen(
            _showLocalNotification,
          );

      // 이미 로그인한 사용자 처리
      final user = _auth.currentUser;

      if (user != null) {
        unawaited(_saveTokenSafely(user));
      }

      print('알림 서비스 초기화 완료');
    } catch (error) {
      print('알림 서비스 초기화 오류: $error');
    }
  }

  // 알림 표시
  void _showLocalNotification(RemoteMessage message) {
    final notification = message.notification;

    if (notification == null) return;

    unawaited(
      _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      ).catchError((Object error) {
        print('로컬 알림 표시 오류: $error');
      }),
    );
  }

  // 로그인한 사용자의 FCM 토큰 저장
  Future<void> saveTokenToFirestore() async {
    final user = _auth.currentUser;

    if (user == null || !_permissionGranted) return;

    await _saveTokenSafely(user);
  }

  Future<void> _saveTokenSafely(User user) async {
    try {
      String? token;

      if (Platform.isIOS) {
        final apnsToken = await _fcm.getAPNSToken();

        if (apnsToken == null) return;
      }

      token = await _fcm.getToken();

      if (token == null) return;

      await _updateTokenSafely(user, token);
    } catch (error) {
      print('FCM 토큰 조회 오류: $error');
    }
  }

  Future<void> _updateTokenSafely(
      User user,
      String token,
      ) async {
    try {
      // 로그인 도중 계정이 바뀐 경우 저장하지 않음
      if (_auth.currentUser?.uid != user.uid) return;

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set({
        'fcmToken': token,
      }, SetOptions(merge: true));

      print('FCM 토큰 저장 완료');
    } on FirebaseException catch (error) {
      print('FCM 토큰 Firestore 저장 실패: ${error.code}');
    } catch (error) {
      print('FCM 토큰 저장 오류: $error');
    }
  }

  // 알림 설정 On/Off
  Future<void> setCommentNotificationEnabled(
      bool enabled,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_prefKey, enabled);

    final user = _auth.currentUser;

    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .update({
      'commentNotification': enabled,
    });
  }

  // 현재 알림 설정 조회
  Future<bool> getCommentNotificationEnabled() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_prefKey) ?? true;
  }

  // 인기글 알림 설정 On/Off
  Future<void> setPopularNotificationEnabled(
      bool enabled,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_popularPrefKey, enabled);

    final user = _auth.currentUser;

    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .update({
      'popularNotification': enabled,
    });
  }

  // 현재 인기글 알림 설정 조회
  Future<bool> getPopularNotificationEnabled() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_popularPrefKey) ?? true;
  }

  // 댓글 알림 요청
  Future<void> requestCommentNotification({
    required String postAuthorId,
    required String postTitle,
    required String commenterName,
    required String postId,
  }) async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) return;

    // 본인 게시물에는 알림 전송하지 않음
    if (currentUser.uid == postAuthorId) return;

    // 게시물 작성자의 알림 설정 확인
    final authorDoc = await _firestore
        .collection('users')
        .doc(postAuthorId)
        .get();

    if (!authorDoc.exists) return;

    final authorData = authorDoc.data();

    if (authorData == null) return;

    final notificationEnabled =
        authorData['commentNotification'] ?? true;

    // 알림 설정이 꺼져있는 경우에만 전송 안 함 (fcmToken 여부와 상관없이 인앱 알림함에 저장)
    if (notificationEnabled != true) {
      return;
    }

    final fcmToken = authorData['fcmToken'] as String?;

    // Firestore notifications 컬렉션에 알림 저장 (인앱 알림함 및 Cloud Functions 공용)
    await _firestore.collection('notifications').add({
      'type': 'comment',
      'recipientId': postAuthorId,
      'recipientToken': fcmToken ?? '',
      'postId': postId,
      'postTitle': postTitle,
      'commenterName': commenterName,
      'title': '새 댓글이 달렸어요',
      'body':
      '$commenterName님이 "$postTitle" 게시물에 댓글을 남겼습니다.',
      'createdAt': FieldValue.serverTimestamp(),
      'sent': false,
    });
  }

  // 실시간 인기글 알림 요청
  Future<void> requestPopularPostNotification({
    required String postAuthorId,
    required String postTitle,
    required String postId,
  }) async {
    // 게시물 작성자의 알림 설정 확인
    final authorDoc = await _firestore
        .collection('users')
        .doc(postAuthorId)
        .get();

    if (!authorDoc.exists) return;

    final authorData = authorDoc.data();

    if (authorData == null) return;

    final notificationEnabled =
        authorData['popularNotification'] ?? true;

    // 알림 설정이 꺼져있는 경우에만 전송 안 함 (fcmToken 여부와 상관없이 인앱 알림함에 저장)
    if (notificationEnabled != true) {
      return;
    }

    final fcmToken = authorData['fcmToken'] as String?;

    // Firestore notifications 컬렉션에 알림 저장 (인앱 알림함 및 Cloud Functions 공용)
    await _firestore.collection('notifications').add({
      'type': 'popular',
      'recipientId': postAuthorId,
      'recipientToken': fcmToken ?? '',
      'postId': postId,
      'postTitle': postTitle,
      'title': '실시간 인기글 등극 🔥',
      'body': '작성하신 "$postTitle" 게시글이 실시간 인기글에 선정되었습니다!',
      'createdAt': FieldValue.serverTimestamp(),
      'sent': false,
    });
  }

  // 앱 종료 시 구독 해제용
  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();

    _authSubscription = null;
    _tokenSubscription = null;
    _messageSubscription = null;

    _initialized = false;
  }
}
