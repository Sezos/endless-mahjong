/// When an interstitial may show, and what each board's helpers cost. Pure rules, unit-tested.
///
/// Honesty: these rules read only the moment, elapsed time, level and whether ads are switched off. They never
/// see ad value, eCPM, country or ad history beyond "seconds since the last interstitial".
enum AdMoment { nextBoardAfterWin, dailyWin, boardStart, midBoard, resume, appOpen }

class AdPolicyConfig {
  final int minGapSeconds;
  final int firstSessionDelaySeconds;
  final int noInterstitialBeforeLevel;

  const AdPolicyConfig({required this.minGapSeconds, required this.firstSessionDelaySeconds, required this.noInterstitialBeforeLevel});

  /// The brief's floors. Remote config may make them stricter, never looser.
  static const floors = AdPolicyConfig(minGapSeconds: 90, firstSessionDelaySeconds: 180, noInterstitialBeforeLevel: 4);

  AdPolicyConfig clamped() => AdPolicyConfig(
        minGapSeconds: minGapSeconds < floors.minGapSeconds ? floors.minGapSeconds : minGapSeconds,
        firstSessionDelaySeconds:
            firstSessionDelaySeconds < floors.firstSessionDelaySeconds ? floors.firstSessionDelaySeconds : firstSessionDelaySeconds,
        noInterstitialBeforeLevel:
            noInterstitialBeforeLevel < floors.noInterstitialBeforeLevel ? floors.noInterstitialBeforeLevel : noInterstitialBeforeLevel,
      );
}

class AdPolicy {
  final AdPolicyConfig config;
  AdPolicy(AdPolicyConfig c) : config = c.clamped();

  bool mayShowInterstitial({
    required Duration sinceFirstSessionStart,
    required bool isFirstSession,
    required Duration? sinceLastInterstitial,
    required AdMoment moment,
    required int level,
    required bool adsRemoved,
  }) {
    if (adsRemoved) return false;
    if (moment != AdMoment.nextBoardAfterWin) return false;
    if (level < config.noInterstitialBeforeLevel) return false;
    if (isFirstSession && sinceFirstSessionStart.inSeconds < config.firstSessionDelaySeconds) return false;
    if (sinceLastInterstitial != null && sinceLastInterstitial.inSeconds < config.minGapSeconds) return false;
    return true;
  }
}

enum Cost { free, rewarded, none }

/// Per-board helper allowances: Hint 1 free then up to 3 rewarded; Shuffle 1 free then rewarded;
/// Undo 3 free then rewarded; Continue once (only offered at a true zero). Entitlements (Gold) are applied in
/// the app layer by skipping the video, never here.
class BoardAllowances {
  int freeHints;
  int rewardedHintsLeft;
  int freeShuffles;
  int freeUndos;
  bool continueAvailable;

  BoardAllowances({this.freeHints = 1, this.rewardedHintsLeft = 3, this.freeShuffles = 1, this.freeUndos = 3, this.continueAvailable = true});

  Cost hintCost() => freeHints > 0 ? Cost.free : (rewardedHintsLeft > 0 ? Cost.rewarded : Cost.none);
  Cost shuffleCost() => freeShuffles > 0 ? Cost.free : Cost.rewarded;
  Cost undoCost() => freeUndos > 0 ? Cost.free : Cost.rewarded;

  void spendHint(Cost c) => c == Cost.free ? freeHints-- : rewardedHintsLeft--;
  void spendShuffle(Cost c) {
    if (c == Cost.free) freeShuffles--;
  }

  void spendUndo(Cost c) {
    if (c == Cost.free) freeUndos--;
  }

  void spendContinue() => continueAvailable = false;

  Map<String, Object?> toJson() => {
        'freeHints': freeHints,
        'rewardedHintsLeft': rewardedHintsLeft,
        'freeShuffles': freeShuffles,
        'freeUndos': freeUndos,
        'continueAvailable': continueAvailable,
      };

  factory BoardAllowances.fromJson(Map<String, Object?> j) => BoardAllowances(
        freeHints: j['freeHints'] as int,
        rewardedHintsLeft: j['rewardedHintsLeft'] as int,
        freeShuffles: j['freeShuffles'] as int,
        freeUndos: j['freeUndos'] as int,
        continueAvailable: j['continueAvailable'] as bool,
      );
}
