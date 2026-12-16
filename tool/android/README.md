# 운명방어대 Android

서버 프로젝트 `lucky_defence`의 빌드 · Actions에서 실행한다. 연결 대상은 `com.bluehawhy.fate_defence`이다.

- `google_play_connection.yml`은 서비스 계정의 OAuth 인증만 확인한다.
- `build_google_aab_release.yml`은 서명된 `fate_defence.aab`만 만든다. 최초 등록 시 이 파일을 Play Console에서 직접 올리고 Play 앱 서명을 설정한다.
- `build_google_aab_upload.yml`은 서명 후 내부 테스트 트랙에 업로드한다. 기본값 `draft`는 초안 저장이며 `completed`를 선택하면 내부 테스터에게 배포된다. 기존 초안은 먼저 콘솔에서 처리한다. 프로덕션 배포는 지원하지 않는다.

버전을 비워 두면 pubspec 버전명에 한국 날짜와 당일 순번(YYMMDDNNN)을 붙인다. 2026년 12월 15일 첫 빌드는 `0.1.0+261215001`이다. 자정에 001부터 다시 시작하며 999를 넘으면 중단한다.

두 작업은 서버의 프로젝트별 Gradle 볼륨에서 `fate-defence/last-version-code`를 공유한다. 빌드 전에 번호를 예약하므로 실패한 빌드도 순번을 사용한다. 수동 입력은 오늘 날짜와 마지막 예약 번호보다 큰 순번을 사용한다.

캐시를 삭제하거나 독립 실행기(GitHub 호스팅 러너 포함)로 바꾸면 순번이 공유되지 않는다. 이 경우 Play Console과 기존 빌드의 당일 최대 번호를 확인한 뒤 다음 번호를 수동 입력한다.

빌드 때마다 비어 있는 체크아웃에서 설치된 Flutter SDK로 Android 호스트를 생성한다. 패키지명과 서명 템플릿이 달라지면 중단한다. 빌드용 시크릿 5개는 서버의 프로젝트 설정에서 관리한다. 키 파일은 저장소에 올리지 않는다.

## Android 첫 실행과 R8

AndroidX Startup은 Flutter 화면보다 먼저 WorkManager를 시작한다.
광고 SDK의 WorkManager 2.7.0 / Room 2.2.5 조합은 생성된
`WorkDatabase_Impl`을 이름으로 찾고 기본 생성자를 호출한다.
릴리스 빌드의 R8 최적화는 유지하고 `fate-workmanager.pro`로 이 반사 호출에
필요한 두 클래스와 생성자만 보존한다.

생성 호스트의 연결은 다음 명령으로 확인한다.

```bash
python3 -B -m unittest discover -s test -p test_android_launcher.py
```

## 시작 단계 회귀 테스트

`dart tool/android/test_startup.dart`은 오프라인·동의 SDK 오류, 늦은 동의 응답,
음원 플레이어 생성 및 정리 실패를 가짜 SDK로 재현한다. 두 AAB 작업은
버전을 예약하기 전에 이 테스트를 실행한다. 실제 Android 실행 검증은 별도로
AAB에서 기기별 APK를 생성해 새로 설치하고, 광고를 사용할 수 없는 환경에서도
로비 진입과 앱 유지 여부를 확인한다.

## 출시 전 실제 Android 시작 검사

서명 AAB 빌드는 같은 AAB에서 테스트용 키로 만든 APK, AAB/APK 해시 및
검사 스크립트를 `fate-defence-launch-qa.zip`에 넣는다. 출시할 파일은
기존 업로드 키로 서명된 **AAB**이며 QA APK는 재배포하지 않는다.
이미 운명방어대가 설치된 단말을 변경하지 않으므로, 별도의 테스트 단말
(또는 앱이 없는 전용 에뮬레이터)에서 압축을 풀고 아래를 실행한다.

    adb devices
    python launch_gate.py --serial <adb-serial>

설치 버전, 15초 내 로비 프레임, 10초간 동일 프로세스 생존과 마지막
포그라운드 상태가 확인돼야 해당 AAB 해시의 검사 결과가 생성된다.
실패 시 앱의 기존 데이터를 삭제하거나 재설치하지 않는다.
수동 Play 업로드도 검사 결과와 업로드하려는 AAB 해시가 일치할 때만 진행한다.
자동 내부 업로드 워크플로는 전용 ADB 단말의 시리얼을
`FATE_ANDROID_SMOKE_SERIAL`에 설정해야 하고, 검사 실패 시 업로드하지 않는다.

## 플러그인에서 Play 비공개 테스트 제출

1. `play_closed_inspect.yml`에서 Play 트랙 ID와 버전 코드를 확인한다. 임시 편집만
   만들었다가 삭제하며 출시나 설정 변경을 커밋하지 않는다.
2. `build_google_aab_closed.yml`을 선택한다. 검증한 비공개 트랙 ID(현재 `비공개테스트`)와 그
   트랙을 유일하게 식별하는 기존 버전 코드(anchor)를 지정한다. 내부·공개·프로덕션
   트랙 ID, 중복 anchor, 초안/중지/부분 출시 상태에는 제출하지 않는다.
3. 새 AAB를 서명하고 Play가 반환한 SHA-256과 버전을 확인한다. Google의
   `ERROR_IF_IN_REVIEW` 보호로 기존 심사를 밀어내지 않는다. 제출 성공과 테스터
   설치 가능 상태는 별도로 확인한다. 실기기 검증을 출시 후 진행하기로 한
   비공개 테스트에만 이 작업을 사용한다. 내부 업로드의 실행 검사 조건은 그대로다.
