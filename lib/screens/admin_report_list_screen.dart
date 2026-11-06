import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'post_detail_screen.dart';

class AdminReportListScreen extends StatelessWidget {
  const AdminReportListScreen({super.key});

  // 관리자 권한 게시글 및 연관 신고 내역 즉시 삭제 처리 함수
  Future<void> _deleteReportedPost(BuildContext context, String postId, String postTitle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever, color: Colors.redAccent, size: 24),
            SizedBox(width: 8),
            Text('게시글 강제 삭제', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 문장이 어색하게 잘리지 않도록 제목과 확인 문구를 깔끔하게 분리
            Text(
              '\'$postTitle\'',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            const Text(
              '해당 게시글을 정말 삭제하시겠습니까?',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 8),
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

        // 1. posts 컬렉션의 해당 게시글 문서 삭제
        final postRef = FirebaseFirestore.instance.collection('posts').doc(postId);
        batch.delete(postRef);

        // 2. reports 컬렉션에서 해당 postId를 가진 모든 신고 내역 함께 삭제
        final relatedReports = await FirebaseFirestore.instance
            .collection('reports')
            .where('postId', isEqualTo: postId)
            .get();

        for (final doc in relatedReports.docs) {
          batch.delete(doc.reference);
        }

        await batch.commit();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('게시글과 관련 신고 내역이 정상적으로 삭제되었습니다.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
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
          '신고 접수 내역',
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
        stream: FirebaseFirestore.instance
            .collection('posts')
            .where('reportCount', isGreaterThan: 0)
            .orderBy('reportCount', descending: true)
            .snapshots(),
        builder: (context, postSnap) {
          if (postSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (postSnap.hasError) {
            return Center(child: Text('오류가 발생했습니다: ${postSnap.error}'));
          }

          final reportedPosts = postSnap.data?.docs ?? [];
          final totalReportedCount = reportedPosts.length;

          return Column(
            children: [
              // 1. 상단 총 신고 게시물 수 대시보드
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                color: Colors.white,
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '신고 접수된 게시물',
                          style: TextStyle(color: Color(0xFF8A9098), fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '총 $totalReportedCount건',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFECEFF1)),

              // 2. 신고된 게시물 목록
              Expanded(
                child: reportedPosts.isEmpty
                    ? const Center(
                  child: Text(
                    '신고 접수된 게시물이 없습니다.',
                    style: TextStyle(color: Color(0xFF8A9098), fontSize: 14),
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: reportedPosts.length,
                  itemBuilder: (context, index) {
                    final pDoc = reportedPosts[index];
                    final pData = pDoc.data() as Map<String, dynamic>;
                    final postId = pDoc.id;
                    final title = pData['title'] ?? '제목 없음';
                    final authorName = pData['authorName'] ?? '익명';
                    final reportCount = pData['reportCount'] ?? 0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE2E5EA)),
                      ),
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 상단: 신고 횟수 태그 및 게시글 보기 버튼
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '신고 $reportCount회',
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PostDetailScreen(postId: postId),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(4),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    child: Text(
                                      '게시글 보기 >',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1E60E6),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // 게시글 제목
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // 작성자 이름 + 끝에 위치한 삭제 버튼
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '작성자: $authorName',
                                    style: const TextStyle(fontSize: 13, color: Color(0xFF8A9098)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                // 작성자 줄 끝에 배치된 삭제 버튼
                                InkWell(
                                  onTap: () => _deleteReportedPost(context, postId, title),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF0F0),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: const Color(0xFFFFCDD2)),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.delete_outline, size: 14, color: Colors.redAccent),
                                        SizedBox(width: 3),
                                        Text(
                                          '삭제',
                                          style: TextStyle(
                                            fontSize: 11.5,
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
                            const SizedBox(height: 10),
                            const Divider(height: 1, color: Color(0xFFECEFF1)),
                            const SizedBox(height: 10),

                            const Text(
                              '접수된 신고 사유:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // 신고 사유 목록 조회
                            StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('reports')
                                  .where('postId', isEqualTo: postId)
                                  .snapshots(),
                              builder: (context, reportSnap) {
                                if (reportSnap.connectionState == ConnectionState.waiting) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Text('사유 불러오는 중...', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                  );
                                }

                                final rDocs = reportSnap.data?.docs ?? [];
                                if (rDocs.isEmpty) {
                                  return const Text(
                                    '사유 내역 없음',
                                    style: TextStyle(fontSize: 12, color: Colors.grey),
                                  );
                                }

                                final sortedReports = rDocs.map((doc) => doc.data() as Map<String, dynamic>).toList()
                                  ..sort((a, b) {
                                    final tA = (a['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
                                    final tB = (b['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
                                    return tB.compareTo(tA);
                                  });

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: sortedReports.map((rData) {
                                    final reason = rData['reason'] ?? '사유 미작성';
                                    final timestamp = rData['createdAt'] as Timestamp?;
                                    final dateStr = timestamp != null
                                        ? '${timestamp.toDate().month}월 ${timestamp.toDate().day}일'
                                        : '';

                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            '• ',
                                            style: TextStyle(color: Colors.redAccent, fontSize: 13),
                                          ),
                                          Expanded(
                                            child: Text(
                                              reason,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                          if (dateStr.isNotEmpty)
                                            Text(
                                              dateStr,
                                              style: const TextStyle(fontSize: 11, color: Color(0xFF8A9098)),
                                            ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}