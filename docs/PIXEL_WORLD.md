# 픽셀풍 오리지널 캐릭터 가이드

## 방향

- 16비트 아케이드 전략 게임처럼 작은 화면에서도 구분되는 짧은 이름을 사용합니다.
- 진영 색과 장비 실루엣을 캐릭터 식별 기준으로 삼습니다.
- 기존 게임의 고유명사, 종족명, 유닛명을 사용하지 않습니다.
- [캐릭터 도감](../design/samples/characters/README.md)의 번호를 `lib/units.dart`의 `spriteId`로 사용합니다. 전장, 소환 안내, 도감, 영웅 정보와 조합 목록은 같은 ID로 [개별 이미지](../assets/sprites/characters)를 불러옵니다.
- 영웅은 H01~H22, 소환 유닛은 S01~S15입니다. 기본 스프라이트에 [등급별 장식](../lib/ranked_sprite.dart)을 덧그립니다. 초급은 원화, 일반은 테두리, 희귀는 빛 조각, 특수부터는 날개가 추가됩니다. 비밀과 영웅은 섬광, 전설과 신화는 왕관과 보석으로 구분됩니다.
- 적은 `assets/sprites/pixel-roster-sample.png`의 기존 적 이미지를 사용합니다.

## 진영

[네 동맹의 기원과 물목섬에서의 첫 전투](story.md)에서 영웅과 유닛의 사연을 읽을 수 있습니다.

| 진영 | 도트 아트 색상 제안 | 시각 키워드 |
|---|---|---|
| 개척단 | 황동·회청색 | 사각 헬멧, 작은 총, 각진 장갑 |
| 수정회 | 청록·은색 | 발광 수정, 망토, 뾰족한 방패 |
| 균사 군락 | 자주·적갈색 | 둥근 껍질, 포자 구름, 갈고리 발톱 |
| 유랑단 | 모래색·보라색 | 망토, 고철 장비, 작은 도구 |

## 고정 영웅 22종

| 도감 번호 | 이름 | 진영 |
|---|---|---|
| [H01](../assets/sprites/characters/H01.webp) | 철갑 대장 로크 | 개척단 |
| [H02](../assets/sprites/characters/H02.webp) | 별무리 검객 루나 | 수정회 |
| [H03](../assets/sprites/characters/H03.webp) | 포자 사제 모아 | 균사 군락 |
| [H04](../assets/sprites/characters/H04.webp) | 황무지 지휘관 바론 | 개척단 |
| [H05](../assets/sprites/characters/H05.webp) | 고철술사 토토 | 유랑단 |
| [H06](../assets/sprites/characters/H06.webp) | 바위 거인 그론 | 균사 군락 |
| [H07](../assets/sprites/characters/H07.webp) | 틈새 검객 시프 | 유랑단 |
| [H08](../assets/sprites/characters/H08.webp) | 수정 방패 아르카 | 수정회 |
| [H09](../assets/sprites/characters/H09.webp) | 개척 장군 베르크 | 개척단 |
| [H10](../assets/sprites/characters/H10.webp) | 잠복 사냥꾼 니아 | 균사 군락 |
| [H11](../assets/sprites/characters/H11.webp) | 추적자 키오 | 균사 군락 |
| [H12](../assets/sprites/characters/H12.webp) | 균열 군주 노바 | 유랑단 |
| [H13](../assets/sprites/characters/H13.webp) | 광휘술사 세라 | 수정회 |
| [H14](../assets/sprites/characters/H14.webp) | 군락 심장 오르크 | 균사 군락 |
| [H15](../assets/sprites/characters/H15.webp) | 포격수 드락 | 개척단 |
| [H16](../assets/sprites/characters/H16.webp) | 기계공 리벳 | 개척단 |
| [H17](../assets/sprites/characters/H17.webp) | 안개 여왕 이리스 | 수정회 |
| [H18](../assets/sprites/characters/H18.webp) | 그림자 추적자 제로 | 수정회 |
| [H19](../assets/sprites/characters/H19.webp) | 포자 여왕 베라 | 균사 군락 |
| [H20](../assets/sprites/characters/H20.webp) | 유랑 상인 핀 | 유랑단 |
| [H21](../assets/sprites/characters/H21.webp) | 철갑 사수 레이 | 수정회 |
| [H22](../assets/sprites/characters/H22.webp) | 황혼 저격수 케일 | 균사 군락 |

## 소환 유닛 15종

아래 15종이 모든 등급에 등장합니다. [소환 등급과 공격력 표](combat-stats.md#소환-유닛-120개-조합)에서 등급별 확률, 피해 유형, 타수, 강화량, 공격 주기를 확인할 수 있습니다.

| 도감 번호 | 이름 | 진영 |
|---|---|---|
| [S01](../assets/sprites/characters/S01.webp) | 개척 사수 | 개척단 |
| [S02](../assets/sprites/characters/S02.webp) | 화염 방패병 | 개척단 |
| [S03](../assets/sprites/characters/S03.webp) | 수정 돌격수 | 수정회 |
| [S04](../assets/sprites/characters/S04.webp) | 수정 사수 | 수정회 |
| [S05](../assets/sprites/characters/S05.webp) | 가시 추적자 | 균사 군락 |
| [S06](../assets/sprites/characters/S06.webp) | 포자 투척수 | 균사 군락 |
| [S07](../assets/sprites/characters/S07.webp) | 강철 수호기 | 개척단 |
| [S08](../assets/sprites/characters/S08.webp) | 유영 날개 | 균사 군락 |
| [S09](../assets/sprites/characters/S09.webp) | 하늘 정찰대 | 개척단 |
| [S10](../assets/sprites/characters/S10.webp) | 수정 날개 | 수정회 |
| [S11](../assets/sprites/characters/S11.webp) | 고철 총잡이 | 유랑단 |
| [S12](../assets/sprites/characters/S12.webp) | 균열 암살자 | 유랑단 |
| [S13](../assets/sprites/characters/S13.webp) | 황야 폭격수 | 유랑단 |
| [S14](../assets/sprites/characters/S14.webp) | 유랑 비행선 | 유랑단 |
| [S15](../assets/sprites/characters/S15.webp) | 잠복 사냥꾼 | 균사 군락 |

## 라운드 적 50종

[웨이브별 능력치](combat-stats.md#50웨이브-적-편성)에서 적의 체력, 보호막, 방어력과 크기를 확인할 수 있습니다.

1. 먼지 척후병
2. 화염 돌격수
3. 수리 요정
4. 망령 사수
5. 폐허 거수
6. 가시벌레
7. 포자 사수
8. 굴굴이
9. 철갑 멧돼지
10. 군락 수호핵
11. 별무리 검객
12. 수정 창병
13. 공명술사
14. 그림자 칼날
15. 수정 관문
16. 잔해 질주차
17. 철갑 보행기
18. 포격 거인
19. 톱니 지뢰
20. 용광로 괴수
21. 공허 나방
22. 황혼 맹수
23. 파편 요정
24. 열기 먹보
25. 부유 군락
26. 수송 드론
27. 감시등
28. 굴착 괴수
29. 중력 구슬
30. 방벽 기사
31. 돌격선
32. 유리날개
33. 파동 탐지기
34. 폭풍 순양함
35. 상공 성채
36. 잔영 꼬마
37. 군락 여왕
38. 수정 알
39. 애벌레 괴물
40. 심층 군주
41. 유성 기수
42. 분광 방패
43. 공간 비틀이
44. 유성 운반체
45. 균열문
46. 바위껍질 파수꾼
47. 메마른 사냥꾼
48. 눈바위 거수
49. 바람깃새
50. 고대 침묵자
