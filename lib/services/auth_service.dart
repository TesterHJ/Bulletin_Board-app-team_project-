
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  Stream<User?> get authStateChanges =>
      _auth.authStateChanges();

  Stream<User?> get userChanges =>
      _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  bool get isEmailVerified =>
      _auth.currentUser?.emailVerified ?? false;

  // 회원가입
  Future<void> signUp({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final credential =
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('회원가입에 실패했습니다.');
    }

    await user.updateDisplayName(nickname.trim());

    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email,
      'nickname': nickname.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 가입 완료 후 이메일 인증 메일 발송
    await user.sendEmailVerification();
  }

  // 로그인
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // 이메일 인증 메일 재발송
  Future<void> sendVerificationEmail() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('로그인이 필요합니다.');
    }

    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null) {
      throw Exception('사용자 정보를 확인할 수 없습니다.');
    }

    if (refreshedUser.emailVerified) {
      return;
    }

    await refreshedUser.sendEmailVerification();
  }

  // 이메일 인증 상태 새로고침
  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;

    if (user == null) {
      return false;
    }

    await user.reload();

    return _auth.currentUser?.emailVerified ?? false;
  }

  // 비밀번호 재설정 이메일 발송
  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // 로그아웃
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // 오류 메시지
  String getErrorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return '이미 가입된 이메일입니다.';

        case 'invalid-email':
          return '이메일 형식이 올바르지 않습니다.';

        case 'weak-password':
          return '비밀번호가 너무 약합니다.';

        case 'wrong-password':
        case 'invalid-credential':
        case 'user-not-found':
          return '이메일 또는 비밀번호를 확인해주세요.';

        case 'too-many-requests':
          return '요청이 너무 많습니다. 잠시 후 다시 시도해주세요.';

        case 'network-request-failed':
          return '네트워크 연결을 확인해주세요.';

        case 'user-disabled':
          return '사용이 중지된 계정입니다.';

        case 'requires-recent-login':
          return '보안을 위해 다시 로그인한 후 시도해주세요.';

        case 'operation-not-allowed':
          return 'Firebase 인증 설정을 확인해주세요.';

        case 'invalid-action-code':
        case 'expired-action-code':
          return '인증 링크가 만료되었거나 유효하지 않습니다.';

        default:
          return error.message ?? '인증 중 오류가 발생했습니다.';
      }
    }

    if (error is FirebaseException &&
        error.plugin == 'cloud_firestore') {
      return '회원 정보 저장에 실패했습니다. 관리자에게 문의해주세요.';
    }

    return '오류가 발생했습니다. 다시 시도해주세요.';
  }
}
