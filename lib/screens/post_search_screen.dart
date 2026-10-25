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
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(hintText: '검색어를 입력하세요', border: InputBorder.none),
          onSubmitted: (val) => setState(() => _searchQuery = val.trim()),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => setState(() => _searchQuery = _searchController.text.trim()),
          ),
        ],
      ),
      body: Column(
        children: [
          // 필터 선택 영역 (전체, 제목, 작성자, 내용)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: ['전체', '제목', '작성자', '내용'].map((filter) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: _selectedFilter == filter,
                    onSelected: (val) {
                      if (val) setState(() => _selectedFilter = filter);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _searchQuery.isEmpty
                ? const Center(child: Text('검색어를 입력해주세요.'))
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
                  return const Center(child: Text('검색 결과가 없습니다.'));
                }

                return ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final post = results[index];
                    return ListTile(
                      title: Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${post.authorName} · ${post.content}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => PostDetailScreen(postId: post.id)),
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