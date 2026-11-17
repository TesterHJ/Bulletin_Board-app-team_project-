import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/post_model.dart';
import 'post_detail_screen.dart';

class PostSearchScreen extends StatefulWidget {
  const PostSearchScreen({super.key});

  @override
  State<PostSearchScreen> createState() => _PostSearchScreenState();
}

class _PostSearchScreenState extends State<PostSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = '전체';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '검색어를 입력하세요',
            hintStyle: TextStyle(color: Color(0xFF9EA3A8), fontSize: 15),
            border: InputBorder.none,
          ),
          style: const TextStyle(fontSize: 15, color: Colors.black87),
          onSubmitted: (val) => setState(() => _searchQuery = val.trim()),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black87),
            onPressed: () => setState(() => _searchQuery = _searchController.text.trim()),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          const Divider(height: 1, color: Color(0xFFECEFF1)),
          // 필터 선택 영역 (전체, 제목, 작성자, 내용)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: ['전체', '제목', '작성자', '내용'].map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    selectedColor: const Color(0xFF1E60E6),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontSize: 13,
                    ),
                    backgroundColor: const Color(0xFFF3F5F7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    side: BorderSide.none,
                    onSelected: (val) {
                      if (val) setState(() => _selectedFilter = filter);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFECEFF1)),
          Expanded(
            child: _searchQuery.isEmpty
                ? const Center(
                    child: Text(
                      '검색어를 입력해주세요.',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  )
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('posts').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final results = (snapshot.data?.docs ?? []).map((doc) => Post.fromFirestore(doc)).where((p) {
                        final q = _searchQuery.toLowerCase();
                        if (_selectedFilter == '제목') return p.title.toLowerCase().contains(q);
                        if (_selectedFilter == '작성자') return p.authorName.toLowerCase().contains(q);
                        if (_selectedFilter == '내용') return p.content.toLowerCase().contains(q);
                        return p.title.toLowerCase().contains(q) ||
                            p.content.toLowerCase().contains(q) ||
                            p.authorName.toLowerCase().contains(q);
                      }).toList();

                      if (results.isEmpty) {
                        return const Center(
                          child: Text(
                            '검색 결과가 없습니다.',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final post = results[index];
                          return InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => PostDetailScreen(postId: post.id)),
                            ),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7F8FA),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E5EA)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                    post.content,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF8A9098),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        post.authorName,
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF8A9098)),
                                      ),
                                      const Spacer(),
                                      const Icon(Icons.favorite_border, size: 14, color: Color(0xFF8A9098)),
                                      const SizedBox(width: 3),
                                      Text('${post.likeCount}', style: const TextStyle(fontSize: 12, color: Color(0xFF8A9098))),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF8A9098)),
                                      const SizedBox(width: 3),
                                      Text('${post.commentCount}', style: const TextStyle(fontSize: 12, color: Color(0xFF8A9098))),
                                    ],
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
    );
  }
}
