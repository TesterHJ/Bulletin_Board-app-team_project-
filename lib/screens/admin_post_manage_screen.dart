import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/post_model.dart';
import 'post_detail_screen.dart';

class AdminPostManageScreen extends StatefulWidget {
  const AdminPostManageScreen({super.key});

  @override
  State<AdminPostManageScreen> createState() => _AdminPostManageScreenState();
}

class _AdminPostManageScreenState extends State<AdminPostManageScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _searchFilterType = '제목'; // '제목', '제목+내용', '작성자'

  // 다중 선택된 postId 목록
  final Set<String> _selectedPostIds = <String>{};

  // setState 호출 시 Stream이 재생성되어 화면이 로딩되는 것을 방지하기 위해 단일 인스턴스로 관리
  late final Stream<QuerySnapshot> _postsStream;

  @override
  void initState() {
    super.initState();
    _postsStream = FirebaseFirestore.instance
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // 선택된 게시물 일괄 삭제 처리
  Future<void> _deleteSelectedPosts() async {
    if (_selectedPostIds.isEmpty) return;

    final count = _selectedPostIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.delete_sweep, color: Colors.redAccent, size: 24),
            SizedBox(width: 8),
            Text('게시글 일괄 삭제', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '선택한 $count개의 게시글을 정말 삭제하시겠습니까?',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 6),
            const Text(
              '삭제된 게시글과 신고 내역은 복구할 수 없습니다.',
              style: TextStyle(fontSize: 12, color: Color(0xFF8A9098)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final batch = FirebaseFirestore.instance.batch();

        for (final postId in _selectedPostIds) {
          final postRef = FirebaseFirestore.instance.collection('posts').doc(postId);
          batch.delete(postRef);

          final reportSnap = await FirebaseFirestore.instance
              .collection('reports')
              .where('postId', isEqualTo: postId)
              .get();
          for (final rDoc in reportSnap.docs) {
            batch.delete(rDoc.reference);
          }
        }

        await batch.commit();

        setState(() {
          _selectedPostIds.clear();
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$count개의 게시글이 성공적으로 삭제되었습니다.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('삭제 중 오류가 발생했습니다: $e')),
          );
        }
      }
    }
  }

  // 단일 게시글 삭제 처리
  Future<void> _deleteSinglePost(Post post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
            SizedBox(width: 8),
            Text('게시글 삭제', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '\'${post.title}\'',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            const Text(
              '해당 게시글을 정말 삭제하시겠습니까?',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 6),
            const Text(
              '삭제된 게시글과 신고 내역은 복구할 수 없습니다.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFF8A9098)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final batch = FirebaseFirestore.instance.batch();
        batch.delete(FirebaseFirestore.instance.collection('posts').doc(post.id));

        final reportSnap = await FirebaseFirestore.instance
            .collection('reports')
            .where('postId', isEqualTo: post.id)
            .get();
        for (final rDoc in reportSnap.docs) {
          batch.delete(rDoc.reference);
        }

        await batch.commit();

        setState(() {
          _selectedPostIds.remove(post.id);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('게시글이 삭제되었습니다.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('삭제 중 오류가 발생했습니다: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          '전체 게시물 관리',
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
      body: StreamBuilder<QuerySnapshot>(
        stream: _postsStream, // 상주 스트림 사용
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allDocs = snapshot.data?.docs ?? [];
          final allPosts = allDocs.map((doc) => Post.fromFirestore(doc)).toList();

          // 검색 필터링: 제목, 제목+내용, 작성자
          final filteredPosts = allPosts.where((post) {
            if (_searchQuery.isEmpty) return true;
            final q = _searchQuery.toLowerCase();

            switch (_searchFilterType) {
              case '제목':
                return post.title.toLowerCase().contains(q);
              case '제목+내용':
                return post.title.toLowerCase().contains(q) || post.content.toLowerCase().contains(q);
              case '작성자':
                return post.authorName.toLowerCase().contains(q);
              default:
                return true;
            }
          }).toList();

          final bool isAllSelected = filteredPosts.isNotEmpty &&
              filteredPosts.every((p) => _selectedPostIds.contains(p.id));

          return Column(
            children: [
              // 1. 상단 필터 바: 드롭다운 + 검색창
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F5F7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _searchFilterType,
                          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF8A9098)),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          items: const [
                            DropdownMenuItem(value: '제목', child: Text('제목')),
                            DropdownMenuItem(value: '제목+내용', child: Text('제목+내용')),
                            DropdownMenuItem(value: '작성자', child: Text('작성자')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _searchFilterType = val);
                            }
                          },
                        ),
                      ),
                      Container(
                        height: 18,
                        width: 1,
                        color: const Color(0xFFD2D6DC),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(fontSize: 14),
                          decoration: InputDecoration(
                            hintText: '$_searchFilterType 검색',
                            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9EA3A8)),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onChanged: (val) {
                            setState(() => _searchQuery = val.trim());
                          },
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          child: const Icon(Icons.cancel, size: 18, color: Colors.grey),
                        )
                      else
                        const Icon(Icons.search, color: Color(0xFF8A9098), size: 20),
                    ],
                  ),
                ),
              ),

              // 2. 전체 선택 & 결과 수 안내 바
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: const BoxDecoration(
                  color: Color(0xFFF7F8FA),
                  border: Border(bottom: BorderSide(color: Color(0xFFECEFF1))),
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() {
                          if (isAllSelected) {
                            for (final p in filteredPosts) {
                              _selectedPostIds.remove(p.id);
                            }
                          } else {
                            for (final p in filteredPosts) {
                              _selectedPostIds.add(p.id);
                            }
                          }
                        });
                      },
                      child: Row(
                        children: [
                          Icon(
                            isAllSelected
                                ? Icons.check_box_rounded
                                : (_selectedPostIds.isNotEmpty
                                ? Icons.indeterminate_check_box_rounded
                                : Icons.check_box_outline_blank_rounded),
                            size: 20,
                            color: _selectedPostIds.isNotEmpty ? const Color(0xFF1E60E6) : Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '전체 선택',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '검색 결과 ${filteredPosts.length}개 / 총 ${allPosts.length}개',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8A9098)),
                    ),
                  ],
                ),
              ),

              // 3. 게시물 카드 목록
              Expanded(
                child: filteredPosts.isEmpty
                    ? const Center(
                  child: Text(
                    '조건에 맞는 게시물이 없습니다.',
                    style: TextStyle(color: Color(0xFF8A9098), fontSize: 14),
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: filteredPosts.length,
                  itemBuilder: (context, index) {
                    final post = filteredPosts[index];
                    final isSelected = _selectedPostIds.contains(post.id);
                    final dateStr =
                        '${post.createdAt.year}.${post.createdAt.month.toString().padLeft(2, '0')}.${post.createdAt.day.toString().padLeft(2, '0')} ${post.createdAt.hour.toString().padLeft(2, '0')}:${post.createdAt.minute.toString().padLeft(2, '0')}';

                    return Card(
                      key: ValueKey(post.id),
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isSelected ? const Color(0xFF1E60E6) : const Color(0xFFE2E5EA),
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      color: isSelected ? const Color(0xFFF7FAFF) : Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // 체크박스
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedPostIds.remove(post.id);
                                  } else {
                                    _selectedPostIds.add(post.id);
                                  }
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: Icon(
                                  isSelected
                                      ? Icons.check_box_rounded
                                      : Icons.check_box_outline_blank_rounded,
                                  size: 22,
                                  color: isSelected ? const Color(0xFF1E60E6) : const Color(0xFFC5C9CD),
                                ),
                              ),
                            ),

                            // 게시글 정보
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    post.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '작성자: ${post.authorName}',
                                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF4A4E54)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '등록일: $dateStr',
                                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF8A9098)),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            // 우측 액션 버튼들
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // 1. 이동 버튼
                                InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => PostDetailScreen(postId: post.id)),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE8F1FD),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '이동',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1E60E6),
                                          ),
                                        ),
                                        SizedBox(width: 2),
                                        Icon(Icons.arrow_forward_ios, size: 10, color: Color(0xFF1E60E6)),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 6),

                                // 2. 단일 삭제 버튼
                                InkWell(
                                  onTap: () => _deleteSinglePost(post),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF0F0),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFFFFCDD2)),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.delete_outline, size: 15, color: Colors.redAccent),
                                        SizedBox(width: 3),
                                        Text(
                                          '삭제',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 4. 하단 일괄 삭제 액션 바
              if (_selectedPostIds.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFECEFF1))),
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        Text(
                          '${_selectedPostIds.length}개 선택됨',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: _deleteSelectedPosts,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.delete_sweep, size: 18, color: Colors.white),
                          label: const Text(
                            '선택 삭제',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}