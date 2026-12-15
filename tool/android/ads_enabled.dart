import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

const adMobEnabled = true;
const _unit = String.fromEnvironment('ADMOB_ANDROID_BANNER_ID');
final _refresh = ValueNotifier<int>(0);
Future<bool>? _consent;
Future<InitializationStatus>? _initialization;

Future<bool> _checkConsent() => _consent ??= _requestConsent();
Future<bool> _requestConsent() async {
  try {
    final completed = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {
        if (!completed.isCompleted) completed.complete();
      }),
      (_) { if (!completed.isCompleted) completed.complete(); },
    );
    await completed.future.timeout(const Duration(seconds: 30));
    return await ConsentInformation.instance.canRequestAds();
  } catch (_) {
    return false;
  }
}

Future<String?> showAdPrivacyOptions() async {
  try {
    await _checkConsent();
    if (await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() !=
        PrivacyOptionsRequirementStatus.required) {
      return '현재 변경 가능한 광고 개인정보 옵션이 없습니다. / No ad privacy options are currently required.';
    }
    final completed = Completer<FormError?>();
    ConsentForm.showPrivacyOptionsForm((error) {
      if (!completed.isCompleted) completed.complete(error);
    });
    final error = await completed.future;
    _refresh.value++;
    return error?.message;
  } catch (_) {
    return '광고 개인정보 옵션을 열지 못했습니다. / Unable to open ad privacy options.';
  }
}

class AdMobBanner extends StatefulWidget {
  const AdMobBanner({super.key});
  @override
  State<AdMobBanner> createState() => _AdMobBannerState();
}

class _AdMobBannerState extends State<AdMobBanner> {
  BannerAd? _ad;
  bool _ready = false;
  int _generation = 0;
  int? _width;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _refresh.addListener(_reload);
  }

  void _reload() {
    if (_width != null) unawaited(_load(_width!));
  }

  Future<void> _load(int width) async {
    final generation = ++_generation;
    final old = _ad;
    setState(() { _ad = null; _ready = false; });
    old?.dispose();
    if (_unit.isEmpty || !await _checkConsent() ||
        !await ConsentInformation.instance.canRequestAds() ||
        !mounted || generation != _generation) return;
    try {
      await (_initialization ??= MobileAds.instance.initialize());
      final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
      if (size == null || !mounted || generation != _generation) return;
      final ad = BannerAd(
        adUnitId: _unit,
        size: size,
        request: const AdRequest(nonPersonalizedAds: true),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || generation != _generation || _ad != ad) return;
            setState(() => _ready = true);
          },
          onAdFailedToLoad: (ad, error) {
            if (mounted && generation == _generation && _ad == ad) {
              setState(() { _ad = null; _ready = false; });
              ad.dispose();
            }
          },
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (_) {
      if (mounted && generation == _generation) {
        final failed = _ad;
        setState(() { _ad = null; _ready = false; });
        failed?.dispose();
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _refresh.removeListener(_reload);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, constraints) {
    final width = constraints.maxWidth.isFinite ? constraints.maxWidth.floor() : 0;
    if (width >= 320 && _width != width) {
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
      child: Center(child: SizedBox(
        width: ad.size.width.toDouble(), height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      )),
    );
  });
}
