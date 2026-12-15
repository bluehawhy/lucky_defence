# 운명방어대 Android

서버 프로젝트 `lucky_defence`의 빌드 · Actions에서 실행한다. 연결 대상은 `com.bluehawhy.fate_defence`이다.

- `google_play_connection.yml`은 서비스 계정의 OAuth 인증만 확인한다.
- `build_google_aab_release.yml`은 서명된 `fate_defence.aab`만 만든다. 최초 등록 시 이 파일을 Play Console에서 직접 올리고 Play 앱 서명을 설정한다.
- `build_google_aab_upload.yml`은 서명 후 내부 테스트 트랙에 업로드한다. 기본값 `draft`는 초안 저장이며 `completed`를 선택하면 내부 테스터에게 배포된다. 기존 초안은 먼저 콘솔에서 처리한다. 프로덕션 배포는 지원하지 않는다.

버전을 비워 두면 pubspec 버전과 2020-01-01 UTC 이후 경과 초를 사용한다. 수동 입력 시 직전 코드보다 큰 버전 코드가 필요하다. 예시 `0.1.0+230000000`.

빌드 때마다 비어 있는 체크아웃에서 설치된 Flutter SDK로 Android 호스트를 생성한다. 패키지명과 서명 템플릿이 달라지면 중단한다. 빌드용 시크릿 5개는 서버의 프로젝트 설정에서 관리한다. 키 파일은 저장소에 올리지 않는다.
