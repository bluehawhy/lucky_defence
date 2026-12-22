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

  String chapter(GameData game) => switch (this) {
    Faction.frontier => game.t('북문의 밤', 'Night at the North Gate'),
    Faction.crystal => game.t('부서진 별의 왕국', 'Kingdom of the Broken Star'),
    Faction.colony => game.t('대지의 심장', 'Heart of the Earth'),
    Faction.drifters => game.t('고향을 잃은 자들', 'Those Who Lost Their Home'),
  };

  String story(GameData game) => switch (this) {
    Faction.frontier => game.t(
      '개척단의 성문은 해 질 녘 세 번째 종에 닫혔다. 어느 겨울밤, 종추가 세 번 흔들리는 동안 눈 쌓인 광장에는 아무 소리도 나지 않았다. 성 밖에는 사수 열두 명이 남아 있었다. 장군은 빗장을 걸라고 했고, 대장 로크는 빗장 틈에 팔을 밀어 넣었다.\n\n새벽에 열두 명이 모두 돌아왔다. 뒤따라온 피란민은 백 명이 넘었다. 마지막 아이가 건넨 젖은 지도에는 아직 구조하지 못한 마을들이 서쪽 나루까지 줄지어 있었다.',
      'The Frontier gates closed on the third bell at dusk. One winter evening the clapper swung three times without a sound in the snowy square. Twelve scouts were still outside. The general ordered the gate barred. Captain Rok put his arm in the way.\n\nAll twelve returned at dawn, followed by more than a hundred refugees. The last child handed over a wet map. The villages still waiting for help stretched all the way to the western landing.'),
    Faction.crystal => game.t(
      '수정 왕국에서는 별빛을 모아 겨울에도 밀을 익혔다. 빛을 나누는 일은 수정회의 몫이었다. 흉년이 들자 이리스는 하루만 밤을 없애 달라고 청했다. 그런데 이튿날에도 해는 지지 않았다. 사흘째 되던 날, 별이 유리처럼 갈라졌다.\n\n빛을 거두는 법을 아는 이는 왕궁에 남아 있지 않았다. 세라가 거대한 거울을 깨뜨리자 마침내 밤이 돌아왔다. 불탄 들판을 뒤로하고 이리스는 마지막 백성까지 동쪽 나루로 이끌었다. 배마다 한 줌씩, 어둠 속에서 싹을 틔운 밀을 실었다.',
      'A single star ripened wheat through winter in the Crystal Kingdom. The Order rationed its light. When famine came, Iris asked for one night of extra daylight. At noon on the third unending day, the star cracked like glass.\n\nThe palace had long forgotten how to turn the light off. Sera smashed the great mirror and night finally fell. Leaving the scorched fields behind, Iris led her people to the eastern landing. Each boat took a handful of wheat that had sprouted in the dark.'),
    Faction.colony => game.t(
      '산 아래 첫 버섯이 돋던 날부터 군락은 하나의 심장으로 살았다. 오르크가 잠들면 모두 잠들었고, 그가 아프면 온 숲이 앓았다. 어느 봄, 땅속에 낯선 박동이 섞였다. 군락의 법대로라면 그 뿌리는 해 뜨기 전에 잘라야 했다.\n\n베라가 흙을 걷자 제각기 뛰는 어린 심장 수백 개가 드러났다. 오르크가 처음으로 숨을 고르고 아이들의 박자를 기다렸다. 그중 가장 작은 맥박 하나가 지하수를 따라 멀어졌다. 군락은 그 아이를 찾아 강으로 올라왔다.',
      'From the first mushroom under the mountain, the Colony shared one heart. When Ork slept, all slept. When he sickened, the forest ached. One spring a strange beat joined his. By law the offending root had to be cut before dawn.\n\nVera dug down and found hundreds of young hearts, each with its own rhythm. For the first time Ork paused to listen. The faintest pulse drifted away on an underground stream. The Colony followed it up to the river.'),
    Faction.drifters => game.t(
      '소금길 끝의 장터에서는 수레를 둥글게 세우면 그 안이 마을이었다. 어느 장날 땅이 갈라져 우물과 빵집과 절반의 이웃이 건너편으로 사라졌다. 틈을 여닫는 노바조차 같은 길을 두 번 열 수는 없었다.\n\n남은 네 수레는 헤어진 이들이 찾아올 수 있게 가는 곳마다 장을 열었다. 석 달 뒤, 핀은 물목섬에서 건너온 밀가루 자루에 묶인 익숙한 매듭을 발견했다. 고향 빵집 주인만이 한 손으로 묶을 줄 아는 매듭이었다.',
      'At the end of the salt road, a ring of wagons made a village. One market day the earth split, taking the well, the bakery and half the neighbors to the far side. Even Nova could never open a rift to the same place twice.\n\nThe four remaining wagons held a market at every stop so the missing could find them. Three months later Finn saw a familiar knot on a flour sack from an island downriver. Only the baker back home tied a sack that way, with one hand.'),
  };
}

