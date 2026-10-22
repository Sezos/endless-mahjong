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
  String get tutorial1 =>
      'Tap two matching tiles to clear them. Try the two that are glowing.';

  @override
  String get tutorial2 =>
      'A tile is free when nothing is on top of it and its left or right side is open.';

  @override
  String get tutorial3 =>
      'Hint, Shuffle and Undo are the big buttons at the bottom.';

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
  String get settingsShowTimes => 'Show my times';

  @override
  String get settingsReminder => 'Daily reminder';

  @override
  String get settingsHowItWorks => 'How this game works';

  @override
  String get settingsPrivacyChoices => 'Privacy choices';

  @override
  String get settingsDoNotSell =>
      'Do not sell or share my personal information';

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

  @override
  String get brandBigTiles => 'Big Tiles';

  @override
  String get todaysBoard => 'Today\'s board';

  @override
  String yourTimeYesterday(String time) {
    return 'Your time yesterday: $time';
  }

  @override
  String weeklyDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'A bigger board · $n days left',
      one: 'A bigger board · last day',
    );
    return '$_temp0';
  }

  @override
  String inARow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days in a row',
      one: '1 day in a row',
    );
    return '$_temp0';
  }

  @override
  String get weekdayLetters => 'MTWTFSS';

  @override
  String get nextBoardLabel => 'Your next board';

  @override
  String opensAtLevel(int n) {
    return 'Opens at level $n';
  }

  @override
  String get inUse => 'In use';

  @override
  String get howToPlay => 'How to play';

  @override
  String get skip => 'Skip';

  @override
  String get nothingYet => 'Nothing yet';

  @override
  String get back => 'Back';

  @override
  String get statScore => 'Score';

  @override
  String get statTime => 'Time';

  @override
  String get statNewBest => 'New best!';

  @override
  String get statNext => 'Next';

  @override
  String levelNext(int n) {
    return 'Level $n';
  }

  @override
  String get watchBodyHint =>
      'A short video, usually under half a minute. Then we\'ll show you one open pair.';

  @override
  String get watchBodyShuffle =>
      'A short video, usually under half a minute. Then the tiles are mixed so the board can still be cleared.';

  @override
  String get watchBodyUndo =>
      'A short video, usually under half a minute. Then your last match is undone.';

  @override
  String get watchBodyContinue =>
      'A short video, usually under half a minute. Then 6 tiles are cleared from the top.';

  @override
  String get watchBodyFreeze =>
      'A short video, usually under half a minute. Then your streak is safe if you miss one day.';

  @override
  String get sectionTiles => 'Tiles';

  @override
  String get sectionSound => 'Sound and touch';

  @override
  String get sectionPlay => 'Playing';

  @override
  String get sectionHelp => 'Help and information';

  @override
  String get chooseTheme => 'Choose a theme';

  @override
  String get adBreakTitle => 'Next board coming up';

  @override
  String get adBreakBody => 'A short ad first. Ads keep the game free.';

  @override
  String freezeReady(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n streak freezes ready',
      one: '1 streak freeze ready',
    );
    return '$_temp0';
  }

  @override
  String get protectStreak => 'Protect your streak';

  @override
  String get reminderOfferTitle => 'A gentle reminder?';

  @override
  String reminderOfferBody(String time) {
    return 'We can send one quiet note each day at $time, when your new board is ready. You can change the time or turn it off in Settings.';
  }

  @override
  String get reminderYes => 'Yes, remind me';

  @override
  String get reminderNotifTitle => 'Today\'s board is ready';

  @override
  String get reminderNotifBody => 'A fresh board is waiting whenever you like.';

  @override
  String reminderNotifBodyStreak(int count) {
    return 'A fresh board is waiting. You\'re on a $count-day streak.';
  }

  @override
  String settingsReminderAt(String time) {
    return 'Every day at $time';
  }

  @override
  String get settingsReminderOff => 'Off';

  @override
  String get settingsReminderDenied =>
      'Notifications are off for this app. You can allow them in your device\'s Settings.';

  @override
  String themeEarnDaily(int n) {
    return 'Play $n more daily boards';
  }

  @override
  String get themePremium => 'Premium';

  @override
  String get themeTryOneBoard => 'Try it for one board';

  @override
  String get themeSeePremium => 'See Premium';

  @override
  String themeLockedTitle(String name) {
    return '$name is part of Premium';
  }

  @override
  String get themeLockedBody =>
      'Try it on your next board for a short video, or get Premium to keep every theme.';

  @override
  String themeEarnTitle(String name) {
    return '$name opens as you play';
  }

  @override
  String themeEarnBody(int n) {
    return 'Finish $n more daily boards, on any days, and it\'s yours for good.';
  }

  @override
  String get watchTitleTheme => 'Watch a short video to try this theme?';

  @override
  String get watchBodyTheme =>
      'A short video, usually under half a minute. Then your next board uses this theme.';

  @override
  String get shopTitle => 'Premium';

  @override
  String get shopPremiumLine1 => 'No banners or between-board ads';

  @override
  String get shopPremiumLine2 => 'Every theme, including new ones as they join';

  @override
  String get shopPremiumLine3 =>
      'One-time purchase. Optional videos for more hints stay.';

  @override
  String shopBuy(String price) {
    return 'Get Premium for $price';
  }

  @override
  String get shopOwned => 'You have Premium. Thank you!';

  @override
  String get shopRestore => 'Restore purchases';

  @override
  String get shopUnavailable =>
      'The store isn\'t available right now. Please try again later.';

  @override
  String get shopFailed =>
      'The purchase didn\'t go through. You have not been charged.';

  @override
  String get settingsPremium => 'Premium';

  @override
  String get ok => 'OK';

  @override
  String get shopPremiumLineHint => 'One extra free hint on every board';

  @override
  String get settingsAppIcon => 'App icon';

  @override
  String get iconBlue => 'Blue';

  @override
  String get iconSage => 'Sage';

  @override
  String get iconRed => 'Red';

  @override
  String get iconNight => 'Night';

  @override
  String get shopPremiumLineIcons => 'Extra app icons for your home screen';

  @override
  String get shopHeadline => 'Every board, no interruptions';

  @override
  String get reportAdSubject => 'Report an ad';

  @override
  String reportAdBody(String ads) {
    return 'Please tell us what was wrong with the ad (what it showed, and roughly when):\n\n\n\nRecent ads (helps us find it):\n$ads';
  }

  @override
  String get progressTitle => 'Your progress';

  @override
  String get progressWon => 'Boards won';

  @override
  String get progressLevel => 'Current level';

  @override
  String get progressDaily => 'Daily boards done';

  @override
  String get progressWeekly => 'Weekly boards done';

  @override
  String get progressStreak => 'Days in a row now';

  @override
  String get progressBestStreak => 'Longest streak';

  @override
  String get progressBestTimes => 'Best times';

  @override
  String get progressBestDaily => 'Daily board';

  @override
  String get progressBestWeekly => 'Weekly board';

  @override
  String progressBestTiles(int n) {
    return '$n-tile boards';
  }

  @override
  String get progressNoTimes => 'Finish a board to see your best times here.';

  @override
  String progressNextTheme(String name, int n) {
    return '$name opens in $n more daily boards';
  }

  @override
  String get progressCardBody => 'Boards won, best times and streaks';

  @override
  String get styleNumbers => 'Big numbers';

  @override
  String winMilestone(int n) {
    return 'That\'s your ${n}th board won.';
  }

  @override
  String get winMilestoneFirst => 'Your first board won. Welcome!';
}
