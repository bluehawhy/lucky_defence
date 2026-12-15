part of 'main.dart';

class _EmailSession {
  _EmailSession(this.game);
  final GameData game;
  static const storage = FlutterSecureStorage();
  static const key = 'lucky_defence.session.v1';
  static const api = String.fromEnvironment('PUBLIC_API_URL',
      defaultValue: 'https://api.bluewaikiki.top/lucky_defence');
  String? _device, email;
  int? id;
  Timer? _sessionTimer;
  Future<bool>? _statusCheck;
  Future<void>? _clearing;
  bool _foreground = true, _deleting = false;

  void setForeground(bool active) {
    _foreground = active;
    _scheduleSessionCheck();
    if (active && linked) unawaited(_pollSession());
  }

  void _scheduleSessionCheck() {
    _sessionTimer?.cancel();
    if (_foreground && linked && !game.disposed && !_deleting) {
      _sessionTimer = Timer.periodic(const Duration(seconds: 30), (_) => unawaited(_pollSession()));
    }
  }

  Future<void> _pollSession() async {
    if (!_foreground || !linked || _deleting || game.disposed) return;
    try { await check(); } catch (_) {
      // Only an authoritative invalid session clears the account.
      // Transient connectivity failures do not sign a player out.
    }
  }

  void dispose() => _sessionTimer?.cancel();

  bool get linked => id != null;
  bool get pending => _device != null && !linked;
  String t(String ko, String en) => game.t(ko, en);

