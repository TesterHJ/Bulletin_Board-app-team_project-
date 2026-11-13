import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'post_detail_screen.dart';

class MyCommentsScreen extends StatefulWidget {
  const MyCommentsScreen({super.key});

  @override
  State<MyCommentsScreen> createState() => _MyCommentsScreenState();
}

class _MyCommentsScreenState extends State<MyCommentsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _groupedComments = [];

  @override
  void initState() {
    super.initState();
    _loadMyCommentsByPost();
  }

  Future<void> _loadMyCommentsByPost() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final postsSnap = await FirebaseFirestore.instance.collection('posts').get();

      // postId별로 사용자가 작성한 댓글 개수 및 게시물 정보를 집계
      Map<String, Map<String, dynamic>> postCommentMap = {};

      for (var postDoc in postsSnap.docs) {
        final postData = postDoc.data();
        final postId = postDoc.id;
        final postTitle = postData['title'] ?? '제목 없음';
        final postImageUrl = postData['imageUrl'];

        final commentsSnap = await postDoc.reference
            .collection('comments')
            .where('authorId', isEqualTo: user.uid)
            .get();

        // 삭제되지 않은 댓글만 카운트
        final userComments = commentsSnap.docs.where((doc) {
          final data = doc.data();
          return data['isDeleted'] != true;
        }).toList();

        if (userComments.isNotEmpty) {
          // 가장 최근에 작성한 댓글의 시간 찾기
          Timestamp? latestTime;
          for (var cDoc in userComments) {
            final cData = cDoc.data();
            final cTime = cData['createdAt'] as Timestamp?;
            if (cTime != null) {
              if (latestTime == null || cTime.compareTo(latestTime) > 0) {
                latestTime = cTime;
              }
            }
          }

          postCommentMap[postId] = {
            'postId': postId,
            'postTitle': postTitle,
            'postImageUrl': postImageUrl,
            'commentCount': userComments.length,
            'latestCreatedAt': latestTime,
          };
        }
      }

      // 최근 댓글 작성일 기준 정렬
      List<Map<String, dynamic>> sortedList = postCommentMap.values.toList();
      sortedList.sort((a, b) {
        final aTime = a['latestCreatedAt'] as Timestamp?;
        final bTime = b['latestCreatedAt'] as Timestamp?;
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime);
      });

      if (!mounted) return;
      setState(() {
        _groupedComments = sortedList;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('내 댓글 그룹화 로드 실패: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          '내가 쓴 댓글',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _groupedComments.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey),
                      SizedBox(height: 12),
                      Text('작성한 댓글이 있는 게시물이 없습니다.', style: TextStyle(color: Colors.grey, fontSize: 14)),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _groupedComments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = _groupedComments[index];
                    final postId = item['postId'];
                    final postTitle = item['postTitle'];
                    final postImageUrl = item['postImageUrl'];
                    final commentCount = item['commentCount'];

                    String dateStr = '';
                    final Timestamp? latestTime = item['latestCreatedAt'];
                    if (latestTime != null) {
                      final dt = latestTime.toDate();
                      dateStr = '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
                    }

                    return InkWell(
                      onTap: () {
                        if (postId != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PostDetailScreen(postId: postId),
                            ),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F8FA),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E5EA)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8ECEF),
                                borderRadius: BorderRadius.circular(10),
                                image: postImageUrl != null
                                    ? DecorationImage(
                                        image: NetworkImage(postImageUrl),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: postImageUrl == null
                                  ? const Icon(Icons.chat_bubble_outline, color: Color(0xFF1E60E6), size: 24)
                                  : null,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    postTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F1FD),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          '내 댓글 $commentCount개',
                                          style: const TextStyle(
                                            color: Color(0xFF1E60E6),
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        dateStr,
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF8A9098)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
