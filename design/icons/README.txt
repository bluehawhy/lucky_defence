운명 방어대  /  Lucky Defence

Web
Flutter의 web 폴더에 favicon.png와 icons 폴더를 복사한다.
기존 manifest.json의 icons 항목만 manifest-icons.json에 맞춰 갱신한다.
홈 화면에 추가할 때 apple-touch-icon.png를 사용한다.
favicon.ico에는 16, 32, 48px가 들어 있다.

Toss
앱인토스 콘솔에 LuckyDefence-600.png를 등록한다. 배경을 포함한 정사각형 PNG다.

Android
GooglePlay-512.png는 스토어 등록용이다.
Android 배포 준비 스크립트가 res를 android/app/src/main/res에 병합한다.
매니페스트의 android:icon과 android:roundIcon이 @mipmap/ic_launcher를 가리킨다.
API 26 이상은 전경과 배경을 분리한 적응형, 이전 버전은 일반 아이콘을 사용한다.
API 33 이상의 테마 아이콘은 기존 그림의 전경 실루엣을 사용한다.
생성 리소스 검증은 python3 -B -m unittest discover -s test -p test_android_launcher.py.
밀도별 일반 크기는 48, 72, 96, 144, 192px이고 각 레이어는 108, 162, 216, 324, 432px다.

iPhone
AppIcon.appiconset은 Xcode의 단일 크기 방식용이다. 1024px 불투명 PNG를 포함한다.
기존 AppIcon을 백업하고 ios/Runner/Assets.xcassets 안에 넣는다.
individual 폴더에는 개별 크기를 지정하는 프로젝트용 PNG가 있다.

Source
guardian.png는 투명한 수호대장 전경이며 sky.png는 배경이다.
