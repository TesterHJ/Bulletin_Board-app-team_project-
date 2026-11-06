import 'package:flutter/material.dart';
import 'admin_report_list_screen.dart';
import 'admin_post_manage_screen.dart'; // 방금 생성한 화면 임포트

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          '관리자 기능',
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
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              '관리자 메뉴',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF8A9098),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E5EA)),
            ),
            child: Column(
              children: [
                // 1. 신고 접수 내역 확인
                _buildAdminTile(
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.redAccent,
                  iconBgColor: Colors.red.shade50,
                  title: '신고 접수 내역 확인',
                  subtitle: '접수된 게시글 신고 및 사유 확인/삭제',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminReportListScreen(),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 2. 전체 게시물 관리 (신규 연결 완료)
                _buildAdminTile(
                  icon: Icons.article_outlined,
                  iconColor: const Color(0xFF1E60E6),
                  iconBgColor: const Color(0xFFE8F1FD),
                  title: '전체 게시물 관리',
                  subtitle: '게시물 목록 검색, 필터링 및 다중 일괄 삭제',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminPostManageScreen(),
                      ),
                    );
                  },
                ),
                _buildDivider(),

                // 3. 사용자 계정 관리 (추후 개발 예정)
                _buildAdminTile(
                  icon: Icons.manage_accounts_outlined,
                  iconColor: Colors.grey.shade700,
                  iconBgColor: Colors.grey.shade100,
                  title: '사용자 계정 관리',
                  subtitle: '회원 권한 및 제재 관리',
                  badgeText: '예정',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('사용자 계정 관리 기능은 준비 중입니다.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    String? badgeText,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconBgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          if (badgeText != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badgeText,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: Color(0xFF8A9098)),
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFFC5C9CD)),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, color: Color(0xFFECEFF1)),
    );
  }
}