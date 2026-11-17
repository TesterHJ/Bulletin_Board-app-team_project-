
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PostViewService {
  PostViewService._();

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // 게시글 최초 조회 시 조회수 증가
  static Future<bool> recordView(String postId) async {
    final user = _auth.currentUser;

    if (user == null) {
      return false;
    }

    final postRef =
    _firestore.collection('posts').doc(postId);

    final viewRef =
    postRef.collection('views').doc(user.uid);

    return _firestore.runTransaction<bool>(
          (transaction) async {
        // 트랜잭션에서는 읽기 작업을 먼저 수행
        final postSnapshot =
        await transaction.get(postRef);

        final viewSnapshot =
        await transaction.get(viewRef);

        if (!postSnapshot.exists) {
          return false;
        }

        // 이미 조회한 사용자는 중복 증가하지 않음
        if (viewSnapshot.exists) {
          return false;
        }

        final data = postSnapshot.data();

        final currentViewCount =
            (data?['viewCount'] as num?)?.toInt() ?? 0;

        // 조회수 증가
        transaction.update(postRef, {
          'viewCount': currentViewCount + 1,
        });

        // 사용자별 조회 기록 생성
        transaction.set(viewRef, {
          'userId': user.uid,
          'viewedAt': FieldValue.serverTimestamp(),
        });

        return true;
      },
    );
  }
}
