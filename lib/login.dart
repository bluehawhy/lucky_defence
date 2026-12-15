part of 'main.dart';

class _EmailSession {
  _EmailSession(this.game) : _deletionOnly = false;
  // Verification for deletion must never sign in, save a token or sync guest progress.
  _EmailSession.forDeletion(this.game) : _deletionOnly = true;
  final GameData game;
  final bool _deletionOnly;
  bool _closed = false;
  static const storage = FlutterSecureStorage();
  static const key = 'lucky_defence.session.v1';
  static const api = String.fromEnvironment('PUBLIC_API_URL',
      defaultValue: 'https://api.bluewaikiki.top/lucky_defence');
  String? _device, email;
  int? id;
  bool review = false;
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
    if (!_deletionOnly && _foreground && linked && !game.disposed && !_deleting) {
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

  void dispose() {
    _closed = true;
    _sessionTimer?.cancel();
    if (_deletionOnly && _device != null) unawaited(_discardVerification());
  }

  Future<void> _discardVerification() async {
    try {
      await _post('logout');
    } catch (_) {
      // The server expires unused sessions even when offline.
    } finally {
      _device = email = null;
      id = null;
    }
  }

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
    if (path == 'review-login' && (response.statusCode == 403 || response.statusCode == 422)) {
      throw t('심사 코드를 확인해 주세요.', 'Check your review access code.');
    }
    if (path == 'review-login' && response.statusCode == 404) {
      throw t('심사 모드가 꺼져 있어요.', 'Review access is disabled.');
    }
    if (response.statusCode == 401) {
      await _clear(revoked: true);
      throw t('인증이 만료됐어요. 다시 인증해 주세요.', 'Session expired. Verify your email again.');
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
    if (_device != null || _deleting || game.disposed || _closed) return;
    final data = await _post('email-link', {'email': address.trim()});
    final token = data['device'] as String;
    if (!_deletionOnly) {
      await storage.write(key: key, value: jsonEncode({'device': token}));
    }
    _device = token;
    // The player may have closed the modal while the mail was being sent.
    if (_deletionOnly && _closed) unawaited(_discardVerification());
  }

  Future<void> signInForReview(String code) async {
    await _clearing;
    if (_device != null || _deletionOnly || _deleting || game.disposed || _closed) return;
    final data = await _post('review-login', {'code': code.trim()});
    final token = data['device'] as String;
    await storage.write(key: key, value: jsonEncode({'device': token}));
    _device = token;
    if (game.disposed || _closed) return;
    id = data['id'] as int;
    email = data['email'] as String;
    review = true;
    game._applyProfile();
    _scheduleSessionCheck();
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
    if (game.disposed || _closed) return false;
    if (id != userId) {
      review = data['review'] == true;
      id = userId;
      email = address;
      if (!_deletionOnly) {
        game._applyProfile();
        _scheduleSessionCheck();
      }
    }
    return true;
  }

  Future<void> _clear({bool revoked = false}) {
    final current = _clearing;
    if (current != null) return current;
    final wasLinked = linked;
    review = false;
    _device = email = null;
    id = null;
    _sessionTimer?.cancel();
    if (_deletionOnly) return Future<void>.value();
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
  const _EmailForm(this.game, {this.dialog = false, this.deletion});
  final GameData game;
  final bool dialog;
  final _EmailSession? deletion;

  @override
  State<_EmailForm> createState() => _EmailFormState();
}

class _EmailFormState extends State<_EmailForm> with WidgetsBindingObserver {
  _EmailSession get session => widget.deletion ?? widget.game.session;
  final input = TextEditingController();
  Timer? timer;
  String? error;
  bool busy = false, active = true, reviewing = false;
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
    if (session.linked && ModalRoute.of(context)?.isCurrent == true) {
      if (widget.deletion != null) {
        Navigator.pop(context, true);
      } else if (widget.dialog) {
        Navigator.pop(context);
      }
    } else if (active && session.pending) {
      timer = Timer(Duration(seconds: error == null ? 5 : 15), () => run(session.check));
    }
  }

  void send() {
    if (widget.deletion != null && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(input.text.trim())) {
      setState(() => error = t('이메일 주소를 확인해 주세요.', 'Check your email address.'));
      return;
    }
    FocusScope.of(context).unfocus();
    run(() => reviewing ? session.signInForReview(input.text) : session.send(input.text));
  }

  @override
  Widget build(BuildContext context) {
    final pending = session.pending;
    final deleting = widget.deletion != null;
    // Verification can finish underneath the in-app privacy dialog.
    if (deleting && session.linked) {
      return SizedBox(height: 48, width: double.infinity,
        child: button(t('인증 완료 · 계정 확인', 'Review verified account'),
          () => Navigator.pop(context, true), gold: true));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (pending) ...[
        const Icon(Icons.mark_email_unread_outlined, color: cyan, size: 42),
        const SizedBox(height: 10),
        Text(deleting
          ? t('15분 안에 메일의 인증 링크를 누르고 이 화면으로 돌아오세요. 삭제할 계정을 한 번 더 확인합니다.',
              'Open the email link within 15 minutes, then return here to review the account before deletion.')
          : t('받은 메일에서 15분 안에 인증 버튼을 눌러 주세요.\n이 화면으로 돌아오면 연동이 완료돼요.',
              'Tap the link in your email within 15 minutes, then return here to finish linking.'),
          textAlign: TextAlign.center),
      ] else if (deleting) ...[
        Text(t('게임에 연동한 이메일로 본인 확인을 해 주세요. 인증 후 삭제할 계정을 확인할 수 있습니다.',
            'Verify your linked email to review the account before deleting it.'),
          style: const TextStyle(color: cream, fontSize: 17, height: 1.4)),
        const SizedBox(height: 16),
        Align(alignment: Alignment.centerLeft, child: label(t('연동 이메일', 'Linked email'), 19, cyan)),
        const SizedBox(height: 6),
        TextField(
          controller: input, enabled: !busy, keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email], autocorrect: false,
          textInputAction: TextInputAction.send, onSubmitted: (_) => send(),
          onChanged: (_) {
            if (error != null) setState(() => error = null);
          },
          style: const TextStyle(color: cream, fontSize: 18),
          decoration: const InputDecoration(
            hintText: 'name@example.com', fillColor: bg, filled: true,
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: Color(0xffad8eab), width: 2)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: cyan, width: 2)),
          ),
        ),
      ] else if (reviewing) ...[
        Text(t('심사용 프로필은 일반 계정과 분리됩니다.',
          'The review profile is separate from regular accounts.'), textAlign: TextAlign.center),
        const SizedBox(height: 14),
        TextField(controller: input, enabled: !busy, obscureText: true,
          enableSuggestions: false, autocorrect: false,
          decoration: InputDecoration(labelText: t('심사 코드', 'Review access code'),
            border: const OutlineInputBorder()),
          textInputAction: TextInputAction.go, onSubmitted: (_) => send()),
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
          : button(pending ? t('인증 상태 확인', 'Check verification')
              : deleting ? t('인증 메일 보내기', 'Send verification email') : reviewing ? t('심사 로그인', 'Sign in for review') : t('인증 링크 받기', 'Send link'),
              pending ? () => run(session.check) : send, gold: true)),
      if (!deleting && !pending) TextButton(
        onPressed: busy ? null : () => setState(() {
          input.clear();
          error = null;
          reviewing = !reviewing;
        }),
        child: Text(reviewing ? t('이메일 연동으로 돌아가기', 'Back to email linking')
          : t('심사용 로그인', 'Google Play review access'))),
      if (pending) TextButton(onPressed: busy ? null : () => run(session.logout),
        child: Text(t('취소하고 다시 요청', 'Cancel and start over'))),
    ]);
  }
}

