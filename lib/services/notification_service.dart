import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────
// 백그라운드 메시지 핸들러 (최상위 함수 필수)
// ─────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // 백그라운드에서는 FCM이 자동으로 알림을 표시함
  // 필요한 추가 처리가 있으면 여기에 작성
}

// ─────────────────────────────────────────────────────────────
// NotificationService
// ─────────────────────────────────────────────────────────────
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // Android 알림 채널
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'comment_notifications', // 채널 ID
    '댓글 알림',             // 채널 이름
    description: '내 게시물에 새 댓글이 달렸을 때 알림을 받습니다.',
    importance: Importance.high,
  );

  // ── 초기화 ──────────────────────────────────────────────────
  Future<void> initialize() async {
    // 1. 백그라운드 핸들러 등록
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 2. 알림 권한 요청
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    // 3. Android 알림 채널 생성
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // 4. flutter_local_notifications 초기화 (v18: named parameter)
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotifications.initialize(
      settings: initSettings,
    );

    // 5. 포그라운드 메시지 수신 → 로컬 알림 표시
    FirebaseMessaging.onMessage.listen(_showLocalNotification);

    // 6. FCM 토큰을 Firestore 사용자 문서에 저장
    await saveTokenToFirestore();

    // 7. 토큰 갱신 시 Firestore 업데이트
    _fcm.onTokenRefresh.listen((newToken) async {
      await _updateToken(newToken);
    });
  }

  // ── 로컬 알림 표시 (포그라운드) ─────────────────────────────
  void _showLocalNotification(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    // v18: show()의 모든 파라미터가 named parameter로 변경됨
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
    );
  }

  // ── FCM 토큰 Firestore 저장 ──────────────────────────────────
  Future<void> saveTokenToFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String? token;
    if (Platform.isIOS) {
      // iOS는 APNs 토큰이 준비된 후 FCM 토큰을 가져옴
      token = await _fcm.getAPNSToken() != null ? await _fcm.getToken() : null;
    } else {
      token = await _fcm.getToken();
    }
    if (token == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({'fcmToken': token}, SetOptions(merge: true));
  }

  Future<void> _updateToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'fcmToken': token});
  }

  // ── 알림 설정 On/Off ─────────────────────────────────────────
  static const _prefKey = 'comment_notification_enabled';

  /// [enabled] true → 알림 활성화, false → 알림 비활성화
  /// SharedPreferences(로컬)에 즉시 저장하고,
  /// 로그인된 사용자가 있으면 Firestore에도 동기화
  Future<void> setCommentNotificationEnabled(bool enabled) async {
    // 1. 로컬에 즉시 저장 (로그인 여부 무관)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, enabled);

    // 2. 로그인 상태면 Firestore에도 동기화 (서버 알림 필터용)
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'commentNotification': enabled}, SetOptions(merge: true));
    }
  }

  /// 현재 알림 설정 여부를 SharedPreferences(로컬)에서 읽어옴
  /// → 화면을 나갔다 와도 설정이 유지됨
  Future<bool> getCommentNotificationEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    // 저장된 값이 없으면 기본값 true (알림 켜진 상태)
    return prefs.getBool(_prefKey) ?? true;
  }

  // ── 댓글 알림 전송 (Firestore 경유 Cloud Functions 트리거용) ──
  /// 댓글 등록 시 호출. Firestore에 알림 요청 문서를 쓰면
  /// Cloud Functions 가 FCM을 통해 푸시를 보냄.
  /// (서버 없이 직접 FCM HTTP v1 API를 클라이언트에서 호출하는 것은
  ///  보안상 권장되지 않으므로 Firestore 트리거 방식을 사용)
  Future<void> requestCommentNotification({
    required String postAuthorId,
    required String postTitle,
    required String commenterName,
    required String postId,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    // 본인 게시물에 본인이 댓글 달 때는 알림 전송 안 함
    if (currentUser?.uid == postAuthorId) return;

    // 게시물 작성자의 알림 설정 & FCM 토큰 조회
    final authorDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(postAuthorId)
        .get();
    if (!authorDoc.exists) return;

    final authorData = authorDoc.data() as Map<String, dynamic>;
    final notificationEnabled = authorData['commentNotification'] ?? true;
    final fcmToken = authorData['fcmToken'] as String?;

    if (!notificationEnabled || fcmToken == null) return;

    // Firestore notifications 컬렉션에 알림 요청 문서 저장
    // → Cloud Functions의 onCreate 트리거가 이 문서를 감지해 FCM 전송
    await FirebaseFirestore.instance.collection('notifications').add({
      'type': 'comment',
      'recipientId': postAuthorId,
      'recipientToken': fcmToken,
      'postId': postId,
      'postTitle': postTitle,
      'commenterName': commenterName,
      'title': '새 댓글이 달렸어요 💬',
      'body': '$commenterName님이 "$postTitle" 게시물에 댓글을 남겼습니다.',
      'createdAt': FieldValue.serverTimestamp(),
      'sent': false,
    });
  }
}