String _campaignTitle(GameData game) => game.t(
    '빈 배가 돌아올 때까지',
    'Until the Boats Come Back Empty');

List<String> _campaignStory(GameData game) => [
  game.t(
    '물목섬에 닿은 첫 배는 서쪽에서 왔다. 한쪽 팔에 붕대를 감은 사내가 내리며 동쪽으로 가는 배를 물었다. 때마침 동쪽에서 온 배가 그 옆에 닿았다. 뱃머리에 선 여왕이 서쪽으로 가는 길은 아직 열려 있느냐고 물었다.',
    'The first boat to reach the island came from the west. A man with a bandaged arm stepped off and asked about passage east. Just then the eastern boat arrived. A queen at the bow asked if the way west was still open.'),
  game.t(
    '두 배 사이로 뗏목 하나가 떠밀려 왔다. 뗏목에 엉킨 뿌리를 풀던 베라가 손을 멈췄다. 양쪽 강둑에서 수백 명이 물가를 서성이고 있었다. 누구 하나 살려 달라는 소리가 없었다. 로크는 그 고요를 기억했다. 고대 침묵자가 강까지 왔다.',
    'A raft drifted between the boats. Vera stopped untangling the roots caught in its timbers. She could feel hundreds of feet pacing the waterline on both banks. Not a single cry for help. Rok knew that quiet. The Ancient Silencer had reached the river.'),
  game.t(
    '머리 위에서 밧줄 사다리가 내려왔다. 비행선 난간에 매달린 핀이 손가락으로 섬 한가운데 버려진 요새를 가리켰다. 지붕 위 아이들이 돌멩이로 커다란 화살표 두 개를 그려 놓았다. 하나는 동쪽, 하나는 서쪽을 향했다.',
    'A rope ladder dropped from above. Hanging over the rail of an airship, Finn pointed to the abandoned fort at the heart of the island. On its roof children had laid out two enormous arrows in stones. One pointed east, the other west.'),
  game.t(
    '이리스가 왕관에서 마지막 별 조각을 빼 등대에 끼웠다. 베라는 물밑에 뿌리를 뻗어 배를 끌 밧줄 두 가닥을 엮었다. 핀은 수레바퀴를 떼어 그 줄을 감을 도르래를 만들었다. 로크가 두 사공의 손에 한 가닥씩 쥐여 주었다.',
    'Iris took the last star shard from her crown and set it in the beacon. Vera wove roots into towlines beneath the water. Finn built a winch from wagon wheels. Rok put a line in each ferryman’s hands.'),
  game.t(
    '“몇 번이나 더 다녀올까요?” 한 사공이 젖은 흙에 썼다. 로크가 대답을 적기도 전에 버섯 갓을 뒤집어쓴 아이가 작은 뿌리로 그 밑에 삐뚤빼뚤한 글씨를 남겼다. “양쪽에서 다 빈 배가 돌아올 때까지.”',
    '“How many more crossings?” one ferryman wrote in the wet earth. Before Rok could reply, a child in a mushroom cap had scratched an answer underneath with a tiny root. “Until the boats come back empty from both sides.”'),
  game.t(
    '그날 물목섬 요새에 처음으로 네 깃발이 나란히 걸렸다. 운명 방어대가 결성된 날이다. 수호대장인 당신이 망루에 오르자 물안개 속에서 먼지 척후병이 모습을 드러낸다. 두 배는 이제 막 섬을 떠났다.',
    'For the first time four banners flew together above the fort. That day, Fate Defence was born. As their captain, you climb the watchtower and spot a Dust Scout in the river mist. Both boats have just cast off.'),
];