  Future<Map<String, dynamic>> _post(String path,
      [Map<String, Object> body = const {}]) async {
    final root = api.replaceFirst(RegExp(r'/+$'), '');
    final token = _device;
    final response = await http.post(Uri.parse('$root/auth/$path'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    ).timeout(Duration(seconds: path == 'email-link' ? 20 : 7));
    if (token != _device) throw t('인증 상태가 변경됐어요.', 'Session changed.');
    if (response.statusCode == 401) {
      await _clear(revoked: true);
      throw t('인증이 만료됐어요. 다시 연동해 주세요.', 'Session expired. Link your email again.');
    }
    if (response.statusCode == 429) {
      throw t('요청이 많아요. 잠시 후 다시 보내 주세요.', 'Please wait before requesting another link.');
    }
    if (response.statusCode == 422) {
      if (path == 'profile') {
        throw t('닉네임과 전투 기록을 확인해 주세요.', 'Check your nickname and record.');
      }
      throw t('이메일 주소를 확인해 주세요.', 'Check your email address.');
    }
    if (response.statusCode != 200) {
      throw t('인증 서버에 연결할 수 없어요. 다시 시도해 주세요.', 'Login unavailable. Please retry.');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<void> restore() async {
    try {
      final saved = await storage.read(key: key);
      if (saved != null) {
        _device = jsonDecode(saved)['device'] as String;
        await check();
      }
    } catch (_) {
      // A network failure must not unlock features or erase a saved token.
    } finally {
      game._applyProfile();
    }
  }

  Future<void> send(String address) async {
    await _clearing;
    if (_device != null || _deleting || game.disposed) return;
    final data = await _post('email-link', {'email': address.trim()});
    final token = data['device'] as String;
    await storage.write(key: key, value: jsonEncode({'device': token}));
    _device = token;
  }

  Future<bool> check() {
    final running = _statusCheck;
    if (running != null) return running;
    final request = _check().whenComplete(() => _statusCheck = null);
    return _statusCheck = request;
  }

  Future<bool> _check() async {
    if (_device == null || game.disposed) return false;
    final data = await _post('status');
    if (data['verified'] != true) {
      if (linked) {
        await _clear(revoked: true);
      }
      return false;
    }
    final userId = data['id'] as int;
    final address = data['email'] as String;
    if (game.disposed) return false;
    if (id != userId) {
      id = userId;
      email = address;
      game._applyProfile();
      _scheduleSessionCheck();
    }
    return true;
  }

  Future<void> _clear({bool revoked = false}) {
    final current = _clearing;
    if (current != null) return current;
    final wasLinked = linked;
    _device = email = null;
    id = null;
    _sessionTimer?.cancel();
    if (revoked && wasLinked) {
      game._invalidateAccount();
    } else {
      game._applyProfile();
    }
    final request = storage.delete(key: key).whenComplete(() => _clearing = null);
    return _clearing = request;
  }

  Future<void> logout() async {
    await _post('logout');
    await _clear();
  }

  Future<void> deleteAccount() async {
    final account = id;
    final token = _device;
    if (account == null || !linked || _deleting) throw StateError('Account is not linked');
    _deleting = true;
    _sessionTimer?.cancel();
    try {
      // Drain existing requests before deletion; never delete a newly linked account.
      await _statusCheck;
      await game._profileQueue;
      if (id != account || token != _device) throw StateError('Account changed');
      final result = await _post('delete-account', {'confirm': true});
      if (result['deleted'] != true) throw StateError('Account deletion failed');
      await _clear(revoked: true);
      final p = game.prefs;
      if (p != null) {
        for (final key in p.getKeys().where((k) => k.startsWith('ld.$account.')).toList()) {
          await p.remove(key);
        }
        if (p.getInt('ld.owner') == account) {
          for (final key in ['ld.owner', 'wave', 'seconds', 'experience', 'lastGold', 'energy', 'energyUpdatedAt']) {
            await p.remove(key);
          }
        }
      }
    } finally {
      _deleting = false;
      _scheduleSessionCheck();
    }
  }

  Future<bool> requireLink(BuildContext context) async {
    if (_device != null) {
      try {
        if (await check()) return true;
      } catch (_) {
        if (linked) {
          if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
            await popup(context, t('이메일 연동', 'Link email'), Text(t(
              '인증 상태를 확인할 수 없어요. 잠시 후 다시 시도해 주세요.',
              'Unable to verify your session. Please try again.')));
          }
          return false;
        }
      }
    }
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    final proceed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel,
      title: Text(t('이메일 연동', 'Link email'), style: const TextStyle(color: amber)),
      content: Text(t('이메일을 연동해야 합니다.', 'Link your email to use this feature.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('취소', 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('확인', 'OK'))),
      ],
    ));
    if (proceed != true || !context.mounted) return false;
    return link(context);
  }

  Future<bool> link(BuildContext context) async {
    if (!linked) {
      await popup(context, t('이메일 연동', 'Link email'), _EmailForm(game, dialog: true));
    }
    return linked;
  }

  Future<void> manage(BuildContext context) async {
    game.tap();
    if (!linked) {
      if (await link(context) && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          game._battleOwner == null
              ? t('이메일 연동이 완료됐어요.', 'Email linked.')
              : t('연동 완료! 메인으로 돌아가면 계정 기록이 적용돼요.', 'Linked! Account progress applies in the lobby.'))));
      }
      return;
    }
    final account = id;
    final choice = await showDialog<String>(context: context, builder: (ctx) => ListenableBuilder(
      listenable: game,
      builder: (_, __) => AlertDialog(
        backgroundColor: panel,
        title: Text(t('연동된 이메일', 'Linked email')),
        content: Text(email ?? t('게스트 상태입니다.', 'You are a guest.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('닫기', 'Close'))),
          if (linked && id == account)
            TextButton(onPressed: () => Navigator.pop(ctx, 'logout'), child: Text(t('로그아웃', 'Sign out'))),
        ],
      ),
    ));
    if (!context.mounted || !linked || id != account) return;
    if (choice != 'logout') return;
    try {
      await logout();
    } catch (_) {
      if (context.mounted && linked) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          t('로그아웃에 실패했어요. 다시 시도해 주세요.', 'Could not sign out. Try again.'))));
      }
    }
  }
}

class _EmailForm extends StatefulWidget {
  const _EmailForm(this.game, {this.dialog = false});
  final GameData game;
  final bool dialog;

  @override
  State<_EmailForm> createState() => _EmailFormState();
}

class _EmailFormState extends State<_EmailForm> with WidgetsBindingObserver {
  _EmailSession get session => widget.game.session;
  final input = TextEditingController();
  Timer? timer;
  String? error;
  bool busy = false, active = true;
  String t(String ko, String en) => widget.game.t(ko, en);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (session.pending) run(session.check);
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
    if (active && session.pending) run(session.check);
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
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (session.linked && widget.dialog && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    } else if (active && session.pending) {
      timer = Timer(Duration(seconds: error == null ? 5 : 15), () => run(session.check));
    }
  }

  void send() {
    FocusScope.of(context).unfocus();
    run(() => session.send(input.text));
  }

  @override
  Widget build(BuildContext context) {
    final pending = session.pending;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (pending) ...[
        const Icon(Icons.mark_email_unread_outlined, color: cyan, size: 42),
        const SizedBox(height: 10),
        Text(t('받은 메일에서 15분 안에 인증 버튼을 눌러 주세요.\n이 화면으로 돌아오면 연동이 완료돼요.',
          'Tap the link in your email within 15 minutes, then return here to finish linking.'),
          textAlign: TextAlign.center),
      ] else ...[
        Text(t('이메일을 연동하면 닉네임을 바꾸고 랭크 메뉴를 열 수 있어요.',
          'Link your email to change your nickname and access Rank.'), textAlign: TextAlign.center),
        const SizedBox(height: 14),
        TextField(controller: input, enabled: !busy,
          decoration: InputDecoration(hintText: 'name@example.com',
            prefixIcon: const Icon(Icons.mail_outline), filled: true,
            border: const OutlineInputBorder(), labelText: t('이메일', 'Email')),
          keyboardType: TextInputType.emailAddress, autocorrect: false,
          autofillHints: const [AutofillHints.email], onSubmitted: (_) => send()),
      ],
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
        child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: red))),
      const SizedBox(height: 12),
      SizedBox(height: 48, width: double.infinity,
        child: busy ? const Center(child: CircularProgressIndicator(color: amber))
          : button(pending ? t('인증 상태 확인', 'Check verification') : t('인증 링크 받기', 'Send link'),
              pending ? () => run(session.check) : send, gold: true)),
      if (pending) TextButton(onPressed: busy ? null : () => run(session.logout),
        child: Text(t('취소하고 다시 요청', 'Cancel and start over'))),
    ]);
  }
}

