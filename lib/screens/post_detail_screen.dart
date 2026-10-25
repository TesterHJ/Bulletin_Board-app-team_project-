import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/post_model.dart';
import 'post_form_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;
  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    final batch = FirebaseFirestore.instance.batch();

    final commentRef = FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.postId)
        .collection('comments')
        .doc();

    batch.set(commentRef, {
      'authorId': user?.uid ?? 'guest',
      'authorName': user?.displayName ?? '테스터2',
      'content': text,
      'createdAt': FieldValue.serverTimestamp(),
    });

    final postRef = FirebaseFirestore.instance.collection('posts').doc(widget.postId);
    batch.update(postRef, {'commentCount': FieldValue.increment(1)});

    await batch.commit();
    _commentController.clear();
  }

  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('게시글 삭제'),
        content: const Text('정말 삭제하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('삭제', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('posts').doc(widget.postId).delete();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('posts').doc(widget.postId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Scaffold(backgroundColor: Colors.white, body: Center(child: CircularProgressIndicator()));
        }
        final post = Post.fromFirestore(snapshot.data!);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text('게시글 상세', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 17)),
            centerTitle: true,
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
                  children: [
                    // 제목 및 메뉴 버튼
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            post.title,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                        ),
                        Theme(
                          data: Theme.of(context).copyWith(
                            popupMenuTheme: PopupMenuThemeData(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 3,
                            ),
                          ),
                          child: PopupMenuButton<String>(
                            icon: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade300)),
                              child: const Icon(Icons.more_vert, size: 18, color: Colors.black54),
                            ),
                            onSelected: (val) {
                              if (val == 'edit') {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => PostFormScreen(post: post)));
                              } else if (val == 'delete') {
                                _deletePost();
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                height: 38,
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_note, size: 18, color: Colors.black87),
                                    SizedBox(width: 8),
                                    Text('수정', style: TextStyle(fontSize: 14)),
                                  ],
                                ),
                              ),
                              PopupMenuDivider(height: 1),
                              PopupMenuItem(
                                value: 'delete',
                                height: 38,
                                child: Row(
                                  children: [
                                    Icon(Icons.close, size: 18, color: Colors.black87),
                                    SizedBox(width: 8),
                                    Text('삭제', style: TextStyle(fontSize: 14)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 작성자 프로필 정보 영역
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.blue.shade100,
                          child: const Icon(Icons.person, color: Color(0xFF1E60E6), size: 22),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                            Text(
                              '${post.createdAt.year}.${post.createdAt.month.toString().padLeft(2, '0')}.${post.createdAt.day.toString().padLeft(2, '0')} ${post.createdAt.hour.toString().padLeft(2, '0')}:${post.createdAt.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(color: Color(0xFF8A9098), fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 본문 이미지 (이미지가 있으면 출력, 대안1에서는 null이면 숨김)
                    if (post.imageUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(post.imageUrl!, height: 180, width: double.infinity, fit: BoxFit.cover),
                      ),
                    if (post.imageUrl != null) const SizedBox(height: 16),

                    // 본문 내용
                    Text(
                      post.content,
                      style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.black87),
                    ),
                    const SizedBox(height: 20),

                    // 좋아요 및 댓글 수 아이콘
                    Row(
                      children: [
                        const Icon(Icons.favorite_border, size: 18, color: Color(0xFF8A9098)),
                        const SizedBox(width: 4),
                        Text('${post.likeCount}', style: const TextStyle(fontSize: 13, color: Color(0xFF8A9098))),
                        const SizedBox(width: 12),
                        const Icon(Icons.chat_bubble_outline, size: 18, color: Color(0xFF8A9098)),
                        const SizedBox(width: 4),
                        Text('${post.commentCount}', style: const TextStyle(fontSize: 13, color: Color(0xFF8A9098))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Color(0xFFECEFF1), thickness: 1),
                    const SizedBox(height: 8),

                    // 댓글 카운트
                    Text('댓글 ${post.commentCount}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 12),

                    // 댓글 리스트
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('posts')
                          .doc(widget.postId)
                          .collection('comments')
                          .orderBy('createdAt', descending: false)
                          .snapshots(),
                      builder: (context, commentSnap) {
                        final comments = commentSnap.data?.docs ?? [];
                        if (comments.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(child: Text('첫 댓글을 남겨보세요.', style: TextStyle(color: Color(0xFF8A9098)))),
                          );
                        }
                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: comments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14),
                          itemBuilder: (context, idx) {
                            final comment = Comment.fromFirestore(comments[idx]);
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Colors.grey.shade200,
                                  child: const Icon(Icons.person, color: Colors.grey, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(comment.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      const SizedBox(height: 2),
                                      Text(comment.content, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${comment.createdAt.year}.${comment.createdAt.month.toString().padLeft(2, '0')}.${comment.createdAt.day.toString().padLeft(2, '0')} ${comment.createdAt.hour.toString().padLeft(2, '0')}:${comment.createdAt.minute.toString().padLeft(2, '0')}',
                                        style: const TextStyle(color: Color(0xFF8A9098), fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),

              // 4. 하단 라운드 댓글 입력 바
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFECEFF1))),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      // 위치/사진 핀 형태 아이콘
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey.shade300),
                        child: const Icon(Icons.location_on, size: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      // 라운드 텍스트 필드
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F5F7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: TextField(
                            controller: _commentController,
                            style: const TextStyle(fontSize: 14),
                            decoration: const InputDecoration(
                              hintText: '댓글을 입력하세요.',
                              hintStyle: TextStyle(color: Color(0xFF9EA3A8), fontSize: 13),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // 전송 화살표
                      IconButton(
                        icon: const Icon(Icons.send_rounded, color: Color(0xFF1E60E6), size: 24),
                        onPressed: _addComment,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}