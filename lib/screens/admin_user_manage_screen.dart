import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminUserManageScreen extends StatefulWidget {
  const AdminUserManageScreen({super.key});

  @override
  State<AdminUserManageScreen> createState() => _AdminUserManageScreenState();
}

class _AdminUserManageScreenState extends State<AdminUserManageScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // 최상위 관리자 여부 확인 헬퍼 (데이터베이스 기반)
  Future<bool> _isTargetSuperAdmin(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (!doc.exists) return false;
      final data = doc.data()!;
      return data['isSuperAdmin'] == true || data['role'] == 'super_admin';
    } catch (e) {
      return false;
    }
  }

  // 관리자 권한 토글 (최상위 관리자 보호)
  Future<void> _toggleAdminRole(String userId, String email, bool currentIsAdmin) async {
    if (await _isTargetSuperAdmin(userId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('최상위 관리자의 권한은 변경할 수 없습니다.')),
        );
      }
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isAdmin': !currentIsAdmin,
        'role': !currentIsAdmin ? 'admin' : 'user',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(!currentIsAdmin ? '관리자로 지정되었습니다.' : '일반 사용자로 변경되었습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('권한 변경 실패: $e')),
        );
      }
    }
  }

  // 계정 정지 설정 다이얼로그 (최상위 관리자 보호)
  Future<void> _showSuspendDialog(String userId, String email, bool currentIsSuspended) async {
    if (userId == FirebaseAuth.instance.currentUser?.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('현재 로그인한 본인 계정은 정지할 수 없습니다.')),
      );
      return;
    }
    if (await _isTargetSuperAdmin(userId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('최상위 관리자는 정지할 수 없습니다.')),
        );
      }
      return;
    }
    if (!mounted) return;

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('계정 정지 관리'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('대상: $email'),
            const SizedBox(height: 12),
            const Text('정지 기간을 선택해주세요.'),
            const SizedBox(height: 8),
            if (currentIsSuspended)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(ctx, 'unsuspend'),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('정지 해제하기'),
              ),
            ListTile(
              title: const Text('7일 정지'),
              onTap: () => Navigator.pop(ctx, '7'),
            ),
            ListTile(
              title: const Text('30일 정지'),
              onTap: () => Navigator.pop(ctx, '30'),
            ),
            ListTile(
              title: const Text('영구 정지', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(ctx, 'permanent'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
        ],
      ),
    );

    if (action == null) return;

    try {
      if (action == 'unsuspend') {
        await FirebaseFirestore.instance.collection('users').doc(userId).update({
          'isSuspended': false,
          'suspendedUntil': null,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('계정 정지가 해제되었습니다.')));
        }
      } else {
        Timestamp? suspendedUntil;
        if (action == '7') {
          suspendedUntil = Timestamp.fromDate(DateTime.now().add(const Duration(days: 7)));
        } else if (action == '30') {
          suspendedUntil = Timestamp.fromDate(DateTime.now().add(const Duration(days: 30)));
        }

        await FirebaseFirestore.instance.collection('users').doc(userId).update({
          'isSuspended': true,
          'suspendedUntil': suspendedUntil,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(action == 'permanent' ? '계정이 영구 정지되었습니다.' : '계정이 $action일 동안 정지되었습니다.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('처리 실패: $e')));
      }
    }
  }

  // 계정 임시 삭제 (최상위 관리자 보호)
  Future<void> _softDeleteUser(String userId, String email) async {
    if (userId == FirebaseAuth.instance.currentUser?.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('현재 로그인한 본인 계정은 임시 삭제할 수 없습니다.')),
      );
      return;
    }
    if (await _isTargetSuperAdmin(userId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('최상위 관리자는 임시 삭제할 수 없습니다.')),
        );
      }
      return;
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('계정 임시 삭제'),
        content: Text("'$email'\n계정을 임시 삭제하시겠습니까?\n언제든지 다시 복구할 수 있습니다."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('임시 삭제', style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).update({
          'isDeleted': true,
          'deletedAt': FieldValue.serverTimestamp(),
          'deletedBy': 'admin',
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('사용자가 임시 삭제되었습니다.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('임시 삭제 실패: $e')));
        }
      }
    }
  }

  // 휴지통에서 계정 복구
  Future<void> _restoreUser(String userId, String email) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isDeleted': false,
        'deletedAt': null,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('사용자 계정이 성공적으로 복구되었습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('복구 실패: $e')));
      }
    }
  }

  // 영구 삭제 (최상위 관리자 보호)
  Future<void> _permanentDeleteUser(String userId, String email) async {
    if (userId == FirebaseAuth.instance.currentUser?.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('현재 로그인한 본인 계정은 영구 삭제할 수 없습니다.')),
      );
      return;
    }
    if (await _isTargetSuperAdmin(userId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('최상위 관리자는 영구 삭제할 수 없습니다.')),
        );
      }
      return;
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('계정 영구 삭제'),
        content: Text("'$email'\n계정을 영구적으로 삭제하시겠습니까?\n이 작업은 되돌릴 수 없습니다."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('영구 삭제', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('사용자 정보가 영구 삭제되었습니다.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('영구 삭제 실패: $e')));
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
          '사용자 계정 관리',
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
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF1E60E6),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF1E60E6),
          tabs: const [
            Tab(text: '활성 회원'),
            Tab(text: '임시 삭제'),
          ],
        ),
      ),
      body: Column(
        children: [
          // 검색바
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '닉네임 또는 이메일 검색',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE2E5EA)),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val.trim().toLowerCase());
              },
            ),
          ),
          const Divider(height: 1, color: Color(0xFFECEFF1)),

          // 탭 뷰 (활성 회원 vs 임시 삭제)
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildUserList(showDeleted: false),
                _buildUserList(showDeleted: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserList({required bool showDeleted}) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('데이터를 불러오지 못했습니다: ${snapshot.error}'));
        }

        final docs = snapshot.data?.docs ?? [];

        // 필터링 (임시 삭제 여부 및 검색어)
        final filteredDocs = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final isDeleted = data['isDeleted'] == true;

          if (showDeleted && !isDeleted) return false;
          if (!showDeleted && isDeleted) return false;

          final nickname = (data['nickname'] ?? '').toString().toLowerCase();
          final email = (data['email'] ?? '').toString().toLowerCase();
          if (_searchQuery.isEmpty) return true;
          return nickname.contains(_searchQuery) || email.contains(_searchQuery);
        }).toList();

        if (filteredDocs.isEmpty) {
          return Center(
            child: Text(
              showDeleted ? '임시 삭제된 회원이 없습니다.' : '등록된 사용자가 없습니다.',
              style: const TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: filteredDocs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final doc = filteredDocs[index];
            final data = doc.data() as Map<String, dynamic>;
            final userId = doc.id;
            final nickname = data['nickname'] ?? '이름 없음';
            final email = data['email'] ?? '이메일 없음';
            final bool isSuperAdmin = data['isSuperAdmin'] == true || data['role'] == 'super_admin';
            final bool isAdmin = isSuperAdmin || data['isAdmin'] == true || data['role'] == 'admin';
            final isSuspended = data['isSuspended'] == true;
            final bool isSelf = (userId == currentUserId);

            Timestamp? suspendedUntil = data['suspendedUntil'];
            String suspendStatusStr = '';
            if (isSuspended) {
              if (suspendedUntil == null) {
                suspendStatusStr = '영구 정지';
              } else {
                final dt = suspendedUntil.toDate();
                if (DateTime.now().isBefore(dt)) {
                  suspendStatusStr = '정지 중 (~${dt.year}.${dt.month}.${dt.day})';
                } else {
                  suspendStatusStr = '정지 기간 만료됨';
                }
              }
            }

            String dateStr = '';
            if (data['createdAt'] != null && data['createdAt'] is Timestamp) {
              final dt = (data['createdAt'] as Timestamp).toDate();
              dateStr = '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
            }

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSuspended ? Colors.red.shade200 : const Color(0xFFE2E5EA),
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                leading: CircleAvatar(
                  backgroundColor: isSuperAdmin
                      ? Colors.purple.shade50
                      : (isSuspended
                          ? Colors.red.shade50
                          : (isAdmin ? const Color(0xFFE8F1FD) : Colors.grey.shade100)),
                  child: Icon(
                    isSuperAdmin
                        ? Icons.verified_user
                        : (isSuspended
                            ? Icons.block
                            : (isAdmin ? Icons.admin_panel_settings : Icons.person)),
                    color: isSuperAdmin
                        ? Colors.purple
                        : (isSuspended
                            ? Colors.red
                            : (isAdmin ? const Color(0xFF1E60E6) : Colors.grey.shade600)),
                  ),
                ),
                title: Row(
                  children: [
                    Text(
                      nickname,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(width: 6),
                    if (isSuperAdmin)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '최상위 관리자',
                          style: TextStyle(color: Colors.purple.shade800, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      )
                    else if (isAdmin)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E60E6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '관리자',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    if (isSelf)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '내 계정',
                          style: TextStyle(color: Colors.green.shade800, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    if (showDeleted) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (data['deletedBy'] == 'admin') ? Colors.orange.shade100 : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          (data['deletedBy'] == 'admin') ? '관리자 삭제' : '회원 탈퇴',
                          style: TextStyle(
                            color: (data['deletedBy'] == 'admin') ? Colors.orange.shade800 : Colors.grey.shade700,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    if (isSuspended) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          suspendStatusStr,
                          style: TextStyle(color: Colors.red.shade800, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(email, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                    if (dateStr.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('가입일: $dateStr', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ],
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'toggle_admin') {
                      _toggleAdminRole(userId, email, isAdmin);
                    } else if (val == 'suspend') {
                      _showSuspendDialog(userId, email, isSuspended);
                    } else if (val == 'soft_delete') {
                      _softDeleteUser(userId, email);
                    } else if (val == 'restore') {
                      _restoreUser(userId, email);
                    } else if (val == 'permanent_delete') {
                      _permanentDeleteUser(userId, email);
                    }
                  },
                  itemBuilder: (context) {
                    if (showDeleted) {
                      return [
                        const PopupMenuItem(
                          value: 'restore',
                          child: Text('계정 복구', style: TextStyle(color: Colors.green)),
                        ),
                        const PopupMenuItem(
                          value: 'permanent_delete',
                          child: Text('영구 삭제', style: TextStyle(color: Colors.red)),
                        ),
                      ];
                    } else {
                      return [
                        PopupMenuItem(
                          value: 'toggle_admin',
                          child: Text(isSuperAdmin ? '최상위 관리자' : (isAdmin ? '일반 사용자로 변경' : '관리자로 지정')),
                        ),
                        PopupMenuItem(
                          value: 'suspend',
                          child: Text(isSuspended ? '정지 관리 / 해제' : '계정 정지'),
                        ),
                        const PopupMenuItem(
                          value: 'soft_delete',
                          child: Text('임시 삭제', style: TextStyle(color: Colors.orange)),
                        ),
                      ];
                    }
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}
