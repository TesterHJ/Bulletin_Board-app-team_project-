# mobile_team_project

방법 : Android Studio GUI 메뉴 사용
1. Android Studio 첫 화면에서 Get from VCS 클릭

2. URL 칸에 [https://github.com/TesterHJ/mobile_team_project.git]
   (https://github.com/TesterHJ/mobile_team_project.git)
   입력 후 Clone 클릭

4. 열린 프로젝트의 android/app/ 폴더에 google-services.json 파일로 본인 firebase 연결하기 (아래 참고)

5.  터미널에서 flutter pub get 실행



방법 : 팀원도 본인의 Firebase 프로젝트를 직접 생성해 사용
각자 독립된 환경에서 개발하고 싶다면, 팀원이 직접 Firebase 콘솔에서 본인용 무료 프로젝트를 만들고 본인의 google-services.json을 발급받아 쓰게 하는 것이 정석입니다.


주의할 점 (패키지명 일치):

팀원이 Firebase 콘솔에서 새 앱을 등록할 때, 프로젝트에 설정된 패키지명(Package Name / Application ID)과 정확히 똑같은 이름을 입력해야 합니다.
android/app/build.gradle.kts의 applicationId (com.example.mobile_team_project)를 그대로 복사해 등록하세요.


진행 방식:

팀원이 본인 Firebase 콘솔에 접속해 프로젝트 생성 및 Android 앱 등록 (동일한 패키지명 입력)
팀원 본인 계정의 google-services.json을 다운받아 자신의 android/app/에 넣고 개발 진행
마지막에 배포하거나 통일할 때는 최종 관리자의 google-services.json 1개로만 교체하면 끝납니다.
