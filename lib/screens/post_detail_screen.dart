
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/post_model.dart';
import '../services/notification_service.dart';
import '../services/post_view_service.dart';
import 'post_form_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;

  const PostDetailScreen({
    super.key,
    required this.postId,
  });

  @override
  State<PostDetailScreen> createState() =>
      _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController =
  TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();

  String? _replyToCommentId;
  String? _replyToAuthorName;

  // 게시글 상세 화면에 처음 진입할 때 조회수 기록
  @override
  void initState() {
    super.initState();
    _recordPostView();
  }

  Future<void> _recordPostView() async {
    try {
      await PostViewService.recordView(widget.postId);
    } on FirebaseException catch (e) {
      debugPrint('게시글 조회수 기록 실패: ${e.code}');
    } catch (e) {
      debugPrint('게시글 조회수 기록 실패: $e');
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  // 게시글 신고
  Future<void> _reportPost(Post post) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && post.authorId == user.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('본인이 작성한 게시물은 신고할 수 없습니다.')),
      );
      return;
    }

    final reasons = [
      '부적절한 내용 / 욕설',
      '광고 / 스팸',
      '도배 / 중복 게시',
      '기타',
    ];

    String selectedReason = reasons.first;
    final customReasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.report_problem_outlined,
                    color: Colors.redAccent,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    '게시글 신고',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '신고 사유를 선택해주세요.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedReason,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        isDense: true,
                      ),
                      items: reasons.map((reason) {
                        return DropdownMenuItem<String>(
                          value: reason,
                          child: Text(
                            reason,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedReason = value;
                          });
                        }
                      },
                    ),
                    if (selectedReason == '기타') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customReasonController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: '신고 사유를 직접 입력해주세요.',
                          hintStyle: TextStyle(fontSize: 12),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      '정말 이 게시글을 신고하시겠습니까?\n'
                          '허위 신고 시 제재를 받을 수 있습니다.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.redAccent,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(
                    '취소',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(
                    '신고 접수',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    try {
      if (confirmed == true) {
        final finalReason = selectedReason == '기타'
            ? (customReasonController.text.trim().isEmpty
            ? '기타 (사유 미작성)'
            : customReasonController.text.trim())
            : selectedReason;

        final user = FirebaseAuth.instance.currentUser;
        final firestore = FirebaseFirestore.instance;
        final batch = firestore.batch();

        final reportDoc =
        firestore.collection('reports').doc();

        batch.set(reportDoc, {
          'postId': post.id,
          'postTitle': post.title,
          'postAuthorName': post.authorName,
          'reporterId': user?.uid ?? 'guest',
          'reason': finalReason,
          'createdAt': FieldValue.serverTimestamp(),
        });

        final postDoc =
        firestore.collection('posts').doc(post.id);

        batch.update(postDoc, {
          'reportCount': FieldValue.increment(1),
        });

        await batch.commit();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('신고가 정상적으로 접수되었습니다.'),
            ),
          );
        }
      }
    } finally {
      customReasonController.dispose();
    }
  }

  // 댓글 및 대댓글 등록
  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    final commentRef = firestore
        .collection('posts')
        .doc(widget.postId)
        .collection('comments')
        .doc();

    batch.set(commentRef, {
      'authorId': user?.uid ?? 'guest',
      'authorName': user?.displayName ?? '테스터2',
      'content': text,
      'createdAt': FieldValue.serverTimestamp(),
      'parentId': _replyToCommentId,
      'isDeleted': false,
    });

    final postRef =
    firestore.collection('posts').doc(widget.postId);

    batch.update(postRef, {
      'commentCount': FieldValue.increment(1),
    });

    final postSnap = await postRef.get();
    await batch.commit();

    // 댓글 등록 후 작성자에게 알림 요청
    if (postSnap.exists) {
      final postData =
      postSnap.data() as Map<String, dynamic>;

      final postAuthorId =
          postData['authorId'] as String? ?? '';

      final postTitle =
          postData['title'] as String? ?? '게시글';

      final commenterName =
          user?.displayName ?? '테스터2';

      await NotificationService.instance
          .requestCommentNotification(
        postAuthorId: postAuthorId,
        postTitle: postTitle,
        commenterName: commenterName,
        postId: widget.postId,
      );
    }

    _commentController.clear();

    if (!mounted) return;

    setState(() {
      _replyToCommentId = null;
      _replyToAuthorName = null;
    });

    _commentFocusNode.unfocus();
  }

  // 댓글 소프트 삭제
  Future<void> _deleteComment(
      String commentId,
      String authorId,
      ) async {
    final currentUser =
        FirebaseAuth.instance.currentUser;

    final currentUserId =
        currentUser?.uid ?? 'guest';

    const bool isAdmin = false;

    final canDelete =
        authorId == currentUserId || isAdmin;

    if (!canDelete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '댓글 작성자 또는 관리자만 삭제할 수 있습니다.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          '댓글 삭제',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: const Text('댓글을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text(
              '아니오',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text(
              '예',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .doc(commentId)
          .update({
        'isDeleted': true,
      });
    }
  }

  // 게시글 삭제
  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('게시글 삭제'),
        content: const Text('정말 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text(
              '삭제',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .delete();

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser =
        FirebaseAuth.instance.currentUser;

    final currentUserId =
        currentUser?.uid ?? 'guest';

    final email = currentUser?.email ?? '';
    final bool isAdmin = email == 'admin@test.com';

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: Text('게시글을 불러오지 못했습니다.'),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (!snapshot.data!.exists) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: Text('게시글이 존재하지 않습니다.'),
            ),
          );
        }

        final post = Post.fromFirestore(
          snapshot.data!,
        );

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.black87,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              '게시글 상세',
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            centerTitle: true,
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  children: [
                    // 제목 및 수정/삭제/신고 메뉴
                    Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            post.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Theme(
                          data: Theme.of(context).copyWith(
                            popupMenuTheme:
                            PopupMenuThemeData(
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(10),
                              ),
                              elevation: 3,
                            ),
                          ),
                          child: PopupMenuButton<String>(
                            icon: Container(
                              padding:
                              const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              child: const Icon(
                                Icons.more_vert,
                                size: 18,
                                color: Colors.black54,
                              ),
                            ),
                            onSelected: (value) {
                              final canEdit =
                                  post.authorId ==
                                      currentUserId;

                              final canDelete =
                                  canEdit || isAdmin;

                              if (value == 'edit') {
                                if (!canEdit) {
                                  ScaffoldMessenger.of(
                                    context,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        '작성자만 수정할 수 있습니다.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PostFormScreen(
                                          post: post,
                                        ),
                                  ),
                                );
                              } else if (
                              value == 'delete') {
                                if (!canDelete) {
                                  ScaffoldMessenger.of(
                                    context,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        '작성자 또는 관리자만 삭제할 수 있습니다.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                _deletePost();
                              } else if (
                              value == 'report') {
                                _reportPost(post);
                              }
                            },
                            itemBuilder: (_) {
                              final canEdit =
                                  post.authorId ==
                                      currentUserId;

                              final canDelete =
                                  canEdit || isAdmin;

                              final items =
                              <PopupMenuEntry<String>>[];

                              if (canEdit) {
                                items.add(
                                  const PopupMenuItem(
                                    value: 'edit',
                                    height: 38,
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.edit_note,
                                          size: 18,
                                          color: Colors.black87,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          '수정',
                                          style: TextStyle(
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );

                                items.add(
                                  const PopupMenuDivider(
                                    height: 1,
                                  ),
                                );
                              }

                              if (canDelete) {
                                items.add(
                                  const PopupMenuItem(
                                    value: 'delete',
                                    height: 38,
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.close,
                                          size: 18,
                                          color: Colors.redAccent,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          '삭제',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );

                                items.add(
                                  const PopupMenuDivider(
                                    height: 1,
                                  ),
                                );
                              }

                              items.add(
                                const PopupMenuItem(
                                  value: 'report',
                                  height: 38,
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.report_problem_outlined,
                                        size: 18,
                                        color: Colors.black87,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        '신고',
                                        style: TextStyle(
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );

                              return items;
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // 작성자 정보
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor:
                          Colors.blue.shade100,
                          child: const Icon(
                            Icons.person,
                            color: Color(0xFF1E60E6),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.authorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              '${post.createdAt.year}.'
                                  '${post.createdAt.month.toString().padLeft(2, '0')}.'
                                  '${post.createdAt.day.toString().padLeft(2, '0')} '
                                  '${post.createdAt.hour.toString().padLeft(2, '0')}:'
                                  '${post.createdAt.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                color: Color(0xFF8A9098),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // 게시글 이미지
                    if (post.imageUrl != null)
                      ClipRRect(
                        borderRadius:
                        BorderRadius.circular(12),
                        child: Image.network(
                          post.imageUrl!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),

                    if (post.imageUrl != null)
                      const SizedBox(height: 16),

                    // 게시글 본문
                    Text(
                      post.content,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.6,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 좋아요 / 댓글 / 조회수
                    Row(
                      children: [
                        const Icon(
                          Icons.favorite_border,
                          size: 18,
                          color: Color(0xFF8A9098),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${post.likeCount}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8A9098),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.chat_bubble_outline,
                          size: 18,
                          color: Color(0xFF8A9098),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${post.commentCount}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8A9098),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // 새로 추가한 조회수 표시
                        const Icon(
                          Icons.visibility_outlined,
                          size: 18,
                          color: Color(0xFF8A9098),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${post.viewCount}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8A9098),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(
                      color: Color(0xFFECEFF1),
                      thickness: 1,
                    ),
                    const SizedBox(height: 8),

                    Text(
                      '댓글 ${post.commentCount}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // 댓글 및 대댓글 목록
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('posts')
                          .doc(widget.postId)
                          .collection('comments')
                          .orderBy(
                        'createdAt',
                        descending: false,
                      )
                          .snapshots(),
                      builder: (context, commentSnap) {
                        final rawDocs =
                            commentSnap.data?.docs ?? [];

                        if (rawDocs.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 24,
                            ),
                            child: Center(
                              child: Text(
                                '첫 댓글을 남겨보세요.',
                                style: TextStyle(
                                  color: Color(0xFF8A9098),
                                ),
                              ),
                            ),
                          );
                        }

                        final parentDocs =
                        rawDocs.where((doc) {
                          final data =
                          doc.data() as Map<String, dynamic>;
                          return data['parentId'] == null;
                        }).toList();

                        return ListView.separated(
                          shrinkWrap: true,
                          physics:
                          const NeverScrollableScrollPhysics(),
                          itemCount: parentDocs.length,
                          separatorBuilder: (_, _) =>
                          const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final parentDoc =
                            parentDocs[index];

                            final parentData =
                            parentDoc.data()
                            as Map<String, dynamic>;

                            final parentId =
                                parentDoc.id;

                            final replyDocs =
                            rawDocs.where((doc) {
                              final data =
                              doc.data()
                              as Map<String, dynamic>;

                              return data['parentId'] ==
                                  parentId;
                            }).toList();

                            return Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                _buildCommentRow(
                                  commentId: parentId,
                                  data: parentData,
                                  isReply: false,
                                  currentUserId:
                                  currentUserId,
                                  isAdmin: isAdmin,
                                ),
                                if (replyDocs.isNotEmpty)
                                  ...replyDocs.map(
                                        (replyDoc) =>
                                        _buildCommentRow(
                                          commentId:
                                          replyDoc.id,
                                          data: replyDoc.data()
                                          as Map<String, dynamic>,
                                          isReply: true,
                                          currentUserId:
                                          currentUserId,
                                          isAdmin: isAdmin,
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

              // 답글 작성 대상 표시
              if (_replyToCommentId != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  color: const Color(0xFFEFF3F8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.subdirectory_arrow_right,
                        size: 16,
                        color: Color(0xFF1E60E6),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_replyToAuthorName ?? '사용자'} 님에게 답글 작성 중',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1E60E6),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _replyToCommentId = null;
                            _replyToAuthorName = null;
                          });
                        },
                        child: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),

              // 댓글 입력창
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(
                      color: Color(0xFFECEFF1),
                    ),
                  ),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey.shade300,
                        ),
                        child: const Icon(
                          Icons.location_on,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F5F7),
                            borderRadius:
                            BorderRadius.circular(20),
                          ),
                          child: TextField(
                            controller: _commentController,
                            focusNode: _commentFocusNode,
                            style: const TextStyle(
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText:
                              _replyToCommentId == null
                                  ? '댓글을 입력하세요.'
                                  : '답글을 입력하세요.',
                              hintStyle: const TextStyle(
                                color: Color(0xFF9EA3A8),
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                              const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Color(0xFF1E60E6),
                          size: 24,
                        ),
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

  // 댓글 및 대댓글 표시
  Widget _buildCommentRow({
    required String commentId,
    required Map<String, dynamic> data,
    required bool isReply,
    required String currentUserId,
    required bool isAdmin,
  }) {
    final String authorId =
        data['authorId'] ?? '';

    final String authorName =
        data['authorName'] ?? '익명';

    final String content =
        data['content'] ?? '';

    final bool isDeleted =
        data['isDeleted'] ?? false;

    final Timestamp? timestamp =
    data['createdAt'] as Timestamp?;

    final DateTime createdAt =
        timestamp?.toDate() ?? DateTime.now();

    final bool canDelete =
        authorId == currentUserId || isAdmin;

    return Padding(
      padding: EdgeInsets.only(
        left: isReply ? 28 : 0,
        top: isReply ? 8 : 0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isReply)
            const Padding(
              padding: EdgeInsets.only(
                top: 6,
                right: 6,
              ),
              child: Icon(
                Icons.subdirectory_arrow_right,
                size: 16,
                color: Color(0xFF9EA3A8),
              ),
            ),
          CircleAvatar(
            radius: isReply ? 14 : 16,
            backgroundColor: isReply
                ? Colors.grey.shade100
                : Colors.grey.shade200,
            child: Icon(
              Icons.person,
              color: Colors.grey,
              size: isReply ? 16 : 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      authorName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize:
                        isReply ? 12.5 : 13,
                        color: isDeleted
                            ? Colors.grey
                            : Colors.black87,
                      ),
                    ),
                    const Spacer(),
                    if (!isDeleted && canDelete)
                      GestureDetector(
                        onTap: () =>
                            _deleteComment(
                              commentId,
                              authorId,
                            ),
                        child: const Padding(
                          padding:
                          EdgeInsets.symmetric(
                            horizontal: 4,
                          ),
                          child: Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Color(0xFF9EA3A8),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                if (isDeleted)
                  const Text(
                    '댓글이 삭제되었습니다.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF9EA3A8),
                      fontStyle: FontStyle.italic,
                    ),
                  )
                else
                  Text(
                    content,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${createdAt.year}.'
                          '${createdAt.month.toString().padLeft(2, '0')}.'
                          '${createdAt.day.toString().padLeft(2, '0')} '
                          '${createdAt.hour.toString().padLeft(2, '0')}:'
                          '${createdAt.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        color: Color(0xFF8A9098),
                        fontSize: 11,
                      ),
                    ),
                    if (!isReply && !isDeleted) ...[
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _replyToCommentId =
                                commentId;
                            _replyToAuthorName =
                                authorName;
                          });

                          _commentFocusNode
                              .requestFocus();
                        },
                        child: const Text(
                          '답글',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E60E6),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
