// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Endless Mahjong';

  @override
  String get play => 'Play';

  @override
  String levelN(int n) {
    return 'Level $n';
  }

  @override
  String openPairs(int n) {
    return 'Open pairs: $n';
  }

  @override
  String get daily => 'Daily board';

  @override
  String get dailyDone => 'Done today';

  @override
  String dailyBeat(String time) {
    return 'Beat $time';
  }

  @override
  String get dailyNew => 'A new board every day';

  @override
  String get weekly => 'Weekly board';

  @override
  String get weeklyDone => 'Done this week';

  @override
  String streakDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days in a row',
      one: '1 day in a row',
      zero: 'No streak yet',
    );
    return '$_temp0';
  }

  @override
  String get home => 'Home';

  @override
  String get settings => 'Settings';

  @override
  String get themes => 'Themes';

  @override
  String get shop => 'Shop';

  @override
  String get undo => 'Undo';

  @override
  String get hint => 'Hint';

  @override
  String get shuffle => 'Shuffle';

  @override
  String freeCount(int n) {
    return '$n free';
  }

  @override
  String get video => 'Video';

  @override
  String get noneLeft => 'None left';

  @override
  String get blockedCovered => 'This tile is covered.';

  @override
  String get blockedSides => 'Both sides are blocked.';

  @override
  String get stuckTitle => 'No pairs are open.';

  @override
  String get stuckBody =>
      'You can mix the tiles, clear a few from the top, or start this board again.';

  @override
  String get stuckShuffle => 'Shuffle the tiles';

  @override
  String get stuckShuffleImpossible =>
      'The last tiles are stacked, so they can\'t be shuffled.';

  @override
  String get stuckContinue => 'Clear 6 tiles from the top';

  @override
  String get stuckRestart => 'Start this board again';

  @override
  String get watchTitleHint => 'Watch a short video for a hint?';

  @override
  String get watchTitleShuffle => 'Watch a short video to shuffle?';

  @override
  String get watchTitleUndo => 'Watch a short video to undo?';

  @override
  String get watchTitleContinue => 'Watch a short video to clear 6 tiles?';

  @override
  String get watchTitleFreeze => 'Watch a short video for a streak freeze?';

  @override
  String get watchVideo => 'Watch video';

  @override
  String get noThanks => 'No thanks';

  @override
  String get winTitle => 'Board cleared!';

  @override
  String winScore(int n) {
    return 'Score $n';
  }

  @override
  String winTime(String time) {
    return 'Time $time';
  }

  @override
  String winBest(String time) {
    return 'Best $time';
  }

  @override
  String get winNewBest => 'New best time!';

  @override
  String get nextBoard => 'Next board';

  @override
  String get backHome => 'Back to home';

  @override
  String get tutorial1 => 'Tap two matching tiles.';

  @override
  String get tutorial2 =>
      'A tile is free when nothing is on it and one side is open.';

  @override
  String get tutorial3 => 'Hint, Shuffle and Undo are here.';

  @override
  String get tutorialNext => 'Next';

  @override
  String get tutorialGotIt => 'Got it';

  @override
  String get settingsTileSize => 'Tile size';

  @override
  String get settingsTileSizeNote => 'Bigger tiles mean smaller boards.';

  @override
  String get sizeStandard => 'Standard';

  @override
  String get sizeLarge => 'Large';

  @override
  String get sizeLargest => 'Largest';

  @override
  String get settingsTileStyle => 'Tile style';

  @override
  String get styleClassic => 'Classic';

  @override
  String get styleShapes => 'Simple shapes';

  @override
  String get settingsHighContrast => 'High contrast';

  @override
  String get settingsHighlightFree => 'Shade tiles that can\'t be played yet';

  @override
  String get settingsLeftHanded => 'Left-handed buttons';

  @override
  String get settingsMusic => 'Music';

  @override
  String get settingsSounds => 'Sound effects';

  @override
  String get settingsHaptics => 'Vibration';

  @override
  String get settingsAutoFinish =>
      'Finish the board for me when every tile is free';

  @override
  String get settingsReminder => 'Daily reminder';

  @override
  String get settingsHowItWorks => 'How this game works';

  @override
  String get settingsPrivacyChoices => 'Privacy choices';

  @override
  String get settingsReportAd => 'Report an ad';

  @override
  String get settingsSupport => 'Help and support';

  @override
  String get settingsPrivacy => 'Privacy policy';

  @override
  String get settingsTerms => 'Terms of use';

  @override
  String get settingsRestore => 'Restore purchases';

  @override
  String get settingsManageSub => 'Manage subscription';

  @override
  String get howItWorksBody =>
      'Every board can be cleared as it is dealt.\n\n\"Open pairs\" counts the matches you can make right now. It is always true.\n\nShuffle and \"Clear 6 tiles\" deal the remaining tiles again so the board can still be cleared. They never happen unless you ask.\n\nAds only appear between boards, never while you play.\n\nNothing about you, your country or your purchases changes the boards you get.';

  @override
  String get streakFreeze => 'Streak freeze';

  @override
  String get streakFreezeBody =>
      'A freeze keeps your streak if you miss one day.';

  @override
  String get close => 'Close';
}