class _DeletionEmailDialog extends StatelessWidget {
  const _DeletionEmailDialog(this.session);
  final _EmailSession session;

  @override
  Widget build(BuildContext context) {
    final game = session.game;
    final t = game.t;
    final compact = MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.sizeOf(context).height < 520;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 464),
        child: frame(Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const SizedBox(width: 14),
            Expanded(child: Align(alignment: Alignment.centerLeft,
              child: label(t('운명방어대', 'Lucky Defense'), 19, amber))),
            CloseButton(color: cream, onPressed: () => Navigator.pop(context, false)),
          ]),
          Flexible(child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(alignment: Alignment.bottomCenter, children: [
                if (!compact) Padding(padding: const EdgeInsets.only(bottom: 22),
                  child: AspectRatio(aspectRatio: 501 / 222,
                    child: tile(game.atlas, const Rect.fromLTWH(518,1194,501,222),
                      fit: BoxFit.fill, quality: FilterQuality.none))),
                frame(Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: label(t('✦  계정 삭제  ✦', '✦  Delete account  ✦'), 24, amber))),
              ]),
              Padding(padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                child: _EmailForm(game, deletion: session)),
              const Divider(height: 1, color: steelLine),
              ExpansionTile(
                iconColor: amber, collapsedIconColor: amber,
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                title: Text(t('삭제되는 데이터', 'What gets deleted'),
                  style: const TextStyle(fontSize: 18, color: amber)),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                children: [
                  Text(t('이메일, 계정 번호, 닉네임, 행동력과 회복 시각, 최고 기록, 랭킹과 로그인 세션이 삭제됩니다. 게스트 기록과 설정은 유지됩니다.',
                      'Your email, account ID, nickname, energy, recovery time, best run, ranking and sessions will be deleted. Guest progress and settings are kept.'),
                    style: const TextStyle(color: cream, fontSize: 16, height: 1.4)),
                  TextButton(onPressed: () => _showPrivacy(context, game),
                    child: Text(t('개인정보 처리방침', 'Privacy policy'), style: const TextStyle(color: cyan))),
                ],
              ),
            ]),
          )),
        ]), pad: 8),
      ),
    );
  }
}

