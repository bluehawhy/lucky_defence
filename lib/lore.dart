part of 'main.dart';

extension _Alliance on Faction {
  String title(GameData game) => game.t(this.label, switch (this) {
    Faction.frontier => 'Frontier',
    Faction.crystal => 'Crystal Order',
    Faction.colony => 'Colony',
    Faction.drifters => 'Drifters',
  });

  Color get accent => switch (this) {
    Faction.frontier => amber,
    Faction.crystal => cyan,
    Faction.colony => const Color(0xffff99b6),
    Faction.drifters => const Color(0xffc5a7ff),
  };

  String story(GameData game) => switch (this) {
    Faction.frontier => game.t(
      '개척단은 북문을 닫고 종을 세 번 쳐서 하루를 마쳤다. 고대 침묵자가 종소리를 삼킨 밤, 문밖에는 아직 열두 명이 있었다. 그날부터 대장은 마지막 사람이 돌아올 때까지 북문을 지킨다.',
      'The Frontier used to close the north gate with three bells. The night the Ancient Silencer swallowed their sound, twelve scouts were still outside. Now the captain stands watch until everyone is home.'),
    Faction.crystal => game.t(
      '수정회는 별빛을 모아 왕궁의 밤을 밝혔다. 종이 울리지 않던 밤, 견습생 하나가 궁전의 등을 돌려 성 밖에 길을 냈다. 이튿날 여왕은 등불을 전부 북문으로 옮겼다.',
      'The Order caught starlight to light the palace. When the bells fell silent, an apprentice turned a lamp outward to show the way home. By morning the queen had moved every lamp to the gate.'),
    Faction.colony => game.t(
      '땅속의 균사 군락은 지상의 발소리를 비가 오는 소리로 알았다. 어느 날 그 비가 한자리에서 떨고 있었다. 뿌리를 뻗어 길 잃은 이들을 이끈 뒤로, 군락은 성벽 아래에 귀를 대고 산다.',
      'Underground, the Colony mistook footsteps for rain. One night the rain trembled in one spot. The Colony sent roots to guide the lost travelers home and has kept an ear to the wall ever since.'),
    Faction.drifters => game.t(
      '유랑단의 지도에는 돌아갈 고향 대신 다음 장터가 그려져 있었다. 침묵이 번지자 장터가 하나씩 텅 비었다. 마지막 네 수레가 북문에 모인 날, 그들은 처음으로 지도에 집을 그렸다.',
      'Drifter maps marked the next market, never a home. As the silence spread, the markets emptied one by one. When the last four wagons met at the north gate, their owners drew a house on the map for the first time.'),
  };
}

