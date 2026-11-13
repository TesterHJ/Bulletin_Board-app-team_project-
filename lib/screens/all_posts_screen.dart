import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post_model.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';
import 'post_search_screen.dart';

class AllPostsScreen extends StatefulWidget {
  const AllPostsScreen({super.key});

  @override
  State<AllPostsScreen> createState() => _AllPostsScreenState();
}

class _AllPostsScreenState extends State<AllPostsScreen> {
  String _selectedCategory = '전체';

  @override
  Widget build(BuildContext context) {
    Query query = FirebaseFirestore.instance
        .collection('posts')
        .orderBy('createdAt', descending: true);

    if (_selectedCategory == '인기') {
      query = FirebaseFirestore.instance
          .collection('posts')
          .orderBy('likeCount', descending: true);
    } else if (_selectedCategory == '공지') {
      // 복합 인덱스 에러 방지를 위해 where 조건만 사용하고 메모리 정렬 수행
      query = FirebaseFirestore.instance
          .collection('posts')
          .where('category', isEqualTo: '공지');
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
          // 1. 상단 검색창
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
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

          // 2. 카테고리 탭 (전체, 인기, 공지)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 6.0,
            ),
            child: Row(
              children: ['전체', '인기', '공지'].map((cat) {
                final isSelected = _selectedCategory == cat;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.0,
                    ),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF1E60E6)
                              : const Color(0xFFF3F5F7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          cat,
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

          // 3. 게시글 리스트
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
                  return const Center(
                    child: Text(
                      '게시글을 불러오지 못했습니다.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                var docs = snapshot.data?.docs ?? [];

                // 공지사항인 경우 메모리에서 최신순 정렬
                if (_selectedCategory == '공지') {
                  docs.sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>;
                    final bData = b.data() as Map<String, dynamic>;
                    final aTime = aData['createdAt'] as Timestamp?;
                    final bTime = bData['createdAt'] as Timestamp?;
                    if (aTime == null || bTime == null) return 0;
                    return bTime.compareTo(aTime);
                  });
                }

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      '게시글이 없습니다.',
                      style: TextStyle(color: Colors.grey),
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
                    final post = Post.fromFirestore(docs[index]);

                    return InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PostDetailScreen(
                            postId: post.id,
                          ),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        children: [
                          // 썸네일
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

                          // 게시글 정보
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  post.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                Text(
                                  post.authorName,
                                  style: const TextStyle(
                                    color: Color(0xFF8A9098),
                                    fontSize: 13,
                                  ),
                                ),

                                const SizedBox(width: 2),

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

      // 4. 글쓰기 플로팅 버튼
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
                builder: (_) => const PostFormScreen(),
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