Future<void> _openAccountDeletion(BuildContext context, GameData game) async {
  final t = game.t;
  if (game._battleOwner != null) {
    await popup(context, t('계정 삭제', 'Delete account'),
        Text(t('전투를 종료하고 메인 화면의 설정에서 다시 시도해 주세요.',
            'Finish your battle and return to Settings from the lobby.')));
    return;
  }
  if (game.session._deleting) return;
  game.tap();
  final session = game.session.linked ? game.session : _EmailSession.forDeletion(game);
  try {
    if (session._deletionOnly) {
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DeletionEmailDialog(session),
      );
      if (verified != true || !context.mounted || game.session.linked) return;
    }
    if (!session.linked || game._battleOwner != null || game.disposed) return;
    await _confirmAccountDeletion(context, session);
  } finally {
    if (session._deletionOnly) session.dispose();
  }
}

Future<void> _confirmAccountDeletion(BuildContext context, _EmailSession session) async {
  final game = session.game;
  final t = game.t;
  final account = session.id;
  final token = session._device;
  final email = session.email;
  if (account == null || token == null || email == null) return;
  final action = t('삭제', 'Delete');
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
            Padding(padding: const EdgeInsets.only(top: 10), child: Text(email,
              textAlign: TextAlign.center, style: const TextStyle(color: cyan, fontSize: 17))),
            const SizedBox(height: 12),
            Text(t('연동 이메일, 닉네임, 행동력, 최고 기록과 이 기기의 연동 계정 기록이 삭제됩니다. 모든 기기에서 로그아웃되며 삭제한 기록은 복구할 수 없습니다.',
                  'Your email, nickname, energy, best run and linked progress on this device will be permanently deleted. You will be signed out on all devices.'),
              textAlign: TextAlign.center, style: const TextStyle(color: cream, fontSize: 17, height: 1.4)),
            const SizedBox(height: 20),
            SizedBox(height: 52, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: button(t('취소', 'Cancel'), () => Navigator.pop(ctx, false))),
              const SizedBox(width: 10),
              Expanded(child: press(action, () => Navigator.pop(ctx, true),
                frame(Center(child: label(action, 19)),
                  fill: const Color(0xff872e45), trim: red))),
            ])),
          ]),
        )),
      ),
    ),
  );
  if (confirmed != true || !context.mounted || session.id != account ||
      session._device != token || game._battleOwner != null || game.disposed ||
      (session._deletionOnly && game.session.linked)) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _DeletionResult(session),
  );
}

class _DeletionResult extends StatefulWidget {
  const _DeletionResult(this.session);
  final _EmailSession session;
  @override
  State<_DeletionResult> createState() => _DeletionResultState();
}

class _DeletionResultState extends State<_DeletionResult> {
  late final Future<void> deletion = widget.session.deleteAccount();

  @override
  Widget build(BuildContext context) {
    final t = widget.session.t;
    return FutureBuilder<void>(
      future: deletion,
      builder: (context, snapshot) {
        final done = snapshot.connectionState == ConnectionState.done;
        return PopScope(
          canPop: done,
          child: Dialog(
            backgroundColor: Colors.transparent,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380),
              child: frame(SingleChildScrollView(padding: const EdgeInsets.all(12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  label(t('계정 삭제', 'Delete account'), 23, amber),
                  const SizedBox(height: 16),
                  if (!done) ...[
                    const CircularProgressIndicator(color: amber),
                    const SizedBox(height: 12),
                    Text(t('계정을 삭제하고 있습니다.', 'Deleting your account…')),
                  ] else ...[
                    Text(snapshot.hasError
                      ? t('삭제 결과를 확인하지 못했습니다. 계정 상태를 확인하거나 고객 지원에 문의해 주세요.',
                          'Could not confirm deletion. Check your account or contact support.')
                      : t('계정이 삭제되었습니다. 게스트로 이용할 수 있습니다.',
                          'Your account has been deleted. You can play as a guest.'),
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, color: cream)),
                    const SizedBox(height: 16),
                    SizedBox(height: 48, width: double.infinity,
                      child: button(t('확인', 'OK'), () => Navigator.pop(context), gold: true)),
                  ],
                ]),
              ))),
          ),
        );
      },
    );
  }
}
