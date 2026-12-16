import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:lucky_defence/startup_services.dart';

const adMobEnabled = true;
const _unit = String.fromEnvironment('ADMOB_ANDROID_BANNER_ID');
const _privacyError =
    '광고 개인정보 옵션을 열지 못했습니다. / Unable to open ad privacy options.';
final _refresh = ValueNotifier<int>(0);
final _consent = AdStartupConsent(_requestConsent);
Future<InitializationStatus>? _initialization;
Future<String?>? _privacyChange;

void _logAdError(String operation, Object error) {
  debugPrint('AdMob $operation: ${error.runtimeType}');
}

Future<bool> _requestConsent(bool Function() isCurrent) async {
  // requestConsentInfoUpdate is async void in the SDK. Only this call receives
  // a guarded zone so a missing platform channel cannot escape to the app.
  final updated = await optionalSdkCall(() {
    final result = Completer<bool>();
    void finish(bool updated) {
      if (!result.isCompleted) result.complete(updated);
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => finish(true),
      (_) => finish(false),
    );
    return result.future.timeout(const Duration(seconds: 30));
  }, (error, _) => _logAdError('consent update', error));
  if (updated != true || !isCurrent()) return false;

  try {
    FormError? error;
    await ConsentForm.loadAndShowConsentFormIfRequired(
      (value) => error = value,
    );
    return error == null &&
        isCurrent() &&
        await ConsentInformation.instance.canRequestAds();
  } catch (error) {
    _logAdError('consent form', error);
    return false;
  }
}

Future<String?> showAdPrivacyOptions() => _privacyChange ??= _showPrivacy();

Future<String?> _showPrivacy() async {
  final pending = _consent.check();
  _consent.beginPrivacyChange();
  _refresh.value++;
  try {
    // Finish any update already in flight, without letting it authorize ads.
    await pending;
    if (await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() !=
        PrivacyOptionsRequirementStatus.required) {
      return '현재 변경 가능한 광고 개인정보 옵션이 없습니다. / No ad privacy options are currently required.';
    }
    FormError? error;
    await ConsentForm.showPrivacyOptionsForm((value) => error = value);
    return error?.message;
  } catch (error) {
    _logAdError('privacy options', error);
    return _privacyError;
  } finally {
    _consent.endPrivacyChange();
    _privacyChange = null;
    _refresh.value++;
  }
}

Future<void> _initializeAds() async {
  final initialization = _initialization ??= MobileAds.instance.initialize();
  try {
    await initialization;
  } catch (_) {
    if (identical(_initialization, initialization)) _initialization = null;
    rethrow;
  }
}

Future<void> _disposeAd(Ad ad) async {
  try {
    await ad.dispose();
  } catch (error) {
    _logAdError('dispose', error);
  }
}

class AdMobBanner extends StatefulWidget {
  const AdMobBanner({super.key});
  @override
  State<AdMobBanner> createState() => _AdMobBannerState();
}

class _AdMobBannerState extends State<AdMobBanner> with WidgetsBindingObserver {
  BannerAd? _ad;
  bool _ready = false;
  int _generation = 0;
  int? _width;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _refresh.addListener(_reload);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _ad == null) _reload();
  }

  void _reload() {
    _debounce?.cancel();
    if (mounted && _width != null) unawaited(_load(_width!));
  }

  Future<void> _load(int width) async {
    if (!mounted || width != _width) return;
    final generation = ++_generation;
    bool current() => mounted && generation == _generation && width == _width;
    _clearAd();
    if (_unit.isEmpty || width < 320) return;

    try {
      if (!await _consent.check() || !current()) return;
      await _initializeAds();
      if (!current()) return;
      final size =
          await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
      if (size == null || !current()) return;
      if (!await ConsentInformation.instance.canRequestAds() || !current())
        return;
      final ad = BannerAd(
        adUnitId: _unit,
        size: size,
        request: const AdRequest(nonPersonalizedAds: true),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!current() || _ad != ad) return;
            setState(() => _ready = true);
          },
          onAdFailedToLoad: (ad, error) {
            if (current() && _ad == ad) _clearAd();
          },
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (error) {
      _logAdError('banner', error);
      if (current()) _clearAd();
    }
  }

  void _clearAd() {
    final old = _ad;
    if (old == null) return;
    setState(() {
      _ad = null;
      _ready = false;
    });
    unawaited(_disposeAd(old));
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _refresh.removeListener(_reload);
    WidgetsBinding.instance.removeObserver(this);
    final ad = _ad;
    if (ad != null) unawaited(_disposeAd(ad));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) {
      final width = constraints.maxWidth.isFinite
          ? constraints.maxWidth.floor()
          : 0;
      if (_width != width) {
        _width = width;
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 250), () {
          if (mounted) unawaited(_load(width));
        });
      }
      final ad = _ad;
      if (!_ready || ad == null || width < 320 || ad.size.width > width) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Center(
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(key: ObjectKey(ad), ad: ad),
          ),
        ),
      );
    },
  );
}
