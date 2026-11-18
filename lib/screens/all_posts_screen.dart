
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post_model.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';
import 'post_search_screen.dart';

class AllPostsScreen extends StatefulWidget {
  final String initialCategory;

  const AllPostsScreen({
    super.key,
    this.initialCategory = '전체',
  });

  @override
  State<AllPostsScreen> createState() =>
      _AllPostsScreenState();
}

class _AllPostsScreenState extends State<AllPostsScreen> {
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  void didUpdateWidget(covariant AllPostsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialCategory != widget.initialCategory) {
      setState(() {
        _selectedCategory = widget.initialCategory;
      });
    }
  }

  // ==========================================
  // 작성일 최신순 정렬
  // ==========================================
  int _compareCreatedAt(
      QueryDocumentSnapshot a,
      QueryDocumentSnapshot b,
      ) {
    final aData = a.data() as Map<String, dynamic>;
    final bData = b.data() as Map<String, dynamic>;

    final aTime = aData['createdAt'] as Timestamp?;
    final bTime = bData['createdAt'] as Timestamp?;

    if (aTime == null && bTime == null) {
      return a.id.compareTo(b.id);
    }

    if (aTime == null) return 1;
    if (bTime == null) return -1;

    final result = bTime.compareTo(aTime);

    if (result != 0) return result;

    return a.id.compareTo(b.id);
  }

  // ==========================================
  // 인기글 정렬
  //
  // 1. 추천수 높은 순
  // 2. 추천수가 같으면 최신 작성순
  // 3. 조회수는 정렬에 사용하지 않음
  // ==========================================
  int _comparePopularPosts(
      QueryDocumentSnapshot a,
      QueryDocumentSnapshot b,
      ) {
    final aData = a.data() as Map<String, dynamic>;
    final bData = b.data() as Map<String, dynamic>;

    final aLikeCount =
        (aData['likeCount'] as num?)?.toInt() ?? 0;

    final bLikeCount =
        (bData['likeCount'] as num?)?.toInt() ?? 0;

    final likeResult = bLikeCount.compareTo(aLikeCount);

    if (likeResult != 0) {
      return likeResult;
    }

    return _compareCreatedAt(a, b);
  }

  // ==========================================
  // 카테고리별 게시글 정렬 및 필터링
  //
  // 전체: 모든 게시글 최신순
  // 인기: 추천수 1개 이상만 표시
  // 공지: 공지사항 최신순
  // ==========================================
  List<QueryDocumentSnapshot> _sortPosts(
      List<QueryDocumentSnapshot> documents,
      ) {
    final sortedDocs =
    List<QueryDocumentSnapshot>.from(documents);

    if (_selectedCategory == '인기') {
      // 추천수가 0인 게시글 제외
      sortedDocs.removeWhere((doc) {
        final data = doc.data() as Map<String, dynamic>;

        final likeCount =
            (data['likeCount'] as num?)?.toInt() ?? 0;

        return likeCount < 1;
      });

      // 추천수가 높은 순으로 정렬
      sortedDocs.sort(_comparePopularPosts);
    } else {
      // 전체글 / 공지사항은 최신순
      sortedDocs.sort(_compareCreatedAt);
    }

    return sortedDocs;
  }

  // ==========================================
  // 게시글 상세 화면 이동
  // ==========================================
  void _openPostDetail(String postId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(
          postId: postId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Query query =
    FirebaseFirestore.instance.collection('posts');

    // 공지 카테고리 선택 시 공지글만 조회
    if (_selectedCategory == '공지') {
      query = query.where(
        'category',
        isEqualTo: '공지',
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // ======================================
      // 상단 앱바
      // ======================================
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          '전체글',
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
          // ==================================
          // 게시글 검색
          // ==================================
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PostSearchScreen(),
                ),
              ),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.search,
                      color: Color(0xFF9EA3A8),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      '게시글 검색...',
                      style: TextStyle(
                        color: Color(0xFF9EA3A8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ==================================
          // 카테고리 선택
          // 전체 / 인기 / 공지
          // ==================================
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            child: Row(
              children: [
                '전체',
                '인기',
                '공지',
              ].map((category) {
                final isSelected =
                    _selectedCategory == category;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                    ),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                      borderRadius:
                      BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF1E60E6)
                              : const Color(0xFFF3F5F7),
                          borderRadius:
                          BorderRadius.circular(8),
                        ),
                        child: Text(
                          category,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.black87,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // ==================================
          // 게시글 목록
          // ==================================
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: query.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  debugPrint(
                    '게시글 로드 오류: ${snapshot.error}',
                  );

                  return const Center(
                    child: Text(
                      '게시글을 불러오지 못했습니다.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                // 인기 카테고리에서는
                // 추천수 1개 이상만 필터링
                final docs = _sortPosts(
                  snapshot.data?.docs ?? [],
                );

                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      _selectedCategory == '인기'
                          ? '추천받은 인기글이 없습니다.'
                          : '게시글이 없습니다.',
                      style: const TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) =>
                  const SizedBox(height: 12),

                  itemBuilder: (context, index) {
                    final post =
                    Post.fromFirestore(docs[index]);

                    return InkWell(
                      onTap: () =>
                          _openPostDetail(post.id),
                      borderRadius:
                      BorderRadius.circular(12),
                      child: Row(
                        children: [
                          // ==========================
                          // 게시글 이미지
                          // ==========================
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8ECEF),
                              borderRadius:
                              BorderRadius.circular(12),
                              image: post.imageUrl != null
                                  ? DecorationImage(
                                image: NetworkImage(
                                  post.imageUrl!,
                                ),
                                fit: BoxFit.cover,
                              )
                                  : null,
                            ),
                            child: post.imageUrl == null
                                ? const Icon(
                              Icons.image_outlined,
                              color: Colors.grey,
                            )
                                : null,
                          ),

                          const SizedBox(width: 14),

                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                // ======================
                                // 게시글 제목
                                // ======================
                                Text(
                                  post.title,
                                  maxLines: 1,
                                  overflow:
                                  TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight:
                                    FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                // ======================
                                // 작성자
                                // ======================
                                Text(
                                  post.authorName,
                                  style: const TextStyle(
                                    color: Color(0xFF8A9098),
                                    fontSize: 13,
                                  ),
                                ),

                                const SizedBox(height: 2),

                                // ======================
                                // 작성일 / 추천 / 댓글 / 조회
                                // ======================
                                Row(
                                  children: [
                                    Text(
                                      '${post.createdAt.year}.'
                                          '${post.createdAt.month.toString().padLeft(2, '0')}.'
                                          '${post.createdAt.day.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: Color(0xFF8A9098),
                                        fontSize: 12,
                                      ),
                                    ),

                                    const Spacer(),

                                    // 추천수
                                    const Icon(
                                      Icons.favorite_border,
                                      size: 14,
                                      color: Color(0xFF8A9098),
                                    ),

                                    const SizedBox(width: 3),

                                    Text(
                                      '${post.likeCount}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8A9098),
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    // 댓글 수
                                    const Icon(
                                      Icons.chat_bubble_outline,
                                      size: 14,
                                      color: Color(0xFF8A9098),
                                    ),

                                    const SizedBox(width: 3),

                                    Text(
                                      '${post.commentCount}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8A9098),
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    // 조회수 (표시만 함)
                                    const Icon(
                                      Icons.visibility_outlined,
                                      size: 14,
                                      color: Color(0xFF8A9098),
                                    ),

                                    const SizedBox(width: 3),

                                    Text(
                                      '${post.viewCount}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8A9098),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      // ======================================
      // 게시글 작성 버튼
      // ======================================
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          width: 54,
          height: 54,
          child: FloatingActionButton(
            backgroundColor: const Color(0xFF1E60E6),
            shape: const CircleBorder(),
            elevation: 4,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                const PostFormScreen(),
              ),
            ),
            child: const Icon(
              Icons.edit,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
