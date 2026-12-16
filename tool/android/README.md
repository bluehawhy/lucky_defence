# 운명방어대 Android

서버 프로젝트 `lucky_defence`의 빌드 · Actions에서 실행한다. 연결 대상은 `com.bluehawhy.fate_defence`이다.

- `google_play_connection.yml`은 서비스 계정의 OAuth 인증만 확인한다.
- `build_google_aab_release.yml`은 서명된 `fate_defence.aab`만 만든다. 최초 등록 시 이 파일을 Play Console에서 직접 올리고 Play 앱 서명을 설정한다.
- `build_google_aab_upload.yml`은 서명 후 내부 테스트 트랙에 업로드한다. 기본값 `draft`는 초안 저장이며 `completed`를 선택하면 내부 테스터에게 배포된다. 기존 초안은 먼저 콘솔에서 처리한다. 프로덕션 배포는 지원하지 않는다.

버전을 비워 두면 pubspec 버전명에 한국 날짜와 당일 순번(YYMMDDNNN)을 붙인다. 2026년 12월 15일 첫 빌드는 `0.1.0+261215001`이다. 자정에 001부터 다시 시작하며 999를 넘으면 중단한다.

두 작업은 서버의 프로젝트별 Gradle 볼륨에서 `fate-defence/last-version-code`를 공유한다. 빌드 전에 번호를 예약하므로 실패한 빌드도 순번을 사용한다. 수동 입력은 오늘 날짜와 마지막 예약 번호보다 큰 순번을 사용한다.

캐시를 삭제하거나 독립 실행기(GitHub 호스팅 러너 포함)로 바꾸면 순번이 공유되지 않는다. 이 경우 Play Console과 기존 빌드의 당일 최대 번호를 확인한 뒤 다음 번호를 수동 입력한다.

빌드 때마다 비어 있는 체크아웃에서 설치된 Flutter SDK로 Android 호스트를 생성한다. 패키지명과 서명 템플릿이 달라지면 중단한다. 빌드용 시크릿 5개는 서버의 프로젝트 설정에서 관리한다. 키 파일은 저장소에 올리지 않는다.

## 시작 단계 회귀 테스트

`dart tool/android/test_startup.dart`은 오프라인·동의 SDK 오류, 늦은 동의 응답,
음원 플레이어 생성 및 정리 실패를 가짜 SDK로 재현한다. 두 AAB 작업은
버전을 예약하기 전에 이 테스트를 실행한다. 실제 Android 실행 검증은 별도로
AAB에서 기기별 APK를 생성해 새로 설치하고, 광고를 사용할 수 없는 환경에서도
로비 진입과 앱 유지 여부를 확인한다.
