part of 'main.dart';

Future<void> _showPrivacy(BuildContext context, GameData game) {
  final policy = rootBundle.loadString('web/privacy.json')
      .then((text) => jsonDecode(text) as Map<String, dynamic>);
  final t = game.t;
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 720),
        child: frame(Column(children: [
          CustomPaint(painter: _StarField(), child: Row(children: [
            const SizedBox(width: 10),
            characterTile(game.character('H08'), side: 60),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              label(t('운명 방어대', 'Lucky Defense'), 14, cyan),
              const SizedBox(height: 4),
              label(t('개인정보 처리방침', 'Privacy Policy'), 23, amber),
            ])),
            CloseButton(color: cream, onPressed: () => Navigator.pop(ctx)),
          ])),
          const Divider(height: 1, color: steelLine),
          Expanded(child: FutureBuilder<Map<String, dynamic>>(
            future: policy,
            builder: (_, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text(t('처리방침을 불러오지 못했습니다.',
                    'Could not load the privacy policy.')));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator(color: amber));
              }
              final data = snapshot.data!;
              final copy = data[game.english ? 'en' : 'ko'] as Map<String, dynamic>;
              final sections = (copy['sections'] as List).cast<Map<String, dynamic>>();
              final email = data['contact'] as String;
              return Scrollbar(child: SingleChildScrollView(
                primary: true,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text("${t('최종 수정', 'Updated')}  ${data['updated']}",
                    style: const TextStyle(fontSize: 14, color: Color(0xffc2b5de))),
                  const SizedBox(height: 10),
                  frame(Text(copy['summary'] as String,
                    style: const TextStyle(fontSize: 16, height: 1.4, color: cream)),
                    fill: bg, trim: cyan, pad: 14),
                  for (var i = 0; i < sections.length; i++) ...[
                    const SizedBox(height: 20),
                    Row(children: [
                      label((i + 1).toString().padLeft(2, '0'), 16, cyan),
                      const SizedBox(width: 8),
                      Expanded(child: Text(sections[i]['title'] as String,
                        style: const TextStyle(fontSize: 19, color: amber))),
                    ]),
                    const SizedBox(height: 8),
                    Text(sections[i]['body'] as String,
                      style: const TextStyle(fontSize: 16, height: 1.5, color: cream)),
                  ],
                  const SizedBox(height: 16),
                  _PrivacyContact(game, copy['contactTitle'] as String, email),
                ]),
              ));
            },
          )),
          const Divider(height: 12, color: steelLine),
          SizedBox(height: 48, width: double.infinity,
            child: button(t('닫기', 'Close'), () => Navigator.pop(ctx), gold: true)),
        ])),
      ),
    ),
  );
}

class _PrivacyContact extends StatefulWidget {
  const _PrivacyContact(this.game, this.title, this.email);
  final GameData game;
  final String title, email;
  @override
  State<_PrivacyContact> createState() => _PrivacyContactState();
}

class _PrivacyContactState extends State<_PrivacyContact> {
  bool copied = false;
  @override
  Widget build(BuildContext context) {
    final t = widget.game.t;
    return frame(Column(children: [
      label(widget.title, 16, amber),
      SelectableText(widget.email, style: const TextStyle(color: cream, fontSize: 17)),
      TextButton.icon(
        onPressed: () async {
          try {
            await Clipboard.setData(ClipboardData(text: widget.email));
            if (mounted) setState(() => copied = true);
          } on PlatformException {
            // The selectable address remains available if clipboard access is blocked.
            if (mounted) setState(() => copied = false);
          }
        },
        icon: Icon(copied ? Icons.check : Icons.copy, size: 17, color: cyan),
        label: Text(copied ? t('복사 완료', 'Copied') : t('이메일 복사', 'Copy email'),
          style: const TextStyle(color: cyan)),
      ),
    ]), fill: bg, trim: steelLine, pad: 12);
  }
}
