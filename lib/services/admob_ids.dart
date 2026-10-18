// AdMob ad unit IDs (decisions D19). Not secrets: they ship inside every build and appear in network traffic.
// Debug, profile and test builds use Google's sample units; only a build made with --dart-define=EM_ADS=live
// requests real ads, so testers never generate invalid traffic on the real account.

class AdUnits {
  final String banner, interstitial, rewarded;
  const AdUnits(this.banner, this.interstitial, this.rewarded);
}

const liveIos = AdUnits('ca-app-pub-3416970123149038/3450193711', 'ca-app-pub-3416970123149038/6582614358', 'ca-app-pub-3416970123149038/8124680751');
const liveAndroid = AdUnits('ca-app-pub-3416970123149038/4247260907', 'ca-app-pub-3416970123149038/3303598915', 'ca-app-pub-3416970123149038/7051272231');

// Google's published sample units (developers.google.com/admob, "Enable test ads").
const testIos = AdUnits('ca-app-pub-3940256099942544/2934735716', 'ca-app-pub-3940256099942544/4411468910', 'ca-app-pub-3940256099942544/1712485313');
const testAndroid = AdUnits('ca-app-pub-3940256099942544/6300978111', 'ca-app-pub-3940256099942544/1033173712', 'ca-app-pub-3940256099942544/5224354917');
