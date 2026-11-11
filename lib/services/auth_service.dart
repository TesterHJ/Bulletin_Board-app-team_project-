
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signUp({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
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
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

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