// Stories follow the portraits even when the roster order changes.
String _heroStory(GameData game, Hero hero) => switch (hero.spriteId) {
  'H01' => game.t(
    '로크는 빗장에 눌린 팔로 성문을 세 번 쳤다. 잠시 뒤 나무 문짝이 두 번 가늘게 떨렸다. 아침이 되자 팔은 어깨까지 시퍼랬다. 의원이 한 달은 쉬라는데 로크는 왼손으로 첫 구조대 명부에 서명했다.',
    'With his trapped arm Rok struck the gate three times. Twice the wood trembled in reply. By morning the bruise reached his shoulder. The doctor ordered a month of rest. Rok signed up for the first rescue patrol with his left hand.'),
  'H02' => game.t(
    '루나는 검 끝으로 별을 이으며 동생에게 글을 가르쳤다. 별이 깨지자 오래 외운 글자가 전부 흐트러졌다. 피란선 갑판에서 동생이 새 별자리를 그려 보였다. 삐뚤빼뚤했지만 분명 ‘집’이라고 읽혔다.',
    'Luna taught her brother letters by tracing stars with her sword. The shattering scattered every word they knew. On the evacuation ship he showed her a new constellation. Crooked as it was, it clearly spelled “home.”'),
  'H03' => game.t(
    '모아는 죽은 이의 기억을 포자에 담아 다음 세대에 건네는 사제였다. 어린 심장 하나가 물었다. “내 안에 빈 곳도 남겨 주실래요?” 모아는 그날부터 장례가 끝나면 포자 한 줌을 바람에 놓아준다.',
    'Moa passed the memories of the dead to the young in spores. The first little heart asked, “Could you leave some room in me?” Now Moa lets one handful drift away after every funeral.'),
  'H04' => game.t(
    '바론은 수색을 마친 마을마다 지도에 가위표를 쳤다. 피란민 아이가 그중 하나를 손톱으로 긁어냈다. “우리 할머니는 지붕에 숨어요.” 바론은 그날부터 집을 셀 때 굴뚝까지 올려다본다.',
    'Baron crossed out every village he searched. A child scratched one cross away. “Grandma hides on the roof.” Ever since, Baron looks all the way up to the chimney before he counts a house as empty.'),
  'H05' => game.t(
    '토토의 수리점은 갈라진 땅 건너편에 남았다. 이쪽에 남은 건 주머니에 든 나사 여섯 개뿐이었다. 그걸로 수레 네 대와 핀의 안경을 고치고도 하나가 남았다. 마지막 나사는 가게 문패를 다시 달 때 쓸 작정이다.',
    'Toto’s workshop vanished across the rift. Six screws remained in a pocket. Four wagons and Finn’s spectacles took five. The last screw is for hanging the shop sign again.'),
  'H06' => game.t(
    '그론은 군락이 처음 뿌리내린 돌이었다. 몸을 일으키면 숲이 무너질까 두려워 천 년을 누워 지냈다. 어린 뿌리들이 제 힘으로 천장을 받친 날, 그론은 태어나 처음으로 자기 발밑을 보았다.',
    'Gron was the stone where the Colony first took root. For a thousand years he lay still, afraid to bring down the forest. When young roots held up the cavern roof, he saw the ground beneath his feet for the first time.'),
  'H07' => game.t(
    '시프는 장터 한복판에서 칼을 갈아 주며 살았다. 땅이 갈라진 날 손에 남은 건 빵집 주인이 맡긴 무딘 칼 한 자루였다. 시프는 어느 장에 가든 칼을 내놓고 주인이 올 자리 하나를 비워 둔다.',
    'Sif sharpened blades in the market square. When the earth split, the baker’s blunt knife was still in hand. At every new market Sif lays out the knife and leaves a seat for its owner.'),
  'H08' => game.t(
    '아르카의 방패는 왕의 얼굴을 비추도록 닦는 게 법이었다. 들판이 타들어 가자 그는 방패를 뒤집어 보리밭 위에 그늘을 만들었다. 수확을 마친 농부들이 그 안쪽에 저마다 이름을 새겼다.',
    'By law Arka kept the shield polished to reflect the sovereign. As the fields burned, Arka turned it over to shade the barley. After harvest the farmers carved their names on the inside.'),
  'H09' => game.t(
    '베르크는 성을 구하려면 열둘을 버려야 한다고 계산했다. 살아 돌아온 열둘 뒤로 사람들이 끝없이 들어오자 그는 세기를 그만뒀다. 다음 날 장군의 인장을 녹여 북문 바깥에서도 쓸 수 있는 열쇠를 만들었다.',
    'Berg had reckoned the fort could be saved at the cost of twelve. He stopped counting when the crowd behind them filled the square. The next day he melted his seal into a key that could open the gate from outside.'),
  'H10' => game.t(
    '니아는 지하수에 빠진 어린 심장을 쫓아 좁은 굴을 팠다. 끝에서 기다린 건 눈이 시릴 만큼 밝은 하늘이었다. 니아는 도로 굴속에 머리를 넣고 뒤따라오는 이들에게 경고했다. “위에도 심해가 있어.”',
    'Nia dug after the little heart swept into the stream. At the end was a sky so bright it hurt. She ducked back into the tunnel to warn the others. “There’s a deep ocean up here too.”'),
  'H11' => game.t(
    '키오는 온 숲이 한 박자로 뛰던 시절에도 발자국의 주인을 가려냈다. 지하수 가장자리에서 작은 뿌리가 매듭을 지은 자국을 찾았다. 떠내려간 아이가 길을 잃을 때마다 남기는 표시였다.',
    'Even when the forest beat as one, Kio could tell every footprint apart. By the stream he found the imprint of a root tied in a knot. The missing child left one at every unfamiliar turn.'),
  'H12' => game.t(
    '노바는 장터 아래에 지름길을 뚫고 통행료를 받았다. 균열이 벌어진 날에도 금고는 무거웠다. 노바는 금화를 문틈에 한 닢씩 박아 사람들이 건널 시간을 벌었다. 마지막 한 닢을 빼면 어디로 길이 열릴지 아직도 모른다.',
    'Nova charged for a shortcut beneath the market. When the rift split wide, the strongbox was heavy. Nova wedged coins into the seam to buy time for people to cross. Nobody knows where the road will open if the last coin comes loose.'),
  'H13' => game.t(
    '세라는 등불 하나 제대로 끄지 못해 시험에서 세 번 떨어진 견습생이었다. 네 번째 시험 날, 감독관이 눈을 가리자 망치를 집어 들었다. 대거울에 첫 금이 간 순간, 창밖에서 사흘 만에 귀뚜라미가 울었다.',
    'Sera had failed the dimming exam three times. At her fourth attempt the examiner shielded his eyes. She picked up a hammer. At the first crack in the great mirror, a cricket sang for the first time in three days.'),
  'H14' => game.t(
    '오르크는 자기가 멈추면 세상도 끝난다고 믿었다. 어린 심장들을 위해 처음으로 박동을 한 번 거른 순간, 숲은 수백 가지 소리로 가득 찼다. 그날 밤 오르크는 태어나서 처음 혼자 잠들었다.',
    'Ork believed the world would end if he stopped. He skipped one beat for the young hearts and the forest filled with hundreds of sounds. That night, for the first time, he fell asleep alone.'),
  'H15' => game.t(
    '드락의 포대에는 눈사태가 난 골짜기를 향해 한 발씩 쏘라는 명령이 떨어졌다. 드락은 포탄 대신 밧줄을 단 쇳덩이를 장전했다. 아침까지 그 줄을 잡고 건너온 사람이 마흔셋이었다.',
    'Drak was ordered to fire into the avalanche pass. He loaded an iron weight tied to a rope. By morning forty-three people had crossed hand over hand.'),
  'H16' => game.t(
    '리벳은 종탑을 뜯어 보고도 고장 난 곳을 찾지 못했다. 그런데 종 아래 늘어진 줄을 물동이에 담그자 수면에 동그라미가 번졌다. 이제 개척단의 초소마다 물을 가득 채운 양철 대야가 하나씩 놓여 있다.',
    'Rivet took the bell tower apart and found nothing broken. Then the bell rope dipped into a bucket and rings spread across the water. Every Frontier post now keeps a tin basin filled to the brim.'),
  'H17' => game.t(
    '이리스는 사흘 내내 거울 앞에서 해를 지우라는 명령을 되풀이했다. 끝내 해가 지자 왕좌에 망치 자국이 남은 거울 조각을 올려놓고 궁을 나왔다. 재판을 열어 달라는 세라의 청에 여왕은 피고인 명단 맨 위에 자기 이름을 썼다.',
    'For three days Iris ordered the sun to set. At dusk she left a hammer-scarred shard on the throne and walked out. When Sera asked for a trial, the queen put her own name first on the list of defendants.'),
  'H18' => game.t(
    '대거울이 깨질 때 이리스의 그림자 하나가 유리 속에 남았다. 마지막 배가 떠나기 직전, 그 그림자가 아직 궁 안에 갇힌 사람들을 끌고 나왔다. 명부에 빈칸이 없어 스스로 맨 앞에 0번을 적었다.',
    'One of Iris’s shadows remained in the glass. Just before the last boat left, it led the people trapped in the palace to safety. The register was full, so the shadow wrote a zero above the first name.'),
  'H19' => game.t(
    '베라는 낯선 뿌리를 잘라 온 여왕이었다. 칼끝에 작은 뿌리 하나가 감겨 왔을 때, 오래전 잘라 낸 것들도 이렇게 손을 내밀었을지 모른다는 생각이 들었다. 베라는 칼을 땅에 묻고 그 위에 첫 묘목을 심었다.',
    'Vera had spent her reign cutting strange roots. When a tendril curled around her blade, she wondered how many others had reached out to her. She buried the knife and planted the first sapling over it.'),
  'H20' => game.t(
    '핀의 장부에는 헤어진 이들이 맡기고 간 주문이 남아 있다. 왼발 신발 한 짝, 단추 셋, 생일에 쓸 초. 핀은 장을 열 때마다 첫 손님이 오기 전에 그 물건들을 맨 앞줄에 진열한다.',
    'Finn’s ledger still holds orders from the missing. One left shoe, three buttons, a birthday candle. At every market Finn lays them out in the front row before the first customer arrives.'),
  'H21' => game.t(
    '레이는 온몸에 햇빛을 모아 돌진하는 근위병이었다. 갑옷에 내려앉은 제비가 발을 데자 창을 버렸다. 활을 잡은 뒤 처음 맞힌 표적은 들판을 태우던 집광판의 경첩이었다.',
    'Ray once charged in armor that gathered sunlight. A swallow burned its feet on the shoulder plate. Ray put down the lance, took up a bow and shot the hinge off a burning field mirror.'),
  'H22' => game.t(
    '케일은 물살에 휩쓸린 작은 심장을 겨눴다. 쏠 수 있는 건 단 한 발. 뿌리가 바위에 닿기 직전, 총알이 머리 위의 커다란 버섯 갓을 잘라 냈다. 아이는 그 배를 타고 섬까지 갔다.',
    'Kale sighted the little heart in the current. One shot. Just before it struck the rocks, the bullet clipped a great mushroom cap overhead. The child rode that boat all the way to the island.'),
  _ => '',
};

