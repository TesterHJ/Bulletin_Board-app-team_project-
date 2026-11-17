
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post_model.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';
import 'post_search_screen.dart';

class AllPostsScreen extends StatefulWidget {
  final String initialCategory;
  const AllPostsScreen({super.key, this.initialCategory = '전체'});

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

  // 게시글 작성일 비교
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

  // 인기글: 조회수 내림차순
  // 조회수가 같으면 최신 작성순
  int _comparePopularPosts(
      QueryDocumentSnapshot a,
      QueryDocumentSnapshot b,
      ) {
    final aData = a.data() as Map<String, dynamic>;
    final bData = b.data() as Map<String, dynamic>;

    // 기존 게시글에 viewCount가 없으면 0으로 처리
    final aViewCount =
        (aData['viewCount'] as num?)?.toInt() ?? 0;

    final bViewCount =
        (bData['viewCount'] as num?)?.toInt() ?? 0;

    final viewResult =
    bViewCount.compareTo(aViewCount);

    if (viewResult != 0) {
      return viewResult;
    }

    return _compareCreatedAt(a, b);
  }

  // 선택된 카테고리에 맞게 게시글 정렬
  List<QueryDocumentSnapshot> _sortPosts(
      List<QueryDocumentSnapshot> documents,
      ) {
    final sortedDocs =
    List<QueryDocumentSnapshot>.from(documents);

    if (_selectedCategory == '인기') {
      sortedDocs.sort(_comparePopularPosts);
    } else {
      sortedDocs.sort(_compareCreatedAt);
    }

    return sortedDocs;
  }

  // 게시글 상세 화면 이동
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
    // 전체 및 인기 탭은 모든 게시글 조회
    // 공지 탭은 공지 게시글만 조회
    Query query =
    FirebaseFirestore.instance.collection('posts');

    if (_selectedCategory == '공지') {
      query = query.where(
        'category',
        isEqualTo: '공지',
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // 상단 AppBar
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
          // ============================
          // 1. 검색창
          // ============================
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                  const PostSearchScreen(),
                ),
              ),
              borderRadius:
              BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5F7),
                  borderRadius:
                  BorderRadius.circular(10),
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

          // ============================
          // 2. 카테고리 탭
          // ============================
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
                        padding:
                        const EdgeInsets.symmetric(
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

          // ============================
          // 3. 게시글 목록
          // ============================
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

                // 조회된 문서를 카테고리에 맞게 정렬
                final docs = _sortPosts(
                  snapshot.data?.docs ?? [],
                );

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      '게시글이 없습니다.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding:
                  const EdgeInsets.symmetric(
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
                          // 썸네일
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color:
                              const Color(0xFFE8ECEF),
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

                          // 게시글 정보
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                // 제목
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

                                // 작성자
                                Text(
                                  post.authorName,
                                  style: const TextStyle(
                                    color:
                                    Color(0xFF8A9098),
                                    fontSize: 13,
                                  ),
                                ),

                                const SizedBox(height: 2),

                                // 작성일 / 좋아요 / 댓글 / 조회수
                                Row(
                                  children: [
                                    Text(
                                      '${post.createdAt.year}.'
                                          '${post.createdAt.month.toString().padLeft(2, '0')}.'
                                          '${post.createdAt.day.toString().padLeft(2, '0')}',
                                      style:
                                      const TextStyle(
                                        color: Color(
                                          0xFF8A9098,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),

                                    const Spacer(),

                                    // 좋아요
                                    const Icon(
                                      Icons.favorite_border,
                                      size: 14,
                                      color:
                                      Color(0xFF8A9098),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${post.likeCount}',
                                      style:
                                      const TextStyle(
                                        fontSize: 12,
                                        color: Color(
                                          0xFF8A9098,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    // 댓글
                                    const Icon(
                                      Icons.chat_bubble_outline,
                                      size: 14,
                                      color:
                                      Color(0xFF8A9098),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${post.commentCount}',
                                      style:
                                      const TextStyle(
                                        fontSize: 12,
                                        color: Color(
                                          0xFF8A9098,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    // 조회수
                                    const Icon(
                                      Icons.visibility_outlined,
                                      size: 14,
                                      color:
                                      Color(0xFF8A9098),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${post.viewCount}',
                                      style:
                                      const TextStyle(
                                        fontSize: 12,
                                        color: Color(
                                          0xFF8A9098,
                                        ),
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

      // ============================
      // 4. 글쓰기 버튼
      // ============================
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(
          bottom: 12,
        ),
        child: SizedBox(
          width: 54,
          height: 54,
          child: FloatingActionButton(
            backgroundColor:
            const Color(0xFF1E60E6),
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
