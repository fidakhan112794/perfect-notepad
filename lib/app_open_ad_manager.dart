import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AppOpenAdManager with WidgetsBindingObserver {
  AppOpenAdManager._internal();
  static final AppOpenAdManager _instance = AppOpenAdManager._internal();
  factory AppOpenAdManager() => _instance;

  AppOpenAd? _appOpenAd;
  DateTime? _appOpenLoadTime;
  DateTime? _lastAdShownTime;
  DateTime? _lastLoadAttemptTime;
  DateTime? _splashCompletedTime;

  bool _isShowingAd = false;
  bool _isLoadingAd = false;
  bool _isInitialized = false;
  bool _wasPaused = false;
  bool _isSplashFinished = false;
  bool _hasShownFirstAd = false;

  static const Duration _maxCacheDuration = Duration(hours: 4);
  static const Duration _adCooldown = Duration(seconds: 30);
  static const Duration _retryCooldown = Duration(seconds: 30);
  static const Duration _firstAdWindow = Duration(seconds: 6);

  static const String adUnitId = 'ca-app-pub-8528636777520025/5760399928';

  bool get _isAdAvailable {
    if (_appOpenAd == null || _appOpenLoadTime == null) return false;
    return DateTime.now().difference(_appOpenLoadTime!) < _maxCacheDuration;
  }

  bool get _isCooldownElapsed {
    if (_lastAdShownTime == null) return true;
    return DateTime.now().difference(_lastAdShownTime!) >= _adCooldown;
  }

  bool get _canAttemptLoad {
    if (_lastLoadAttemptTime == null) return true;
    return DateTime.now().difference(_lastLoadAttemptTime!) >= _retryCooldown;
  }

  bool get _isAppForeground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  void initialize() {
    if (_isInitialized) return;
    _isInitialized = true;
    WidgetsBinding.instance.addObserver(this);
    loadAd();
  }

  void onSplashCompleted() {
    _isSplashFinished = true;
    _splashCompletedTime ??= DateTime.now();
    if (!_hasShownFirstAd && _isAdAvailable) {
      showAdIfAvailable();
    }
  }

  void loadAd() {
    if (!_isInitialized || _isLoadingAd || _isAdAvailable || !_canAttemptLoad) {
      return;
    }

    _isLoadingAd = true;
    _lastLoadAttemptTime = DateTime.now();

    try {
      AppOpenAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            _isLoadingAd = false;
            _appOpenAd = ad;
            _appOpenLoadTime = DateTime.now();

            final withinFirstAdWindow = _splashCompletedTime != null &&
                DateTime.now().difference(_splashCompletedTime!) <=
                    _firstAdWindow;

            if (_isSplashFinished &&
                !_hasShownFirstAd &&
                !_wasPaused &&
                withinFirstAdWindow) {
              showAdIfAvailable();
            }
          },
          onAdFailedToLoad: (error) {
            _isLoadingAd = false;
            debugPrint('App Open Ad failed to load: $error');
          },
        ),
      );
    } catch (e) {
      _isLoadingAd = false;
      debugPrint('App Open Ad load exception: $e');
    }
  }

  void showAdIfAvailable() {
    if (!_isInitialized || _isShowingAd || !_isSplashFinished) return;
    if (!_isAppForeground) return;

    if (!_isAdAvailable) {
      _safeDisposeAd(_appOpenAd);
      _appOpenAd = null;
      _appOpenLoadTime = null;
      loadAd();
      return;
    }

    if (!_isCooldownElapsed) return;

    _isShowingAd = true;
    _hasShownFirstAd = true;

    final ad = _appOpenAd!;
    _appOpenAd = null;
    _appOpenLoadTime = null;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _lastAdShownTime = DateTime.now();
      },
      onAdDismissedFullScreenContent: (ad) {
        _isShowingAd = false;
        _lastAdShownTime = DateTime.now();
        _safeDisposeAd(ad);
        loadAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingAd = false;
        _safeDisposeAd(ad);
        loadAd();
      },
    );

    try {
      ad.show();
    } catch (e) {
      _isShowingAd = false;
      _safeDisposeAd(ad);
      debugPrint('App Open Ad show exception: $e');
    }
  }

  void _safeDisposeAd(AppOpenAd? ad) {
    if (ad == null) return;
    try {
      ad.dispose();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
    } else if (state == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      if (_isSplashFinished) {
        showAdIfAvailable();
      }
    }
  }

  void dispose() {
    if (_isInitialized) {
      WidgetsBinding.instance.removeObserver(this);
      _isInitialized = false;
    }
    _safeDisposeAd(_appOpenAd);
    _appOpenAd = null;
    _appOpenLoadTime = null;
  }
}