// Stories follow the portraits even when the roster order changes.
String _heroStory(GameData game, Hero hero) => switch (hero.spriteId) {
  'H01' => game.t(
    '로크는 열두 사수의 이름을 부르다 목소리마저 사라진 걸 알았다. 대신 철갑을 두드리자 어둠 속에서 열두 번의 진동이 돌아왔다. 지금도 교대 전엔 갑옷의 찌그러진 자리를 먼저 짚는다.',
    'Rok lost his voice halfway through roll call. He struck his breastplate and felt twelve taps in reply. Before every watch, he runs a finger over the dent.'),
  'H02' => game.t(
    '루나는 검 끝으로 별을 이어 동생에게 글을 가르쳤다. 북문 위에서 처음으로 하늘에 쓴 한마디는 ‘이쪽’이었다. 성 밖에서 작은 칼 한 자루가 같은 글자를 따라 썼다.',
    'Luna taught her brother to write by tracing stars with her sword. The first words she wrote above the gate were “This way.” Outside the wall, a little blade traced them back.'),
  'H03' => game.t(
    '모아는 길을 잃은 이들의 주머니에 빛나는 포자를 한 줌씩 넣어 주었다. 이듬해 숲에는 열두 갈래의 빛길이 피었다. 길 끝마다 모아가 처음 보는 마을이 있었다.',
    'Moa tucked glowing spores into the pockets of the lost. A year later twelve trails bloomed in the forest. Each led to a village Moa had never seen.'),
  'H04' => game.t(
    '바론은 모래폭풍 속에서 구조 신호 하나를 신기루로 치부한 적이 있다. 다음 날 그 자리에 빈 물통이 남아 있었다. 이제 정찰 보고에 ‘아마도’가 적히면 바론이 직접 나간다.',
    'Baron once dismissed a signal in a sandstorm as a mirage. The next day he found an empty canteen there. Now, if a report says “maybe,” he goes himself.'),
  'H05' => game.t(
    '토토가 북문의 고장 난 종에서 떼어 낸 청동 조각은 손안에서 가늘게 떨렸다. 토토는 그 조각을 네 개의 팔찌로 만들어 동맹마다 하나씩 건넸다.',
    'A bronze chip from the broken bell quivered in Toto’s palm. Toto hammered it into four bracelets, one for each ally.'),
  'H06' => game.t(
    '그론이 계곡에 누워 다리가 된 지 사흘째, 등에 작은 발걸음이 멎었다. 아이가 바위틈에 꽃을 심는 동안 그론은 숨도 쉬지 않았다. 어깨에 핀 그 꽃과 함께 북문에 왔다.',
    'On his third day as a bridge, Gron felt little feet stop on his back. He held his breath while a child planted a flower in a crack. It was blooming on his shoulder when he reached the gate.'),
  'H07' => game.t(
    '시프의 칼은 수정회가 벼렸고 자루는 군락이 길렀다. 두 동맹이 서로의 솜씨를 의심하던 날, 시프는 한 번의 칼질로 두 진영 사이의 철조망을 걷어 냈다.',
    'The Order forged Sif’s blade. The Colony grew its grip. While the two sides argued over the workmanship, Sif cut down the fence between their camps in one stroke.'),
  'H08' => game.t(
    '아르카의 방패에는 작은 창이 열두 개 나 있다. 빛을 길게 비추면 전진, 짧게 두 번 비추면 엄폐. 로크의 사수들은 이제 눈을 감아도 그 신호를 욀 수 있다.',
    'Arka cut twelve windows into a shield. One long flash means advance, two short ones mean cover. Rok’s scouts know the signals by heart.'),
  'H09' => game.t(
    '북문을 닫으라는 명령서에는 베르크의 인장이 찍혀 있었다. 그는 명령을 거둔 뒤 인장을 녹여 열쇠를 만들었다. 그 열쇠는 매일 밤 가장 늦게 나가는 정찰병에게 맡긴다.',
    'Berg’s seal was on the order to shut the gate. He withdrew the order and melted the seal into a key. Each night he gives it to the last scout to leave.'),
  'H10' => game.t(
    '니아는 땅에 배를 붙이고 한참 동안 사냥감을 기다렸다. 흙 너머에서 들려온 건 겁에 질린 심장 소리였다. 니아가 그날 판 굴은 지금도 성 밖으로 이어지는 가장 짧은 길이다.',
    'Nia lay against the earth waiting for prey. What she felt through the soil was a frightened heartbeat. The tunnel she dug that night is still the shortest way out of the fort.'),
  'H11' => game.t(
    '키오는 사라진 니아를 찾아 발자국을 거슬러 갔다. 굴 입구에서 발자국은 한 쌍이었지만 출구에는 열세 쌍이 찍혀 있었다. 그 뒤로 키오는 늘 마지막 발자국 뒤를 지킨다.',
    'Kio went looking for Nia. One set of tracks led into her tunnel and thirteen came out. Ever since, Kio has guarded the very last pair.'),
  'H12' => game.t(
    '노바는 균열을 열 때마다 통행료를 받았다. 북문이 포위된 날, 그는 모은 금화를 한 닢씩 틈에 끼워 문이 닫히지 않게 했다. 마지막 한 닢에는 아직도 누군가의 이 자국이 남아 있다.',
    'Nova used to charge a toll to cross a rift. During the siege he wedged his coins into the seam to hold it open. The last coin still bears somebody’s tooth marks.'),
  'H13' => game.t(
    '궁전의 등을 처음 돌린 견습생은 세라였다. 꾸중을 각오하고 여왕 앞에 서자 이리스가 물었다. “저 끝까지 닿으려면 몇 개가 더 필요하니?”',
    'Sera was the apprentice who turned the palace lamp. Braced for a scolding, she faced Iris. “How many more,” the queen asked, “to reach the far side?”'),
  'H14' => game.t(
    '군락의 뿌리는 오르크의 맥박에 맞춰 자랐다. 오르크는 북문 아래에서 낯선 박자를 듣고 처음으로 한 박자를 쉬었다. 그 틈으로 지상의 심장 소리가 군락 전체에 번졌다.',
    'The roots grew to Ork’s pulse. Feeling an unfamiliar rhythm under the gate, Ork skipped a beat. In that pause the whole Colony felt a heartbeat from above.'),
  'H15' => game.t(
    '드락은 포성이 사라진 첫날 포신에 손을 얹고 동료들의 발사 시점을 짚어 냈다. 지금도 포대의 첫 훈련은 눈을 감고 옆 사람의 포가 언제 울렸는지 맞히는 일이다.',
    'When the guns went silent, Drak rested a palm on the barrel and felt every shot along the line. New gunners still close their eyes and learn to count a neighbor’s shots.'),
  'H16' => game.t(
    '리벳은 시계탑의 멎은 분침이 침묵자를 향하면 떨린다는 걸 알아냈다. 그날 밤 탑에서 분침이 사라졌다. 다음 날 아침 리벳의 조준경이 저절로 움직이기 시작했다.',
    'Rivet noticed the clock tower’s stuck minute hand twitch toward the Silencer. That night the hand vanished. By dawn Rivet’s gunsight could turn on its own.'),
  'H17' => game.t(
    '이리스는 안개 속에서 병사들의 그림자를 하나씩 세어 왔다. 그날 밤 사람보다 그림자가 하나 많았다. 여왕은 여분의 그림자에게 망토를 내주고 이름을 물었다.',
    'Iris counted her soldiers by their shadows in the mist. One night she counted one shadow too many. She gave the extra shadow a cloak and asked its name.'),
  'H18' => game.t(
    '이리스가 건넨 망토 안에는 이름표가 비어 있었다. 그림자는 동그라미 하나를 그려 넣었다. 제로는 지금도 길을 잃은 그림자를 만나면 망토 한쪽을 내민다.',
    'Inside the cloak Iris offered was a blank name tag. The shadow drew a single zero on it. To this day Zero holds out a corner of that cloak to every lost shadow.'),
  'H19' => game.t(
    '베라는 군락을 지키던 가시 울타리를 뽑아 북문 밖에 두 줄로 심었다. 밤이면 포자가 내려앉아 길이 환해진다. 두 줄의 간격은 그론의 어깨보다 한 뼘 넓다.',
    'Vera replanted the Colony’s thorn hedge in two rows outside the gate. Spores light the path at night. It is exactly one hand wider than Gron’s shoulders.'),
  'H20' => game.t(
    '핀의 장부에는 값을 매기지 못한 물건이 넷 있다. 로크의 철판, 세라의 등, 모아의 포자, 토토의 팔찌. 핀은 그 페이지를 펼쳐 놓고 매일 저녁 네 사람 몫의 밥을 짓는다.',
    'Four entries in Finn’s ledger have no price. Rok’s iron plate, Sera’s lamp, Moa’s spores and Toto’s bracelet. Every evening Finn opens that page and cooks for four.'),
  'H21' => game.t(
    '레이는 돌격 중 뒤를 돌아봤다가 아군의 신호가 갑옷에 가려지는 걸 보았다. 그날 창을 내려놓고 성벽에 올랐다. 이제 레이가 쏘는 첫 화살은 늘 길을 알리는 빛을 달고 난다.',
    'Mid-charge, Ray looked back and saw armor blocking the signal lamps. Ray traded a lance for a bow and climbed the wall. The first arrow always carries a light to mark the way.'),
  'H22' => game.t(
    '황혼이 지면 케일은 북문 너머의 불빛을 센다. 열두 번째 불이 들어온 저녁, 조준경 속에 열세 번째 불이 깜박였다. 케일은 방아쇠에서 손을 떼고 로크의 철갑을 두드렸다.',
    'At dusk Kale counts the lights beyond the gate. One evening, just after the twelfth, a thirteenth blinked in the scope. Kale lifted a finger from the trigger and tapped Rok’s armor.'),
  _ => '',
};

