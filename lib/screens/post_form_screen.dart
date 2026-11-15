import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/post_model.dart';
import 'post_detail_screen.dart'; // 상세 화면 임포트
//이미지 첨부위한 임포트
import 'image_picker_widget.dart';
import 'dart:io';

class PostFormScreen extends StatefulWidget {
  final Post? post; // null이면 작성 모드, 존재하면 수정 모드
  const PostFormScreen({super.key, this.post});

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSaving = false;

  bool _isAdmin = false;
  bool _isLoadingAdmin = true;
  bool _isNotice = false; // 공지사항 여부 체크박스

  String? _finalImageUrl; // 이미지 첨부 변수

  @override
  void initState() {
    super.initState();
    if (widget.post != null) {
      _titleController.text = widget.post!.title;
      _contentController.text = widget.post!.content;
      _isNotice = widget.post!.category == '공지';
    }
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final email = user.email ?? '';
      bool isAdmin = email == 'admin@test.com';

      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          if (data['isAdmin'] == true || data['role'] == 'admin') {
            isAdmin = true;
          }
        }
      } catch (e) {
        debugPrint('관리자 권한 확인 실패: $e');
      }

      if (!mounted) return;
      setState(() {
        _isAdmin = isAdmin;
        _isLoadingAdmin = false;
      });
    } else {
      setState(() {
        _isLoadingAdmin = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _savePost() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('제목과 내용을 모두 입력해주세요.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final user = FirebaseAuth.instance.currentUser;
    final String category = (_isAdmin && _isNotice) ? '공지' : '전체';

    try {
      if (widget.post == null) {
        // 6번: 게시글 작성
        final docRef = await FirebaseFirestore.instance.collection('posts').add({
          'title': title,
          'content': content,
          'authorId': user?.uid ?? 'guest',
          'authorName': user?.displayName ?? '테스터1',
          'createdAt': FieldValue.serverTimestamp(),
          'likeCount': 0,
          'commentCount': 0,
          'reportCount': 0, // 신고 카운트 기본값
          'category': category, // 관리자인 경우 체크박스에 따라 '공지' 또는 '전체'
          'imageUrl':  _finalImageUrl,//이미지첨부
        });

        if (!mounted) return;

        // 글쓰기 화면을 닫으면서 방금 생성된 게시글 상세 화면으로 즉시 이동
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PostDetailScreen(postId: docRef.id),
          ),
        );
      } else {
        // 7번: 게시글 수정
        await FirebaseFirestore.instance.collection('posts').doc(widget.post!.id).update({
          'title': title,
          'content': content,
          'category': category,
        });

        if (!mounted) return;
        Navigator.pop(context); // 수정 완료 시 이전 화면으로 복귀
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('저장 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.post != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? '게시글 수정' : '게시글 작성'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 관리자 권한인 경우에만 '공지사항으로 등록' 체크박스 표시
            if (!_isLoadingAdmin && _isAdmin) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1FD).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFD0E1FD)),
                ),
                child: CheckboxListTile(
                  title: const Text(
                    '공지사항으로 등록',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF1E60E6),
                    ),
                  ),
                  value: _isNotice,
                  onChanged: (val) {
                    setState(() {
                      _isNotice = val ?? false;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
              const SizedBox(height: 16),
            ],

            TextField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: '제목을 입력하세요', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(hintText: '내용을 입력하세요', border: OutlineInputBorder()),
              ),
            ),
            //이미지 첨부
            ImagePickerWidget(
              onImageUploaded: (url) {
                _finalImageUrl = url; // 위젯이 던져준 URL만 받아먹음
              },
            ),
            //=======================================
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _savePost,
                child: _isSaving
                    ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                )
                    : Text(isEditing ? '수정 완료' : '작성 완료', style: const TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
