# 📱 모바일 게시판 팀 프로젝트 (Bulletin Board App)

![Flutter](https://img.shields.io/badge/Flutter-3.13.2+-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Core%20%7C%20Auth%20%7C%20Firestore%20%7C%20Storage%20%7C%20FCM-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Node.js](https://img.shields.io/badge/Cloud%20Functions-Node.js%2022-339933?style=for-the-badge&logo=nodedotjs&logoColor=white)

Flutter와 Firebase를 기반으로 개발된 **실시간 멀티 기능 모바일 커뮤니티 애플리케이션**입니다.  
사용자 인증부터 계층형 댓글, 미디어 첨부, 추천/조회수 기반 피드 정렬, 실시간 FCM 푸시 알림, 체계적인 관리자 시스템 및 오프라인 감지 기능까지 완벽하게 구현되어 있습니다.

---

## 📸 앱 실행 화면 (Screenshots)

| 홈 화면 | 전체글 화면 | 게시글 상세 (좋아요/댓글) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/home.png" width="240" alt="홈 화면"/> | <img src="docs/screenshots/all_posts.png" width="240" alt="전체글 화면"/> | <img src="docs/screenshots/post_detail.png" width="240" alt="게시글 상세 화면"/> |
| **공지사항 TOP3 & 인기글/조회글** | **카테고리 탭 & 정렬** | **본문, 좋아요 트랜잭션 & 대댓글** |

| 게시글 검색 | 마이페이지 | 관리자 시스템 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/search.png" width="240" alt="게시글 검색 화면"/> | <img src="docs/screenshots/mypage.png" width="240" alt="마이페이지 화면"/> | <img src="docs/screenshots/admin.png" width="240" alt="관리자 시스템 화면"/> |
| **필터별 키워드 검색** | **활동 카운트 & 동적 배지** | **사용자/게시글/신고 대시보드** |

---

## 📌 주요 기능 (Key Features)

### 1. 🔐 인증 및 계정 관리 (Authentication & Account)
- **로그인 & 회원가입**: 파이어베이스 이메일/비밀번호 기반 회원가입 및 로그인 세션 관리
- **이메일 인증 (Email Verification)**: 가입 후 이메일 인증 안내 화면 및 인증 메일 재발송 (최상위 관리자는 자동 우회)
- **비밀번호 재설정**: 이메일 링크를 통한 비밀번호 찾기/재설정
- **회원 탈퇴**: 본인 계정 탈퇴 시 `isDeleted: true` 및 `deletedBy: 'user'` 처리 후 안전하게 로그아웃

### 2. 📰 게시판 & 피드 (Bulletin Board & Feeds)
- **홈 화면 피드**: 
  - 📢 **공지사항**: 최신 공지글 상위 3개 고정 노출
  - 👁️ **가장 많이 본 글**: 조회수(`viewCount`) 기준 TOP 5
  - 🔥 **실시간 인기글**: 추천수(`likeCount`) 기반 종합 점수 TOP 5
  - 🆕 **최신 게시물**: 최신 작성일 기준 피드
  - 섹션별 `+` 버튼 클릭 시 전체글 해당 탭으로 바로 이동
- **전체글 화면**: '전체', '인기', '공지' 탭별 필터링 및 인기 점수 가중치 정렬
- **게시글 검색**: '전체', '제목', '작성자', '내용' 필터별 키워드 검색
- **게시글 작성/수정**: 제목, 본문 입력, 이미지 첨부, 관리자 전용 '공지사항으로 등록' 체크박스
- **게시글 상세**: 
  - 세션 기반 중복 방지 조회수 증가
  - DB 원자적 트랜잭션(`runTransaction`)을 적용한 좋아요 토글
  - 일반 댓글 및 특정 댓글에 답글을 남기는 계층형 대댓글(Threaded Replies)
  - 부적절한 게시글 신고 다이얼로그 (자가 신고 방지)

### 3. 👤 마이페이지 & 내 활동 (My Page & Activity)
- **프로필 및 배지**: 닉네임, 이메일, **[최상위 관리자]** / **[관리자]** 동적 배지 표시
- **실시간 활동 카운트**: 내가 쓴 글 / 내가 쓴 댓글 목록 모아보기 및 탭 클릭 시 카운트 실시간 새로고침
- **계정 설정**: 댓글 알림 및 인기글 알림 수신 On/Off 토글

### 🛡️ 4. 종합 관리자 시스템 (Admin Management System)
- **사용자 계정 관리**: 
  - '활성 회원' / '임시 삭제(휴지통)' 회원 탭 구분
  - 계정 정지 (7일 / 30일 / 영구 정지) 및 정지 해제
  - 임시 삭제(휴지통) 및 영구 삭제, 계정 복구
  - 삭제 주체 구별 배지 (**[관리자 삭제]** vs **[회원 탈퇴]**)
  - 일반 관리자 / 최상위 관리자 권한 지정 및 최상위 관리자 강등/정지/삭제 방지 보호
- **전체 게시글 관리**: 전체 글 검색, 필터링, 개별/다중 일괄 삭제
- **신고 관리**: 신고 누적 건수 모니터링, 사유 확인 및 게시글/연관 신고 내역 원스톱 삭제

### 🔔 5. 푸시 알림 및 오프라인 감지 (Notifications & Network)
- **FCM 푸시 알림**: 내 글에 댓글이 달렸거나 게시글이 인기글에 등극할 때 Firebase Cloud Functions(Node.js 22) 백엔드 트리거를 통한 FCM 실시간 푸시 알림 전송
- **인앱 알림함**: 받은 알림 내역 모아보기
- **오프라인 네트워크 감지**: `connectivity_plus` 기반 실시간 네트워크 상태 감지 및 인터넷 끊김 시 상단 붉은색 경고 배너 전역 표시

---

## 🛠 기술 스택 (Tech Stack)

| 구분 | 기술 / 라이브러리 |
| :--- | :--- |
| **Framework** | Flutter (Dart SDK ^3.13.2) |
| **Backend & DB** | Firebase Core, Firebase Auth, Cloud Firestore, Firebase Storage |
| **Push & Functions** | Firebase Cloud Messaging (FCM), flutter_local_notifications, Cloud Functions (Node.js 22) |
| **State & Tools** | SharedPreferences, image_picker, connectivity_plus |

---

## 📁 프로젝트 구조 (Project Structure)

```
lib/
├── main.dart                  # 앱 진입점, AuthGate 및 사용자 상태 검사/우회 로직
├── models/
│   └── post_model.dart        # 게시글 및 댓글 데이터 모델 (Firestore 직렬화)
├── screens/
│   ├── account_settings_screen.dart   # 계정 및 알림 설정 화면
│   ├── admin_dashboard_screen.dart    # 관리자 대시보드 메인 메뉴
│   ├── admin_post_manage_screen.dart  # 게시글 일괄 관리 화면
│   ├── admin_report_list_screen.dart  # 신고 내역 처리 화면
│   ├── admin_user_manage_screen.dart  # 사용자 계정 관리/정지/삭제 화면
│   ├── all_posts_screen.dart          # 전체 게시글 피드 및 카테고리 탭
│   ├── delete_account_dialog.dart     # 회원 본인 계정 탈퇴 다이얼로그
│   ├── email_verification_screen.dart # 이메일 인증 안내 화면
│   ├── forgot_password_screen.dart    # 비밀번호 찾기/재설정 화면
│   ├── home_screen.dart               # 홈 피드 (공지, 인기글, 조회글, 최신글)
│   ├── image_picker_widget.dart       # 이미지 선택 및 Storage 업로드 위젯
│   ├── login_screen.dart              # 로그인 화면
│   ├── my_comments_screen.dart        # 내가 쓴 댓글 모아보기 화면
│   ├── my_page_screen.dart            # 마이페이지 화면
│   ├── my_posts_screen.dart           # 내가 쓴 글 모아보기 화면
│   ├── notification_list_screen.dart  # 인앱 알림함 화면
│   ├── post_detail_screen.dart        # 게시글 상세, 좋아요, 댓글/대댓글, 신고
│   ├── post_form_screen.dart          # 게시글 작성/수정 및 공지 등록
│   ├── post_list_screen.dart          # 하단 4대 탭 메인 스캐폴드
│   ├── post_search_screen.dart        # 게시글 필터별 키워드 검색 화면
│   └── signup_screen.dart             # 회원가입 화면
├── services/
│   ├── auth_service.dart              # 인증 및 계정 관리 서비스
│   ├── network_service.dart           # 오프라인 네트워크 상태 모니터링 서비스
│   ├── notification_service.dart      # FCM 푸시 알림 및 로컬 알림 서비스
│   └── post_view_service.dart         # 세션 기반 게시글 조회수 카운트 서비스
└── widgets/
    └── offline_banner_wrapper.dart    # 인터넷 끊김 전역 오프라인 배너 위젯

functions/
└── index.js                   # Node.js 22 기반 FCM 알림 발송 Cloud Functions
```

---

## 🚀 시작하기 (Getting Started)

### 1. 저장소 클론 및 패키지 설치
```bash
git clone https://github.com/TesterHJ/Bulletin_Board-app-team_project-.git
cd Bulletin_Board-app-team_project-
flutter pub get
```

### 2. Firebase 설정
- Firebase Console에서 프로젝트 생성 후 `google-services.json` 파일 생성
- `android/app/google-services.json` 경로에 배치

### 3. 앱 실행
```bash
flutter run
```

---

## 📄 라이선스 (License)
This project is private for the team project.
