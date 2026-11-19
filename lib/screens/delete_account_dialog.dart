import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// 유저가 탈퇴 버튼을 눌렀을 때 띄울 다이얼로그 함수
Future<void> showUserWithdrawalDialog(BuildContext context) async {
  // 1. "정말 탈퇴하시겠습니까?" 경고창 띄우기
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('계정 탈퇴'),
      content: const Text(
        '정말 탈퇴하시겠습니까?\n\n'
            '탈퇴 시 계정은 임시 삭제 처리되며, '
            '더 이상 해당 계정으로 로그인할 수 없습니다.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text(
            '탈퇴하기',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );

  // 2. 사용자가 '탈퇴하기'를 누른 경우 실행
  if (confirmed == true && context.mounted) {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // ★ 핵심: 기존 관리자 화면 코드를 건드리지 않고 관리자에게 알리는 마법
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'isDeleted': true, // 이 값을 true로 주면 관리자 화면 '임시 삭제' 탭으로 자동 이동됨
          'deletedAt': FieldValue.serverTimestamp(),
          'deletedBy': 'user', // 이 값을 'user'로 주면 관리자 화면에 회색 '회원 탈퇴' 뱃지가 자동으로 뜸
        });

        // 3. 로그아웃 후 로그인 화면으로 강제 이동
        await FirebaseAuth.instance.signOut();

        if (context.mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('계정 탈퇴가 완료되었습니다.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('탈퇴 처리 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }
}