String _unitRole(GameData game, AllySpec unit) => switch (unit.spriteId) {
  'S01' => game.t(
    '소총으로 작은 적을 빠르게 끊어냅니다. 화염 방패병과 함께 강화됩니다.',
    'Picks off small enemies with rifle fire. Shares upgrades with Flame Guards.'),
  'S02' => game.t(
    '화염을 두 번 뿜어 작은 적을 제압합니다. 개척 사수와 소총 강화를 공유합니다.',
    'Two bursts of flame favor small enemies. Shares rifle upgrades with Frontier Scouts.'),
  'S03' => game.t(
    '짧은 거리에서 두 번 찔러 큰 적을 노립니다. 수정 사수와 함께 강화됩니다.',
    'Two close-range strikes favor large enemies. Shares upgrades with Crystal Archers.'),
  'S04' => game.t(
    '묵직한 수정 화살을 한 발씩 쏩니다. 대형 적을 상대할 때 특히 강합니다.',
    'Fires a single heavy crystal arrow. Excels against large targets.'),
  'S05' => game.t(
    '길목 가까이에서 빠른 발톱 공격을 퍼붓습니다. 적 크기에 따른 피해 감소가 없습니다.',
    'Fast claws are best beside the path. Enemy size never reduces their damage.'),
  'S06' => game.t(
    '가시 추적자보다 먼 거리에서 포자를 던집니다. 크기가 다른 적들이 섞여 나올 때 유용합니다.',
    'Throws spores beyond a Thorn Hunter’s reach. Good against waves of mixed sizes.'),
  'S07' => game.t(
    '긴 사거리와 짧은 공격 주기로 작은 적을 집중 공격합니다.',
    'Combines long reach with rapid fire to bring down small targets.'),
  'S08' => game.t(
    '한 발을 준비하는 시간이 긴 대신 먼 거리에서 장갑을 뚫는 강한 일격을 날립니다.',
    'Takes time to charge a heavy, long-range shot that ignores armor.'),
  'S09' => game.t(
    '넓은 범위를 순찰하며 두 발씩 쏩니다. 멀리 있는 작은 적을 상대하기 좋습니다.',
    'Fires in pairs across a wide area. Best against distant small targets.'),
  'S10' => game.t(
    '상공에서 한 번에 두 발을 쏴 큰 적을 공략합니다. 떨어진 두 길목이 모두 사거리에 들도록 배치해 보세요.',
    'Fires two shots at large targets from the air. Position it to cover two turns at once.'),
  'S11' => game.t(
    '고철 총으로 적의 크기에 관계없이 꾸준히 피해를 줍니다. 황야 폭격수와 함께 강화됩니다.',
    'Deals steady damage to enemies of every size. Shares upgrades with Wasteland Bombers.'),
  'S12' => game.t(
    '단검으로 방어력을 무시합니다. 사거리가 짧아 길목 가까이 두면 좋습니다.',
    'Daggers ignore armor. Place this short-range fighter beside the path.'),
  'S13' => game.t(
    '무거운 포탄으로 큰 적 한 기를 노립니다. 고철 총잡이와 화기 강화를 공유합니다.',
    'Fires a heavy shell at one large target. Shares firearm upgrades with Scrap Gunslingers.'),
  'S15' => game.t(
    '짧은 거리에서 발톱으로 적의 방어력을 무시합니다. 가시 추적자와 군락 발톱 강화를 공유합니다.',
    'Strikes at close range with armor-piercing claws. Shares Colony claw upgrades with the Thorn Hunter.'),
  'S14' => game.t(
    '상공에서 멀리 있는 길목까지 포격합니다. 모든 크기의 적에게 같은 배율로 피해를 줍니다.',
    'Bombards distant turns from the air. Deals normal damage to all enemy sizes.'),
  _ => '',
};