const _deleteAccountUrl = 'https://app.bluewaikiki.top/lucky_defence/delete-account.html';

Future<void> _openAccountDeletion(BuildContext context, GameData game) async {
  final t = game.t;
  if (game._battleOwner != null) {
    await popup(context, t('계정 삭제', 'Delete account'),
        Text(t('전투를 종료하고 메인 화면의 설정에서 다시 시도해 주세요.',
            'Finish your battle and return to Settings from the lobby.')));
    return;
  }
  final session = game.session;
  if (session._deleting) return;
  game.tap();
  final account = session.id;
  final token = session._device;
  final email = session.email;
  final linked = session.linked;
  final action = linked ? t('삭제', 'Delete') : t('이메일 인증', 'Verify email');
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 410),
        child: frame(SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            characterTile(game.character('H08'), side: 64),
            const SizedBox(height: 8),
            label(t('계정 삭제하겠습니까?', 'Delete your account?'), 25, amber),
            if (linked && email != null)
              Padding(padding: const EdgeInsets.only(top: 10), child: Text(email,
                textAlign: TextAlign.center, style: const TextStyle(color: cyan, fontSize: 17))),
            const SizedBox(height: 12),
            Text(linked
              ? t('연동 이메일, 닉네임, 행동력, 최고 기록과 이 기기의 연동 계정 기록이 삭제됩니다. 모든 기기에서 로그아웃되며 삭제한 기록은 복구할 수 없습니다.',
                  'Your email, nickname, energy, best run and linked progress on this device will be permanently deleted. You will be signed out on all devices.')
              : t('현재 게스트로 이용 중입니다. 연동한 계정을 삭제하려면 웹에서 이메일 인증을 먼저 진행해 주세요. 게스트 기록은 유지됩니다.',
                  'You are playing as a guest. Verify your linked email on the web before deleting your account. Your guest progress will be kept.'),
              textAlign: TextAlign.center, style: const TextStyle(color: cream, fontSize: 17, height: 1.4)),
            const SizedBox(height: 20),
            SizedBox(height: 52, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: button(t('취소', 'Cancel'), () => Navigator.pop(ctx, false))),
              const SizedBox(width: 10),
              Expanded(child: press(action, () => Navigator.pop(ctx, true),
                frame(Center(child: label(action, 19, linked ? cream : cyan)),
                  fill: linked ? const Color(0xff872e45) : panel, trim: linked ? red : cyan))),
            ])),
          ]),
        )),
      ),
    ),
  );
  if (confirmed != true || !context.mounted || session.id != account ||
      session._device != token || game._battleOwner != null) return;
  if (!linked) {
    try {
      if (await launchUrl(Uri.parse(_deleteAccountUrl), mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (context.mounted) {
      await popup(context, t('계정 삭제', 'Delete account'), const SelectableText(_deleteAccountUrl));
    }
    return;
  }
  try {
    await game.session.deleteAccount();
    if (context.mounted) await popup(context, t('계정 삭제', 'Delete account'),
        Text(t('계정이 삭제되었습니다.', 'Your account has been deleted.')));
  } catch (_) {
    if (context.mounted) await popup(context, t('계정 삭제', 'Delete account'),
        Text(t('삭제 결과를 확인하지 못했습니다. 다시 로그인하거나 웹 삭제 페이지에서 상태를 확인해 주세요.',
            'Could not confirm deletion. Check your account or use the web deletion page.')));
  }
}
