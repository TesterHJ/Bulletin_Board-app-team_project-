
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post_model.dart';
import 'post_detail_screen.dart';
import 'notification_list_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<String>? onNavigateToCategory;

  const HomeScreen({
    super.key,
    this.onNavigateToCategory,
  });

  // ==========================================
  // 인기글 선정
  //
  // 1. 추천수가 1개 이상인 게시글만 선정
  // 2. 추천수가 높은 순으로 정렬
  // 3. 추천수가 같으면 최신 작성순
  // 4. 최대 5개 표시
  //
  // 조회수(viewCount)는 사용하지 않음
  // ==========================================
  static List<QueryDocumentSnapshot> _sortPopularPosts(
      List<QueryDocumentSnapshot> documents,
      ) {
    // 추천수가 0인 게시글 제외
    final popularDocs = documents.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      final likeCount =
          (data['likeCount'] as num?)?.toInt() ?? 0;

      return likeCount >= 1;
    }).toList();

    // 추천수 기준 정렬
    popularDocs.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;

      final aLikes =
          (aData['likeCount'] as num?)?.toInt() ?? 0;

      final bLikes =
          (bData['likeCount'] as num?)?.toInt() ?? 0;

      // 추천수 높은 순
      final likeCompare = bLikes.compareTo(aLikes);

      if (likeCompare != 0) {
        return likeCompare;
      }

      // 추천수가 같으면 최신 작성순
      final aTime = aData['createdAt'] as Timestamp?;
      final bTime = bData['createdAt'] as Timestamp?;

      if (aTime == null && bTime == null) {
        return a.id.compareTo(b.id);
      }

      if (aTime == null) return 1;
      if (bTime == null) return -1;

      final timeCompare = bTime.compareTo(aTime);

      if (timeCompare != 0) {
        return timeCompare;
      }

      return a.id.compareTo(b.id);
    });

    // 인기글 최대 5개
    return popularDocs.take(5).toList();
  }

  // ==========================================
  // 공지사항 최신순 정렬
  // ==========================================
  static List<QueryDocumentSnapshot> _sortNotices(
      List<QueryDocumentSnapshot> documents,
      ) {
    final sortedDocs =
    List<QueryDocumentSnapshot>.from(documents);

    sortedDocs.sort((a, b) {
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
    });

    return sortedDocs.take(8).toList();
  }

  // ==========================================
  // 가장 많이 본 글 선정 (조회수 기준)
  //
  // 1. 조회수가 1 이상인 게시글만 선정
  // 2. 조회수가 높은 순으로 정렬
  // 3. 조회수가 같으면 최신 작성순
  // 4. 최대 5개 표시
  // ==========================================
  static List<QueryDocumentSnapshot> _sortMostViewedPosts(
      List<QueryDocumentSnapshot> documents,
      ) {
    final viewedDocs = documents.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final viewCount = (data['viewCount'] as num?)?.toInt() ?? 0;
      return viewCount >= 1;
    }).toList();

    viewedDocs.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;

      final aViews = (aData['viewCount'] as num?)?.toInt() ?? 0;
      final bViews = (bData['viewCount'] as num?)?.toInt() ?? 0;

      final viewCompare = bViews.compareTo(aViews);

      if (viewCompare != 0) {
        return viewCompare;
      }

      final aTime = aData['createdAt'] as Timestamp?;
      final bTime = bData['createdAt'] as Timestamp?;

      if (aTime == null && bTime == null) {
        return a.id.compareTo(b.id);
      }

      if (aTime == null) return 1;
      if (bTime == null) return -1;

      final timeCompare = bTime.compareTo(aTime);

      if (timeCompare != 0) {
        return timeCompare;
      }

      return a.id.compareTo(b.id);
    });

    return viewedDocs.take(5).toList();
  }

  // ==========================================
  // 게시글 상세 화면 이동
  // ==========================================
  void _openPostDetail(
      BuildContext context,
      String postId,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(
          postId: postId,
        ),
      ),
    );
  }

  // ==========================================
  // 홈 화면
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      // ======================================
      // 상단 앱바
      // ======================================
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          '테스트 게시판',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_none_outlined,
              color: Colors.black87,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                const NotificationListScreen(),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ==================================
            // 1. 공지사항
            // ==================================
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.campaign_outlined,
                      color: Color(0xFF1E60E6),
                      size: 22,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '공지사항',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add,
                    size: 20,
                    color: Color(0xFF8A9098),
                  ),
                  onPressed: () =>
                      onNavigateToCategory?.call('공지'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .where(
                'category',
                isEqualTo: '공지',
              )
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return Container(
                    height: 220,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1FD)
                          .withValues(alpha: 0.3),
                      borderRadius:
                      BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFD0E1FD),
                      ),
                    ),
                    child:
                    const CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  debugPrint(
                    '공지사항 로드 에러: ${snapshot.error}',
                  );

                  return Container(
                    height: 220,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1FD)
                          .withValues(alpha: 0.3),
                      borderRadius:
                      BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFD0E1FD),
                      ),
                    ),
                    child: const Text(
                      '공지사항을 불러오지 못했습니다.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                final docs = _sortNotices(
                  snapshot.data?.docs ?? [],
                );

                if (docs.isEmpty) {
                  return Container(
                    height: 220,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1FD)
                          .withValues(alpha: 0.3),
                      borderRadius:
                      BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFD0E1FD),
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment:
                      MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.campaign_outlined,
                          size: 38,
                          color: Color(0xFF1E60E6),
                        ),
                        SizedBox(height: 12),
                        Text(
                          '등록된 공지사항이 없습니다.',
                          style: TextStyle(
                            color: Color(0xFF5A626A),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics:
                  const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) =>
                  const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final post =
                    Post.fromFirestore(docs[index]);

                    return InkWell(
                      onTap: () => _openPostDetail(
                        context,
                        post.id,
                      ),
                      borderRadius:
                      BorderRadius.circular(12),
                      child: Container(
                        padding:
                        const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F1FD)
                              .withValues(alpha: 0.5),
                          borderRadius:
                          BorderRadius.circular(12),
                          border: Border.all(
                            color:
                            const Color(0xFFD0E1FD),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.push_pin,
                              size: 18,
                              color: Color(0xFF1E60E6),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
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
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${post.createdAt.month}.'
                                  '${post.createdAt.day}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF8A9098),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 32),

            const Divider(
              color: Color(0xFFECEFF1),
              thickness: 8,
            ),

            const SizedBox(height: 20),

            // ==================================
            // 2. 실시간 인기글
            //
            // 추천수 1개 이상만 표시
            // 조회수는 선정 기준에서 제외
            // ==================================
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      color: Colors.orange,
                      size: 20,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '실시간 인기글',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add,
                    size: 20,
                    color: Color(0xFF8A9098),
                  ),
                  onPressed: () =>
                      onNavigateToCategory?.call('인기'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 170,
              child: StreamBuilder<QuerySnapshot>(
                // 전체 게시글 실시간 조회
                // 추천수가 0인 게시글은
                // _sortPopularPosts에서 제외
                stream: FirebaseFirestore.instance
                    .collection('posts')
                    .snapshots(),

                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    debugPrint(
                      '인기글 로드 에러: ${snapshot.error}',
                    );

                    return const Center(
                      child: Text(
                        '인기글을 불러오지 못했습니다.',
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }

                  // 추천수가 1개 이상인 글만 추출
                  // 추천수 높은 순 TOP 5
                  final docs = _sortPopularPosts(
                    snapshot.data?.docs ?? [],
                  );

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        '추천받은 인기글이 없습니다.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: docs.length,
                    separatorBuilder: (_, _) =>
                    const SizedBox(width: 12),

                    itemBuilder: (context, index) {
                      final post =
                      Post.fromFirestore(docs[index]);

                      return InkWell(
                        onTap: () => _openPostDetail(
                          context,
                          post.id,
                        ),
                        borderRadius:
                        BorderRadius.circular(12),
                        child: Container(
                          width: 230,
                          padding:
                          const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color:
                            const Color(0xFFF7F8FA),
                            borderRadius:
                            BorderRadius.circular(12),
                            border: Border.all(
                              color:
                              const Color(0xFFE2E5EA),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding:
                                    const EdgeInsets
                                        .symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration:
                                    BoxDecoration(
                                      color: Colors
                                          .orange.shade50,
                                      borderRadius:
                                      BorderRadius
                                          .circular(4),
                                    ),
                                    child: Text(
                                      '인기 #${index + 1}',
                                      style: const TextStyle(
                                        color: Colors.orange,
                                        fontSize: 10,
                                        fontWeight:
                                        FontWeight.bold,
                                      ),
                                    ),
                                  ),

                                  const Spacer(),

                                  const Icon(
                                    Icons.favorite_border,
                                    size: 15,
                                    color:
                                    Color(0xFF8A9098),
                                  ),

                                  const SizedBox(width: 4),

                                  Text(
                                    '${post.likeCount}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),

                              const Spacer(),

                              Text(
                                post.title,
                                maxLines: 2,
                                overflow:
                                TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight:
                                  FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text(
                                post.authorName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color:
                                  Color(0xFF8A9098),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 32),

            // ==================================
            // 2-1. 가장 많이 본 글
            // 조회수 기준 TOP 5
            // ==================================
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.visibility_outlined,
                      color: Color(0xFF1E60E6),
                      size: 20,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '가장 많이 본 글',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add,
                    size: 20,
                    color: Color(0xFF8A9098),
                  ),
                  onPressed: () =>
                      onNavigateToCategory?.call('전체'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 170,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('posts')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    debugPrint(
                      '많이 본 글 로드 에러: ${snapshot.error}',
                    );

                    return const Center(
                      child: Text(
                        '많이 본 글을 불러오지 못했습니다.',
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }

                  final docs = _sortMostViewedPosts(
                    snapshot.data?.docs ?? [],
                  );

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        '조회된 게시글이 없습니다.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: docs.length,
                    separatorBuilder: (_, _) =>
                    const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final post =
                      Post.fromFirestore(docs[index]);

                      return InkWell(
                        onTap: () => _openPostDetail(
                          context,
                          post.id,
                        ),
                        borderRadius:
                        BorderRadius.circular(12),
                        child: Container(
                          width: 230,
                          padding:
                          const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color:
                            const Color(0xFFF7F8FA),
                            borderRadius:
                            BorderRadius.circular(12),
                            border: Border.all(
                              color:
                              const Color(0xFFE2E5EA),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding:
                                    const EdgeInsets
                                        .symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration:
                                    BoxDecoration(
                                      color: Colors
                                          .blue.shade50,
                                      borderRadius:
                                      BorderRadius
                                          .circular(4),
                                    ),
                                    child: Text(
                                      '조회 #${index + 1}',
                                      style: const TextStyle(
                                        color: Color(0xFF1E60E6),
                                        fontSize: 10,
                                        fontWeight:
                                        FontWeight.bold,
                                      ),
                                    ),
                                  ),

                                  const Spacer(),

                                  const Icon(
                                    Icons.visibility_outlined,
                                    size: 15,
                                    color:
                                    Color(0xFF8A9098),
                                  ),

                                  const SizedBox(width: 4),

                                  Text(
                                    '${post.viewCount}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),

                              const Spacer(),

                              Text(
                                post.title,
                                maxLines: 2,
                                overflow:
                                TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight:
                                  FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text(
                                post.authorName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color:
                                  Color(0xFF8A9098),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 32),

            // ==================================
            // 3. 최신 게시물
            //
            // 기존 작성일 최신순 유지
            // 추천수와 관계없이 표시
            // ==================================
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      color: Color(0xFF1E60E6),
                      size: 20,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '최신 게시물',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add,
                    size: 20,
                    color: Color(0xFF8A9098),
                  ),
                  onPressed: () =>
                      onNavigateToCategory?.call('전체'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 170,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('posts')
                    .orderBy(
                  'createdAt',
                  descending: true,
                )
                    .limit(5)
                    .snapshots(),

                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    debugPrint(
                      '최신 게시물 로드 에러: ${snapshot.error}',
                    );

                    return const Center(
                      child: Text(
                        '최신 게시물을 불러오지 못했습니다.',
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }

                  final docs =
                      snapshot.data?.docs ?? [];

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        '등록된 최신 게시물이 없습니다.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: docs.length,
                    separatorBuilder: (_, _) =>
                    const SizedBox(width: 12),

                    itemBuilder: (context, index) {
                      final post =
                      Post.fromFirestore(docs[index]);

                      return InkWell(
                        onTap: () => _openPostDetail(
                          context,
                          post.id,
                        ),
                        borderRadius:
                        BorderRadius.circular(12),
                        child: Container(
                          width: 230,
                          padding:
                          const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color:
                            const Color(0xFFF7F8FA),
                            borderRadius:
                            BorderRadius.circular(12),
                            border: Border.all(
                              color:
                              const Color(0xFFE2E5EA),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding:
                                    const EdgeInsets
                                        .symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration:
                                    BoxDecoration(
                                      color: const Color(
                                        0xFFE8F1FD,
                                      ),
                                      borderRadius:
                                      BorderRadius
                                          .circular(4),
                                    ),
                                    child: const Text(
                                      'NEW',
                                      style: TextStyle(
                                        color:
                                        Color(0xFF1E60E6),
                                        fontSize: 10,
                                        fontWeight:
                                        FontWeight.bold,
                                      ),
                                    ),
                                  ),

                                  const Spacer(),

                                  const Icon(
                                    Icons.favorite_border,
                                    size: 14,
                                    color:
                                    Color(0xFF8A9098),
                                  ),

                                  const SizedBox(width: 3),

                                  Text(
                                    '${post.likeCount}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),

                              const Spacer(),

                              Text(
                                post.title,
                                maxLines: 2,
                                overflow:
                                TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight:
                                  FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text(
                                post.authorName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color:
                                  Color(0xFF8A9098),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