String _unitRole(GameData game, AllySpec unit) => switch (unit.spriteId) {
  'S01' => game.t(
    '소총으로 작은 적을 연달아 노립니다. 일반과 희귀 모두 제압형입니다.',
    'Rifle fire favors small enemies. Both Normal and Rare scouts deal concussive damage.'),
  'S02' => game.t(
    '초급은 화염으로 두 번 타격하고, 비밀 등급은 한 발로 방어력을 무시합니다.',
    'Common guards strike twice with fire. Hidden guards fire a single armor-piercing shot.'),
  'S03' => game.t(
    '큰 적을 상대하는 파쇄형입니다. 사거리가 짧아 길목 가까이에 두면 좋습니다.',
    'Explosive strikes favor large targets. Deploy close to the path to make the most of the short reach.'),
  'S04' => game.t(
    '수정 화살로 큰 적을 노립니다. 특수 등급은 관통형으로 바뀌어 두꺼운 장갑에 강합니다.',
    'Crystal arrows excel against large enemies. Unique archers switch to piercing shots against heavy armor.'),
  'S05' => game.t(
    '짧은 발톱으로 길목의 적을 벱니다. 어느 등급이든 적 크기에 따른 피해 감소가 없습니다.',
    'Short claws work best beside the path. All ranks deal full damage against every enemy size.'),
  'S06' => game.t(
    '멀리서 포자를 던집니다. 전설 등급은 빠른 관통 공격으로 방어력을 무시합니다.',
    'Hurls spores from a distance. Legendary slingers bypass armor with rapid piercing shots.'),
  'S07' => game.t(
    '긴 사거리의 중화기입니다. 일반은 장갑을 뚫고, 특수부터는 작은 적에 강합니다.',
    'A long-range heavy weapon. Normal wardens pierce armor, while higher ranks excel against small targets.'),
  'S08' => game.t(
    '넓은 사거리로 여러 길목을 지킵니다. 초급과 신화는 관통형이고, 희귀와 영웅 등급은 표준형입니다.',
    'Covers a wide area. Common and Mythic wings pierce armor. Rare and Epic wings deal normal damage.'),
  'S09' => game.t(
    '먼 거리에서 사격합니다. 희귀는 장갑을 뚫고, 영웅과 전설 등급은 빠르게 작은 적을 노립니다.',
    'Fires from afar. Rare scouts pierce armor. Epic and Legendary scouts fire rapidly at small enemies.'),
  'S10' => game.t(
    '상공에서 큰 적을 노립니다. 특수는 두 번 타격하고 영웅 등급은 방어력을 무시합니다.',
    'Strikes large targets from above. Unique wings hit twice and Epic wings ignore armor.'),
  _ => '',
};
