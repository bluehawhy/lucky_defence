part of 'main.dart';

class _LoginGate extends StatefulWidget {
  const _LoginGate(this.game, this.background, this.lobby);
  final GameData game;
  final Widget Function(double, double) background;
  final Widget Function(double, double, VoidCallback) lobby;

  @override
  State<_LoginGate> createState() => _LoginState();
}

class _LoginState extends State<_LoginGate> with WidgetsBindingObserver {
  static const storage = FlutterSecureStorage();
  static const key = 'lucky_defence.session.v1';
  static const api = String.fromEnvironment('PUBLIC_API_URL',
      defaultValue: 'https://api.bluewaikiki.top/lucky_defence');
  final input = TextEditingController();
  Timer? timer;
  String? device, code, account, error;
  bool busy = false, active = true, restoring = true;
  String t(String ko, String en) => widget.game.t(ko, en);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    run(restore);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    timer?.cancel();
    if (active && device != null && account == null) run(check);
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy || !mounted) return;
    timer?.cancel();
    setState(() { busy = true; error = null; });
    try {
      await action();
    } on String catch (message) {
      error = message;
    } catch (_) {
      error = t('연결과 기기 저장 권한을 확인해 주세요.', 'Check network and storage access.');
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (active && device != null && account == null && !restoring) {
          timer = Timer(Duration(seconds: error == null ? 5 : 15), () => run(check));
        }
      }
    }
  }

  Future<Map<String, dynamic>> post(String path, [String? email]) async {
    final root = api.replaceFirst(RegExp(r'/+$'), '');
    final response = await http.post(Uri.parse('$root/auth/$path'),
      headers: {
        'Content-Type': 'application/json',
        if (device != null) 'Authorization': 'Bearer $device',
      },
      body: jsonEncode({if (email != null) 'email': email}),
    ).timeout(const Duration(seconds: 20));
    if (response.statusCode == 401) {
      await clear();
      throw t('인증이 만료됐어요. 다시 로그인해 주세요.', 'Session expired. Sign in again.');
    }
    if (response.statusCode == 429) {
      throw t('요청이 많아요. 잠시 후 다시 보내 주세요.', 'Please wait before requesting another link.');
    }
    if (response.statusCode == 422) {
      throw t('이메일 주소를 확인해 주세요.', 'Check your email address.');
    }
    if (response.statusCode != 200) {
      throw t('인증 서버에 연결할 수 없어요. 다시 시도해 주세요.', 'Login unavailable. Please retry.');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<void> restore() async {
    final saved = await storage.read(key: key);
    if (saved != null) {
      final data = jsonDecode(saved);
      device = data['device'] as String;
      code = data['code'] as String?;
    }
    restoring = false;
    if (device != null) await check();
  }

  Future<void> send() async {
    FocusScope.of(context).unfocus();
    final data = await post('email-link', input.text.trim());
    await storage.write(key: key, value: jsonEncode(data));
    device = data['device'] as String;
    code = data['code'] as String;
  }

  Future<void> check() async {
    final data = await post('status');
    if (!mounted || data['verified'] != true) return;
    if (code != null) {
      await storage.write(key: key, value: jsonEncode({'device': device}));
      code = null;
    }
    await widget.game.selectProfile(data['id'] as int);
    account = data['email'] as String;
  }

  Future<void> clear() async {
    await storage.delete(key: key);
    device = code = account = null;
    if (mounted) input.clear();
  }

  Future<void> logout() async {
    await post('logout');
    await clear();
  }

  Future<void> showAccount() async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel,
      title: Text(t('내 계정', 'Account')),
      content: Text(account!),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('닫기', 'Close'))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('로그아웃', 'Sign out'))),
      ],
    ));
    if (yes == true && mounted) {
      await run(logout);
      if (mounted && error != null && account != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error!)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (account != null) return Portrait((w,h) => widget.lobby(w,h,showAccount));
    final pending = code != null;
    final waiting = restoring || device != null;
    return Portrait((w,h) => Stack(fit: StackFit.expand, children: [
      widget.background(w,h),
      Positioned(left:w*.055, right:w*.055, bottom:h*.045,
        child: frame(Column(mainAxisSize: MainAxisSize.min, children: [
          label(pending ? t('✦  이메일 인증  ✦', 'Verify your email')
              : t('이메일 로그인', 'Email sign in'), 24, amber),
          const SizedBox(height: 12),
          if (pending) ...[
            Text(t('운빨디펜스 메일에서 ‘인증 화면 열기’를 누르고 15분 안에 아래 숫자를 입력하세요.',
                'Open the link in your email and enter this number within 15 minutes.'),
                textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final digit in code!.split(''))
                Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SizedBox(width: 40, height: 50,
                    child: frame(Center(child: label(digit, 32, cyan)),
                      fill: bg, trim: steelLine, pad: 4))),
            ]),
            const SizedBox(height: 8),
            label(t('인증 후 이 화면으로 돌아오면 자동으로 로그인돼요.',
              'Return here after verification to sign in.'), 14),
          ] else if (!waiting)
            TextField(controller: input, enabled: !busy,
              decoration: InputDecoration(hintText: 'name@example.com',
                prefixIcon: const Icon(Icons.mail_outline), filled: true,
                border: const OutlineInputBorder(), labelText: t('이메일', 'Email')),
              keyboardType: TextInputType.emailAddress, autocorrect: false,
              autofillHints: const [AutofillHints.email], onSubmitted: (_) => run(send)),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
            child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: red))),
          const SizedBox(height: 10),
          SizedBox(height: 46, width: double.infinity,
            child: busy && !pending ? const Center(child: CircularProgressIndicator(color: amber))
              : button(waiting ? t('인증 상태 확인', 'Check login') : t('인증 링크 받기', 'Send sign-in link'),
                  () => run(restoring ? restore : waiting ? check : send), gold: true)),
          if (device != null) TextButton(onPressed: busy ? null : () => run(logout),
            child: Text(t('취소하고 다시 요청', 'Cancel and start over'))),
        ]), pad: 16)),
    ]));
  }
}
