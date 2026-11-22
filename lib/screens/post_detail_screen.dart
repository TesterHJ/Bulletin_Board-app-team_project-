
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
  bool _isUpdatingLike = false;
  bool _isSubmittingComment = false;
  bool _isAdmin = false;

  DocumentReference<Map<String, dynamic>> get _postRef =>
      FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId);

  @override
  void initState() {
    super.initState();
    _recordPostView();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      bool isAdmin = false;

      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          if (data['isAdmin'] == true || data['role'] == 'admin' || data['isSuperAdmin'] == true || data['role'] == 'super_admin') {
            isAdmin = true;
          }
        }
      } catch (e) {
        debugPrint('관리자 권한 확인 실패: $e');
      }

      if (!mounted) return;
      setState(() {
        _isAdmin = isAdmin;
      });
    }
  }

  Future<void> _recordPostView() async {
    try {
      await PostViewService.recordView(widget.postId);
    } on FirebaseException catch (e) {
      debugPrint('조회수 기록 실패: ${e.code}');
    } catch (e) {
      debugPrint('조회수 기록 실패: $e');
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // =========================================
  // 좋아요 등록 / 취소
  // =========================================
  Future<void> _toggleLike() async {
    if (_isUpdatingLike) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('로그인 후 추천할 수 있습니다.');
      return;
    }

    setState(() {
      _isUpdatingLike = true;
    });

    try {
      final likeRef = _postRef
          .collection('likes')
          .doc(user.uid);

      bool becamePopular = false;
      String postAuthorId = '';
      String postTitle = '';

      await FirebaseFirestore.instance.runTransaction(
            (transaction) async {
          final postSnapshot =
          await transaction.get(_postRef);

          final likeSnapshot =
          await transaction.get(likeRef);

          if (!postSnapshot.exists) {
            throw Exception('게시글이 존재하지 않습니다.');
          }

          final postData = postSnapshot.data()!;

          final currentCount =
              (postData['likeCount'] as num?)?.toInt() ?? 0;
          final alreadyNotifiedPopular =
              postData['isPopularNotified'] as bool? ?? false;

          postAuthorId = postData['authorId'] as String? ?? '';
          postTitle = postData['title'] as String? ?? '게시글';

          if (likeSnapshot.exists) {
            // 이미 추천했다면 추천 취소
            if (currentCount <= 0) {
              throw Exception('추천수 데이터가 올바르지 않습니다.');
            }

            transaction.delete(likeRef);

            transaction.update(_postRef, {
              'likeCount': currentCount - 1,
            });
          } else {
            // 추천하지 않았다면 추천 등록
            transaction.set(likeRef, {
              'userId': user.uid,
              'createdAt': FieldValue.serverTimestamp(),
            });

            final newCount = currentCount + 1;
            final Map<String, dynamic> updateData = {
              'likeCount': newCount,
            };

            // 추천수 1개 이상이 되면 실시간 인기글 조건 달성 (최초 1회만 알림 발송)
            if (newCount >= 1 && !alreadyNotifiedPopular) {
              updateData['isPopularNotified'] = true;
              becamePopular = true;
            }

            transaction.update(_postRef, updateData);
          }
        },
      );

      // 인기글 조건 달성 시 작성자에게 알림 요청
      if (becamePopular && postAuthorId.isNotEmpty) {
        NotificationService.instance.requestPopularPostNotification(
          postAuthorId: postAuthorId,
          postTitle: postTitle,
          postId: widget.postId,
        );
      }
    } on FirebaseException catch (e) {
      debugPrint(
        '좋아요 오류: ${e.code} / ${e.message}',
      );

      if (e.code == 'permission-denied') {
        _showMessage(
          '추천 권한이 없습니다. Firestore 규칙을 확인해주세요.',
        );
      } else {
        _showMessage('추천 처리 실패: ${e.code}');
      }
    } catch (e) {
      debugPrint('좋아요 오류: $e');
      _showMessage('추천 처리에 실패했습니다.');
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingLike = false;
        });
      }
    }
  }

  // =========================================
  // 게시글 신고
  // =========================================
  Future<void> _reportPost(Post post) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null && post.authorId == user.uid) {
      _showMessage('본인이 작성한 게시물은 신고할 수 없습니다.');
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
      builder: (dialogContext) {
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
                  ),
                  SizedBox(width: 8),
                  Text(
                    '게시글 신고',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('신고 사유를 선택해주세요.'),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedReason,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: reasons.map((reason) {
                        return DropdownMenuItem(
                          value: reason,
                          child: Text(reason),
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
                          hintText: '신고 사유를 입력해주세요.',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      '허위 신고 시 제재를 받을 수 있습니다.',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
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
                    '신고 접수',
                    style: TextStyle(
                      color: Colors.redAccent,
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
      if (confirmed != true) return;

      final reason = selectedReason == '기타'
          ? (customReasonController.text.trim().isEmpty
          ? '기타 (사유 미작성)'
          : customReasonController.text.trim())
          : selectedReason;

      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      final reportRef =
      firestore.collection('reports').doc();

      batch.set(reportRef, {
        'postId': post.id,
        'postTitle': post.title,
        'postAuthorName': post.authorName,
        'reporterId': user?.uid ?? 'guest',
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.update(_postRef, {
        'reportCount': FieldValue.increment(1),
      });

      await batch.commit();

      _showMessage('신고가 정상적으로 접수되었습니다.');
    } on FirebaseException catch (e) {
      debugPrint('신고 실패: ${e.code}');
      _showMessage('신고 처리에 실패했습니다.');
    } finally {
      customReasonController.dispose();
    }
  }

  // =========================================
  // 댓글 / 대댓글 작성
  // =========================================
  Future<void> _addComment() async {
    if (_isSubmittingComment) return;

    final content = _commentController.text.trim();
    if (content.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('로그인 후 댓글을 작성할 수 있습니다.');
      return;
    }

    setState(() {
      _isSubmittingComment = true;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      final commentRef =
      _postRef.collection('comments').doc();

      batch.set(commentRef, {
        'authorId': user.uid,
        'authorName': user.displayName ?? '테스터2',
        'content': content,
        'createdAt': FieldValue.serverTimestamp(),
        'parentId': _replyToCommentId,
        'isDeleted': false,
      });

      batch.update(_postRef, {
        'commentCount': FieldValue.increment(1),
      });

      final postSnapshot = await _postRef.get();

      await batch.commit();

      _commentController.clear();

      if (mounted) {
        setState(() {
          _replyToCommentId = null;
          _replyToAuthorName = null;
        });

        _commentFocusNode.unfocus();
      }

      // 기존 댓글 알림 요청 유지
      if (postSnapshot.exists) {
        final postData = postSnapshot.data()!;

        try {
          await NotificationService.instance
              .requestCommentNotification(
            postAuthorId:
            postData['authorId'] as String? ?? '',
            postTitle:
            postData['title'] as String? ?? '게시글',
            commenterName:
            user.displayName ?? '테스터2',
            postId: widget.postId,
          );
        } catch (e) {
          debugPrint('댓글 알림 요청 실패: $e');
        }
      }
    } on FirebaseException catch (e) {
      debugPrint('댓글 작성 실패: ${e.code}');
      _showMessage('댓글 등록에 실패했습니다: ${e.code}');
    } catch (e) {
      debugPrint('댓글 작성 실패: $e');
      _showMessage('댓글 등록에 실패했습니다.');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingComment = false;
        });
      }
    }
  }

  // =========================================
  // 댓글 소프트 삭제
  // =========================================
  Future<void> _deleteComment(
      String commentId,
      String authorId,
      ) async {
    final currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null ||
        currentUser.uid != authorId) {
      _showMessage('댓글 작성자만 삭제할 수 있습니다.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('댓글 삭제'),
        content: const Text('댓글을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('아니오'),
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

    if (confirmed != true) return;

    try {
      await _postRef
          .collection('comments')
          .doc(commentId)
          .update({
        'isDeleted': true,
      });
    } on FirebaseException catch (e) {
      _showMessage('댓글 삭제 실패: ${e.code}');
    }
  }

  // =========================================
  // 게시글 삭제
  // =========================================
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

    if (confirmed != true) return;

    try {
      await _postRef.delete();

      if (mounted) {
        Navigator.pop(context);
      }
    } on FirebaseException catch (e) {
      _showMessage('게시글 삭제 실패: ${e.code}');
    }
  }

  // =========================================
  // 좋아요 표시 위젯
  // =========================================
  Widget _buildLikeButton(Post post) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return InkWell(
        onTap: _toggleLike,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_border,
                size: 18,
                color: Color(0xFF8A9098),
              ),
              const SizedBox(width: 4),
              Text('${post.likeCount}'),
            ],
          ),
        ),
      );
    }

    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _postRef
          .collection('likes')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final isLiked = snapshot.data?.exists ?? false;

        return InkWell(
          onTap: _isUpdatingLike ? null : _toggleLike,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isLiked
                      ? Icons.favorite
                      : Icons.favorite_border,
                  size: 18,
                  color: isLiked
                      ? Colors.redAccent
                      : const Color(0xFF8A9098),
                ),
                const SizedBox(width: 4),
                Text(
                  '${post.likeCount}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isLiked
                        ? Colors.redAccent
                        : const Color(0xFF8A9098),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =========================================
  // 게시글 메뉴
  // =========================================
  Widget _buildPostMenu(
      Post post,
      String currentUserId,
      bool isAdmin,
      ) {
    final canEdit = post.authorId == currentUserId;
    final canDelete = canEdit || isAdmin;

    return PopupMenuButton<String>(
      icon: const Icon(
        Icons.more_vert,
        color: Colors.black54,
      ),
      onSelected: (value) {
        if (value == 'edit') {
          if (!canEdit) {
            _showMessage('작성자만 수정할 수 있습니다.');
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PostFormScreen(
                post: post,
              ),
            ),
          );
        } else if (value == 'delete') {
          if (!canDelete) {
            _showMessage(
              '작성자 또는 관리자만 삭제할 수 있습니다.',
            );
            return;
          }

          _deletePost();
        } else if (value == 'report') {
          _reportPost(post);
        }
      },
      itemBuilder: (_) => [
        if (canEdit)
          const PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit_note, size: 18),
                SizedBox(width: 8),
                Text('수정'),
              ],
            ),
          ),
        if (canDelete)
          const PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(
                  Icons.close,
                  color: Colors.redAccent,
                  size: 18,
                ),
                SizedBox(width: 8),
                Text(
                  '삭제',
                  style: TextStyle(
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        const PopupMenuItem(
          value: 'report',
          child: Row(
            children: [
              Icon(
                Icons.report_problem_outlined,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('신고'),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================
  // 날짜 표시
  // =========================================
  String _formatDate(DateTime date) {
    return '${date.year}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  // =========================================
  // 댓글 및 대댓글 위젯
  // =========================================
  Widget _buildCommentRow({
    required String commentId,
    required Map<String, dynamic> data,
    required bool isReply,
    required String currentUserId,
    required bool isAdmin,
  }) {
    final authorId = data['authorId'] as String? ?? '';
    final authorName =
        data['authorName'] as String? ?? '익명';
    final content = data['content'] as String? ?? '';
    final isDeleted =
        data['isDeleted'] as bool? ?? false;

    final timestamp = data['createdAt'] as Timestamp?;
    final createdAt =
        timestamp?.toDate() ?? DateTime.now();

    final canDelete =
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
            backgroundColor: Colors.grey.shade200,
            child: Icon(
              Icons.person,
              size: isReply ? 16 : 18,
              color: Colors.grey,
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
                        fontSize: isReply ? 12 : 13,
                        color: isDeleted
                            ? Colors.grey
                            : Colors.black87,
                      ),
                    ),
                    const Spacer(),
                    if (!isDeleted && canDelete)
                      GestureDetector(
                        onTap: () => _deleteComment(
                          commentId,
                          authorId,
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Color(0xFF9EA3A8),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                if (isDeleted)
                  const Text(
                    '댓글이 삭제되었습니다.',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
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
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      _formatDate(createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF8A9098),
                      ),
                    ),
                    if (!isReply && !isDeleted) ...[
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _replyToCommentId = commentId;
                            _replyToAuthorName = authorName;
                          });

                          _commentFocusNode.requestFocus();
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

  // =========================================
  // 댓글 목록
  // =========================================
  Widget _buildComments(
      String currentUserId,
      bool isAdmin,
      ) {
    return StreamBuilder<QuerySnapshot>(
      stream: _postRef
          .collection('comments')
          .orderBy(
        'createdAt',
        descending: false,
      )
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              '댓글을 불러오지 못했습니다.',
            ),
          );
        }

        final rawDocs = snapshot.data?.docs ?? [];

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

        final parentDocs = rawDocs.where((doc) {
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
            final parentDoc = parentDocs[index];
            final parentData =
            parentDoc.data() as Map<String, dynamic>;

            final replies = rawDocs.where((doc) {
              final data =
              doc.data() as Map<String, dynamic>;

              return data['parentId'] == parentDoc.id;
            }).toList();

            return Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                _buildCommentRow(
                  commentId: parentDoc.id,
                  data: parentData,
                  isReply: false,
                  currentUserId: currentUserId,
                  isAdmin: isAdmin,
                ),
                ...replies.map((replyDoc) {
                  return _buildCommentRow(
                    commentId: replyDoc.id,
                    data: replyDoc.data()
                    as Map<String, dynamic>,
                    isReply: true,
                    currentUserId: currentUserId,
                    isAdmin: isAdmin,
                  );
                }),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================
  // 댓글 입력창
  // =========================================
  Widget _buildCommentInput() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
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
                Expanded(
                  child: Text(
                    '${_replyToAuthorName ?? '사용자'} 님에게 답글 작성 중',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1E60E6),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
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
                        hintText: _replyToCommentId == null
                            ? '댓글을 입력하세요.'
                            : '답글을 입력하세요.',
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
                  onPressed: _isSubmittingComment
                      ? null
                      : _addComment,
                  icon: const Icon(
                    Icons.send_rounded,
                    color: Color(0xFF1E60E6),
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // =========================================
  // 게시글 상세 화면
  // =========================================
  @override
  Widget build(BuildContext context) {
    final currentUser =
        FirebaseAuth.instance.currentUser;

    final currentUserId =
        currentUser?.uid ?? 'guest';

    final isAdmin = _isAdmin;

    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _postRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: Text(
                '게시글을 불러오지 못했습니다.',
              ),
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
              child: Text(
                '게시글이 존재하지 않습니다.',
              ),
            ),
          );
        }

        final post =
        Post.fromFirestore(snapshot.data!);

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
                    // 게시글 제목 및 메뉴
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
                        _buildPostMenu(
                          post,
                          currentUserId,
                          isAdmin,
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
                              _formatDate(post.createdAt),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF8A9098),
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
                        _buildLikeButton(post),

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

                    _buildComments(
                      currentUserId,
                      isAdmin,
                    ),
                  ],
                ),
              ),

              // 댓글 작성 영역
              _buildCommentInput(),
            ],
          ),
        );
      },
    );
  }
}