class _UnitStory {
  const _UnitStory(this.heroId, this.ko, this.en);
  final String heroId, ko, en;
}

const _unitStories = <String, _UnitStory>{
  'S01': _UnitStory('H01',
    '열두 사수 중 막내는 장갑이 얼어 손가락을 펼 수 없었다. 개머리판으로 문을 두 번 두드리자 틈새로 대장의 납작해진 철갑이 보였다. 막내는 그날 처음으로 대장보다 먼저 문을 밀었다.',
    'The youngest scout could not uncurl a frozen glove. Two knocks with a rifle stock revealed the captain’s crushed armor in the gap. For once the recruit pushed the gate open for the captain.'),
  'S02': _UnitStory('H09',
    '베르크의 열쇠를 받아 든 방패병들은 얼어붙은 자물쇠 앞에서 밤을 샜다. 교대할 때마다 불붙은 방패를 문에 기대 놓았다. 아침에는 열쇠가 아이 손으로도 부드럽게 돌아갔다.',
    'The guards spent the night beside the frozen lock with Berg’s key. Each watch propped a burning shield against the gate. By dawn even a child could turn the key.'),
  'S03': _UnitStory('H13',
    '세라가 거울을 깬 뒤에도 탑 위의 조각들은 빛을 쏟아 냈다. 돌격수들은 창을 거꾸로 세워 그 빛을 빈 우물로 돌렸다. 우물 안에는 지금도 한낮이 조금 남아 있다.',
    'Even after Sera broke the mirror, shards in the tower poured out light. The lancers inverted their spears to steer it into a dry well. A little noon still lingers at the bottom.'),
  'S04': _UnitStory('H21',
    '레이에게 배운 사수들은 화살촉 대신 갈고리를 달고 지붕마다 차양을 펼쳤다. 그늘이 골목 끝까지 이어지자 맨발의 아이들이 처음으로 집 밖에 나왔다.',
    'Ray’s archers traded arrowheads for hooks and strung awnings between roofs. Once shade reached the end of the street, barefoot children finally stepped outside.'),
  'S05': _UnitStory('H19',
    '베라의 칼이 묻힌 자리를 지키던 추적자들은 어린 뿌리가 자꾸 발목을 감자 가시를 하나씩 꺾어 냈다. 지금도 맏이의 다리 한쪽은 아이들이 오르내릴 만큼 매끈하다.',
    'Young roots kept winding around the hunters guarding Vera’s buried blade. The hunters snapped off their own thorns one by one. The eldest still has one leg smooth enough for children to climb.'),
  'S15': _UnitStory('H11',
    '키오가 강가의 매듭을 하나 풀자 흙 속에서 작은 앞발이 솟아올라 다시 묶었다. 잠복 사냥꾼은 무너진 굴마다 아이가 남긴 표식을 옮겨 심고 있었다. 키오는 한 걸음 물러서서 그 작은 길잡이가 앞장서기를 기다렸다.',
    'When Kio untied a knot on the riverbank, a tiny paw rose from the soil and tied it again. A Burrow Hunter was moving the child’s trail markers to the mouths of collapsed tunnels. Kio stepped aside and let the little guide lead.'),
  'S06': _UnitStory('H03',
    '모아가 바람에 놓아준 포자에서 누군가의 콧노래가 새어 나왔다. 투척수들은 빈 버섯 갓에 그 곡을 받아 담았다. 잠을 설친 아이에게 던져 주면 곡이 끝날 무렵엔 갓이 고요해졌다.',
    'Moa’s drifting spores carried a half-remembered tune. The slingers caught it in hollow mushroom caps and tossed them to restless children. By the last note all was quiet.'),
  'S07': _UnitStory('H16',
    '리벳은 종탑의 태엽으로 수호기를 움직이고 가슴에 물그릇을 달았다. 물결이 일면 그 자리에 멈춰 선다. 눈 속에 묻힌 사람을 처음 찾아낸 날, 수호기는 일곱 시간 동안 한 발짝도 떼지 않았다.',
    'Rivet gave the warden a clock spring and a bowl of water in its chest. A ripple stops it in its tracks. The first time it found someone under the snow, it stood still for seven hours.'),
  'S08': _UnitStory('H22',
    '케일이 쏘아 떨어뜨린 버섯 배를 뒤쫓아 강으로 내려갔다. 아이가 헤어질 때 날개 끝에 묶어 준 매듭 하나가 키오를 물목섬으로 이끌었다.',
    'The Moonwings followed the mushroom boat downriver after Kale’s shot. The little passenger tied a knot on a wingtip in farewell. That knot led Kio to the island.'),
  'S09': _UnitStory('H04',
    '바론의 정찰대는 빈집 지붕에 검댕으로 원을 그렸다. 다음 날 하늘에서 보니 원 하나에 꼬리가 달려 있었다. 꼬리가 가리킨 헛간에서 할머니 한 분과 염소 세 마리가 나왔다.',
    'The scouts marked empty roofs with soot circles. On the next flight one circle had grown a tail. It pointed to a barn with a grandmother and three goats inside.'),
  'S10': _UnitStory('H08',
    '아르카가 방패를 뒤집는 모습을 본 수정 날개들은 해를 등지고 모여들었다. 날개 하나가 비울 때마다 작은 빛줄기가 새어 나왔다. 아래에서 보면 새하얀 하늘에 별이 뜨는 것 같았다.',
    'The Crystal Wings saw Arka turn the shield and gathered with their backs to the sun. Each time one left, a pinprick of light slipped through. From below, stars seemed to rise in a white sky.'),
  'S11': _UnitStory('H05',
    '토토가 부러진 수레 축을 파내 총을 만들었다. 총잡이들은 새 장터에 도착하면 빈 탄피를 줄에 꿰어 처마에 매단다. 바람이 불면 옛 수리점의 문종과 똑같은 소리가 난다.',
    'Toto bored out a broken axle to make a gun. At every market the gunslingers string spent casings under the eaves. In the wind they sound exactly like the old workshop bell.'),
  'S12': _UnitStory('H07',
    '시프의 제자들은 균열을 건널 때 양손에 단검을 한 자루씩 든다. 한쪽은 길을 내고 다른 쪽은 돌아올 자리를 표시한다. 누군가를 업고 돌아온 날엔 꼭 한 자루가 빈다.',
    'Sif’s pupils carry two knives into a rift. One cuts a path, the other marks the way back. On days they carry someone home, they always return one knife short.'),
  'S13': _UnitStory('H12',
    '노바가 열어 둔 틈에 마지막 수레가 끼었다. 폭격수는 바퀴 밑의 돌만 쏘아 냈다. 그 뒤로 포대의 입단 시험은 한결같다. 달걀을 깨지 않고 그 밑의 소금 덩이를 맞히는 일이다.',
    'The last wagon jammed in Nova’s rift. A bomber shot out just the stone under its wheel. The entrance exam has been the same ever since. Hit a lump of salt without cracking the egg on top.'),
  'S14': _UnitStory('H20',
    '핀은 네 수레의 덮개를 이어 비행선을 띄웠다. 물목섬 상공에서 빵 굽는 냄새가 나자 선원들은 닻 대신 빈 바구니를 내렸다. 바구니가 올라왔을 때, 손잡이에는 한 손으로 묶은 매듭이 있었다.',
    'Finn stitched four wagon covers into a balloon. Smelling bread over the island, the crew lowered an empty basket instead of an anchor. When it came back, there was a one-handed knot on the handle.'),
};
