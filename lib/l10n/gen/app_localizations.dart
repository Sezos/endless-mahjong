import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Endless Mahjong'**
  String get appTitle;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @levelN.
  ///
  /// In en, this message translates to:
  /// **'Level {n}'**
  String levelN(int n);

  /// No description provided for @openPairs.
  ///
  /// In en, this message translates to:
  /// **'Open pairs: {n}'**
  String openPairs(int n);

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily board'**
  String get daily;

  /// No description provided for @dailyDone.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get dailyDone;

  /// No description provided for @dailyBeat.
  ///
  /// In en, this message translates to:
  /// **'Beat {time}'**
  String dailyBeat(String time);

  /// No description provided for @dailyNew.
  ///
  /// In en, this message translates to:
  /// **'A new board every day'**
  String get dailyNew;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly board'**
  String get weekly;

  /// No description provided for @weeklyDone.
  ///
  /// In en, this message translates to:
  /// **'Done this week'**
  String get weeklyDone;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No streak yet} =1{1 day in a row} other{{n} days in a row}}'**
  String streakDays(int n);

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @themes.
  ///
  /// In en, this message translates to:
  /// **'Themes'**
  String get themes;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @hint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hint;

  /// No description provided for @shuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// No description provided for @freeCount.
  ///
  /// In en, this message translates to:
  /// **'{n} free'**
  String freeCount(int n);

  /// No description provided for @video.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get video;

  /// No description provided for @noneLeft.
  ///
  /// In en, this message translates to:
  /// **'None left'**
  String get noneLeft;

  /// No description provided for @blockedCovered.
  ///
  /// In en, this message translates to:
  /// **'This tile is covered.'**
  String get blockedCovered;

  /// No description provided for @blockedSides.
  ///
  /// In en, this message translates to:
  /// **'Both sides are blocked.'**
  String get blockedSides;

  /// No description provided for @stuckTitle.
  ///
  /// In en, this message translates to:
  /// **'No pairs are open.'**
  String get stuckTitle;

  /// No description provided for @stuckBody.
  ///
  /// In en, this message translates to:
  /// **'You can mix the tiles, clear a few from the top, or start this board again.'**
  String get stuckBody;

  /// No description provided for @stuckShuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle the tiles'**
  String get stuckShuffle;

  /// No description provided for @stuckShuffleImpossible.
  ///
  /// In en, this message translates to:
  /// **'The last tiles are stacked, so they can\'t be shuffled.'**
  String get stuckShuffleImpossible;

  /// No description provided for @stuckContinue.
  ///
  /// In en, this message translates to:
  /// **'Clear 6 tiles from the top'**
  String get stuckContinue;

  /// No description provided for @stuckRestart.
  ///
  /// In en, this message translates to:
  /// **'Start this board again'**
  String get stuckRestart;

  /// No description provided for @watchTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Watch a short video for a hint?'**
  String get watchTitleHint;

  /// No description provided for @watchTitleShuffle.
  ///
  /// In en, this message translates to:
  /// **'Watch a short video to shuffle?'**
  String get watchTitleShuffle;

  /// No description provided for @watchTitleUndo.
  ///
  /// In en, this message translates to:
  /// **'Watch a short video to undo?'**
  String get watchTitleUndo;

  /// No description provided for @watchTitleContinue.
  ///
  /// In en, this message translates to:
  /// **'Watch a short video to clear 6 tiles?'**
  String get watchTitleContinue;

  /// No description provided for @watchTitleFreeze.
  ///
  /// In en, this message translates to:
  /// **'Watch a short video for a streak freeze?'**
  String get watchTitleFreeze;

  /// No description provided for @watchVideo.
  ///
  /// In en, this message translates to:
  /// **'Watch video'**
  String get watchVideo;

  /// No description provided for @noThanks.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get noThanks;

  /// No description provided for @winTitle.
  ///
  /// In en, this message translates to:
  /// **'Board cleared!'**
  String get winTitle;

  /// No description provided for @winScore.
  ///
  /// In en, this message translates to:
  /// **'Score {n}'**
  String winScore(int n);

  /// No description provided for @winTime.
  ///
  /// In en, this message translates to:
  /// **'Time {time}'**
  String winTime(String time);

  /// No description provided for @winBest.
  ///
  /// In en, this message translates to:
  /// **'Best {time}'**
  String winBest(String time);

  /// No description provided for @winNewBest.
  ///
  /// In en, this message translates to:
  /// **'New best time!'**
  String get winNewBest;

  /// No description provided for @nextBoard.
  ///
  /// In en, this message translates to:
  /// **'Next board'**
  String get nextBoard;

  /// No description provided for @backHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backHome;

  /// No description provided for @tutorial1.
  ///
  /// In en, this message translates to:
  /// **'Tap two matching tiles to clear them. Try the two that are glowing.'**
  String get tutorial1;

  /// No description provided for @tutorial2.
  ///
  /// In en, this message translates to:
  /// **'A tile is free when nothing is on top of it and its left or right side is open.'**
  String get tutorial2;

  /// No description provided for @tutorial3.
  ///
  /// In en, this message translates to:
  /// **'Hint, Shuffle and Undo are the big buttons at the bottom.'**
  String get tutorial3;

  /// No description provided for @tutorialNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tutorialNext;

  /// No description provided for @tutorialGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get tutorialGotIt;

  /// No description provided for @settingsTileSize.
  ///
  /// In en, this message translates to:
  /// **'Tile size'**
  String get settingsTileSize;

  /// No description provided for @settingsTileSizeNote.
  ///
  /// In en, this message translates to:
  /// **'Bigger tiles mean smaller boards.'**
  String get settingsTileSizeNote;

  /// No description provided for @sizeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get sizeStandard;

  /// No description provided for @sizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get sizeLarge;

  /// No description provided for @sizeLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest'**
  String get sizeLargest;

  /// No description provided for @settingsTileStyle.
  ///
  /// In en, this message translates to:
  /// **'Tile style'**
  String get settingsTileStyle;

  /// No description provided for @styleClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get styleClassic;

  /// No description provided for @styleShapes.
  ///
  /// In en, this message translates to:
  /// **'Simple shapes'**
  String get styleShapes;

  /// No description provided for @settingsHighContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get settingsHighContrast;

  /// No description provided for @settingsHighlightFree.
  ///
  /// In en, this message translates to:
  /// **'Shade tiles that can\'t be played yet'**
  String get settingsHighlightFree;

  /// No description provided for @settingsLeftHanded.
  ///
  /// In en, this message translates to:
  /// **'Left-handed buttons'**
  String get settingsLeftHanded;

  /// No description provided for @settingsMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get settingsMusic;

  /// No description provided for @settingsSounds.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get settingsSounds;

  /// No description provided for @settingsHaptics.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsHaptics;

  /// No description provided for @settingsAutoFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the board for me when every tile is free'**
  String get settingsAutoFinish;

  /// No description provided for @settingsShowTimes.
  ///
  /// In en, this message translates to:
  /// **'Show my times'**
  String get settingsShowTimes;

  /// No description provided for @settingsReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get settingsReminder;

  /// No description provided for @settingsHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How this game works'**
  String get settingsHowItWorks;

  /// No description provided for @settingsPrivacyChoices.
  ///
  /// In en, this message translates to:
  /// **'Privacy choices'**
  String get settingsPrivacyChoices;

  /// No description provided for @settingsDoNotSell.
  ///
  /// In en, this message translates to:
  /// **'Do not sell or share my personal information'**
  String get settingsDoNotSell;

  /// No description provided for @settingsReportAd.
  ///
  /// In en, this message translates to:
  /// **'Report an ad'**
  String get settingsReportAd;

  /// No description provided for @settingsSupport.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get settingsSupport;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacy;

  /// No description provided for @settingsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get settingsTerms;

  /// No description provided for @settingsRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get settingsRestore;

  /// No description provided for @settingsManageSub.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get settingsManageSub;

  /// No description provided for @howItWorksBody.
  ///
  /// In en, this message translates to:
  /// **'Every board can be cleared as it is dealt.\n\n\"Open pairs\" counts the matches you can make right now. It is always true.\n\nShuffle and \"Clear 6 tiles\" deal the remaining tiles again so the board can still be cleared. They never happen unless you ask.\n\nAds only appear between boards, never while you play.\n\nNothing about you, your country or your purchases changes the boards you get.'**
  String get howItWorksBody;

  /// No description provided for @streakFreeze.
  ///
  /// In en, this message translates to:
  /// **'Streak freeze'**
  String get streakFreeze;

  /// No description provided for @streakFreezeBody.
  ///
  /// In en, this message translates to:
  /// **'A freeze keeps your streak if you miss one day.'**
  String get streakFreezeBody;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @brandBigTiles.
  ///
  /// In en, this message translates to:
  /// **'Big Tiles'**
  String get brandBigTiles;

  /// No description provided for @todaysBoard.
  ///
  /// In en, this message translates to:
  /// **'Today\'s board'**
  String get todaysBoard;

  /// No description provided for @yourTimeYesterday.
  ///
  /// In en, this message translates to:
  /// **'Your time yesterday: {time}'**
  String yourTimeYesterday(String time);

  /// No description provided for @weeklyDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{A bigger board · last day} other{A bigger board · {n} days left}}'**
  String weeklyDaysLeft(int n);

  /// No description provided for @inARow.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day in a row} other{{n} days in a row}}'**
  String inARow(int n);

  /// No description provided for @weekdayLetters.
  ///
  /// In en, this message translates to:
  /// **'MTWTFSS'**
  String get weekdayLetters;

  /// No description provided for @nextBoardLabel.
  ///
  /// In en, this message translates to:
  /// **'Your next board'**
  String get nextBoardLabel;

  /// No description provided for @opensAtLevel.
  ///
  /// In en, this message translates to:
  /// **'Opens at level {n}'**
  String opensAtLevel(int n);

  /// No description provided for @inUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get inUse;

  /// No description provided for @howToPlay.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get howToPlay;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @nothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get nothingYet;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @statScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get statScore;

  /// No description provided for @statTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get statTime;

  /// No description provided for @statNewBest.
  ///
  /// In en, this message translates to:
  /// **'New best!'**
  String get statNewBest;

  /// No description provided for @statNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get statNext;

  /// No description provided for @levelNext.
  ///
  /// In en, this message translates to:
  /// **'Level {n}'**
  String levelNext(int n);

  /// No description provided for @watchBodyHint.
  ///
  /// In en, this message translates to:
  /// **'A short video, usually under half a minute. Then we\'ll show you one open pair.'**
  String get watchBodyHint;

  /// No description provided for @watchBodyShuffle.
  ///
  /// In en, this message translates to:
  /// **'A short video, usually under half a minute. Then the tiles are mixed so the board can still be cleared.'**
  String get watchBodyShuffle;

  /// No description provided for @watchBodyUndo.
  ///
  /// In en, this message translates to:
  /// **'A short video, usually under half a minute. Then your last match is undone.'**
  String get watchBodyUndo;

  /// No description provided for @watchBodyContinue.
  ///
  /// In en, this message translates to:
  /// **'A short video, usually under half a minute. Then 6 tiles are cleared from the top.'**
  String get watchBodyContinue;

  /// No description provided for @watchBodyFreeze.
  ///
  /// In en, this message translates to:
  /// **'A short video, usually under half a minute. Then your streak is safe if you miss one day.'**
  String get watchBodyFreeze;

  /// No description provided for @sectionTiles.
  ///
  /// In en, this message translates to:
  /// **'Tiles'**
  String get sectionTiles;

  /// No description provided for @sectionSound.
  ///
  /// In en, this message translates to:
  /// **'Sound and touch'**
  String get sectionSound;

  /// No description provided for @sectionPlay.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get sectionPlay;

  /// No description provided for @sectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and information'**
  String get sectionHelp;

  /// No description provided for @chooseTheme.
  ///
  /// In en, this message translates to:
  /// **'Choose a theme'**
  String get chooseTheme;

  /// No description provided for @adBreakTitle.
  ///
  /// In en, this message translates to:
  /// **'Next board coming up'**
  String get adBreakTitle;

  /// No description provided for @adBreakBody.
  ///
  /// In en, this message translates to:
  /// **'A short ad first. Ads keep the game free.'**
  String get adBreakBody;

  /// No description provided for @freezeReady.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 streak freeze ready} other{{n} streak freezes ready}}'**
  String freezeReady(int n);

  /// No description provided for @protectStreak.
  ///
  /// In en, this message translates to:
  /// **'Protect your streak'**
  String get protectStreak;

  /// No description provided for @reminderOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'A gentle reminder?'**
  String get reminderOfferTitle;

  /// No description provided for @reminderOfferBody.
  ///
  /// In en, this message translates to:
  /// **'We can send one quiet note each day at {time}, when your new board is ready. You can change the time or turn it off in Settings.'**
  String reminderOfferBody(String time);

  /// No description provided for @reminderYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, remind me'**
  String get reminderYes;

  /// No description provided for @reminderNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s board is ready'**
  String get reminderNotifTitle;

  /// No description provided for @reminderNotifBody.
  ///
  /// In en, this message translates to:
  /// **'A fresh board is waiting whenever you like.'**
  String get reminderNotifBody;

  /// No description provided for @reminderNotifBodyStreak.
  ///
  /// In en, this message translates to:
  /// **'A fresh board is waiting. You\'re on a {count}-day streak.'**
  String reminderNotifBodyStreak(int count);

  /// No description provided for @settingsReminderAt.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String settingsReminderAt(String time);

  /// No description provided for @settingsReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsReminderOff;

  /// No description provided for @settingsReminderDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for this app. You can allow them in your device\'s Settings.'**
  String get settingsReminderDenied;

  /// No description provided for @themeEarnDaily.
  ///
  /// In en, this message translates to:
  /// **'Play {n} more daily boards'**
  String themeEarnDaily(int n);

  /// No description provided for @themePremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get themePremium;

  /// No description provided for @themeTryOneBoard.
  ///
  /// In en, this message translates to:
  /// **'Try it for one board'**
  String get themeTryOneBoard;

  /// No description provided for @themeSeePremium.
  ///
  /// In en, this message translates to:
  /// **'See Premium'**
  String get themeSeePremium;

  /// No description provided for @themeLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} is part of Premium'**
  String themeLockedTitle(String name);

  /// No description provided for @themeLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Try it on your next board for a short video, or get Premium to keep every theme.'**
  String get themeLockedBody;

  /// No description provided for @themeEarnTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} opens as you play'**
  String themeEarnTitle(String name);

  /// No description provided for @themeEarnBody.
  ///
  /// In en, this message translates to:
  /// **'Finish {n} more daily boards, on any days, and it\'s yours for good.'**
  String themeEarnBody(int n);

  /// No description provided for @watchTitleTheme.
  ///
  /// In en, this message translates to:
  /// **'Watch a short video to try this theme?'**
  String get watchTitleTheme;

  /// No description provided for @watchBodyTheme.
  ///
  /// In en, this message translates to:
  /// **'A short video, usually under half a minute. Then your next board uses this theme.'**
  String get watchBodyTheme;

  /// No description provided for @shopTitle.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get shopTitle;

  /// No description provided for @shopPremiumLine1.
  ///
  /// In en, this message translates to:
  /// **'No banners or between-board ads'**
  String get shopPremiumLine1;

  /// No description provided for @shopPremiumLine2.
  ///
  /// In en, this message translates to:
  /// **'Every theme, including new ones as they join'**
  String get shopPremiumLine2;

  /// No description provided for @shopPremiumLine3.
  ///
  /// In en, this message translates to:
  /// **'One-time purchase. Optional videos for more hints stay.'**
  String get shopPremiumLine3;

  /// No description provided for @shopBuy.
  ///
  /// In en, this message translates to:
  /// **'Get Premium for {price}'**
  String shopBuy(String price);

  /// No description provided for @shopOwned.
  ///
  /// In en, this message translates to:
  /// **'You have Premium. Thank you!'**
  String get shopOwned;

  /// No description provided for @shopRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get shopRestore;

  /// No description provided for @shopUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The store isn\'t available right now. Please try again later.'**
  String get shopUnavailable;

  /// No description provided for @shopFailed.
  ///
  /// In en, this message translates to:
  /// **'The purchase didn\'t go through. You have not been charged.'**
  String get shopFailed;

  /// No description provided for @settingsPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get settingsPremium;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @shopPremiumLineHint.
  ///
  /// In en, this message translates to:
  /// **'One extra free hint on every board'**
  String get shopPremiumLineHint;

  /// No description provided for @settingsAppIcon.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get settingsAppIcon;

  /// No description provided for @iconBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get iconBlue;

  /// No description provided for @iconSage.
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get iconSage;

  /// No description provided for @iconRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get iconRed;

  /// No description provided for @iconNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get iconNight;

  /// No description provided for @shopPremiumLineIcons.
  ///
  /// In en, this message translates to:
  /// **'Extra app icons for your home screen'**
  String get shopPremiumLineIcons;

  /// No description provided for @shopHeadline.
  ///
  /// In en, this message translates to:
  /// **'Every board, no interruptions'**
  String get shopHeadline;

  /// No description provided for @reportAdSubject.
  ///
  /// In en, this message translates to:
  /// **'Report an ad'**
  String get reportAdSubject;

  /// No description provided for @reportAdBody.
  ///
  /// In en, this message translates to:
  /// **'Please tell us what was wrong with the ad (what it showed, and roughly when):\n\n\n\nRecent ads (helps us find it):\n{ads}'**
  String reportAdBody(String ads);

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Your progress'**
  String get progressTitle;

  /// No description provided for @progressWon.
  ///
  /// In en, this message translates to:
  /// **'Boards won'**
  String get progressWon;

  /// No description provided for @progressLevel.
  ///
  /// In en, this message translates to:
  /// **'Current level'**
  String get progressLevel;

  /// No description provided for @progressDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily boards done'**
  String get progressDaily;

  /// No description provided for @progressWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly boards done'**
  String get progressWeekly;

  /// No description provided for @progressStreak.
  ///
  /// In en, this message translates to:
  /// **'Days in a row now'**
  String get progressStreak;

  /// No description provided for @progressBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Longest streak'**
  String get progressBestStreak;

  /// No description provided for @progressBestTimes.
  ///
  /// In en, this message translates to:
  /// **'Best times'**
  String get progressBestTimes;

  /// No description provided for @progressBestDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily board'**
  String get progressBestDaily;

  /// No description provided for @progressBestWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly board'**
  String get progressBestWeekly;

  /// No description provided for @progressBestTiles.
  ///
  /// In en, this message translates to:
  /// **'{n}-tile boards'**
  String progressBestTiles(int n);

  /// No description provided for @progressNoTimes.
  ///
  /// In en, this message translates to:
  /// **'Finish a board to see your best times here.'**
  String get progressNoTimes;

  /// No description provided for @progressNextTheme.
  ///
  /// In en, this message translates to:
  /// **'{name} opens in {n} more daily boards'**
  String progressNextTheme(String name, int n);

  /// No description provided for @progressCardBody.
  ///
  /// In en, this message translates to:
  /// **'Boards won, best times and streaks'**
  String get progressCardBody;

  /// No description provided for @styleNumbers.
  ///
  /// In en, this message translates to:
  /// **'Big numbers'**
  String get styleNumbers;

  /// No description provided for @winMilestone.
  ///
  /// In en, this message translates to:
  /// **'That\'s your {n}th board won.'**
  String winMilestone(int n);

  /// No description provided for @winMilestoneFirst.
  ///
  /// In en, this message translates to:
  /// **'Your first board won. Welcome!'**
  String get winMilestoneFirst;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
