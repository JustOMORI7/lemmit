import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('fr'),
    Locale('ja'),
    Locale('tr')
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get signedOut;

  /// No description provided for @switchText.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get switchText;

  /// No description provided for @resetText.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetText;

  /// No description provided for @deleteText.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteText;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discover;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @createPost.
  ///
  /// In en, this message translates to:
  /// **'Create post'**
  String get createPost;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @inbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inbox;

  /// No description provided for @savedPosts.
  ///
  /// In en, this message translates to:
  /// **'Saved posts'**
  String get savedPosts;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @browseCommunities.
  ///
  /// In en, this message translates to:
  /// **'Browse communities'**
  String get browseCommunities;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @browsingAnonymously.
  ///
  /// In en, this message translates to:
  /// **'Browsing anonymously'**
  String get browsingAnonymously;

  /// No description provided for @tapToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Tap to sign in'**
  String get tapToSignIn;

  /// No description provided for @removeTokenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the session token from this device'**
  String get removeTokenSubtitle;

  /// No description provided for @instance.
  ///
  /// In en, this message translates to:
  /// **'Instance'**
  String get instance;

  /// No description provided for @noInstance.
  ///
  /// In en, this message translates to:
  /// **'No instance'**
  String get noInstance;

  /// No description provided for @noInstanceConnected.
  ///
  /// In en, this message translates to:
  /// **'No instance connected'**
  String get noInstanceConnected;

  /// No description provided for @notConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get notConnected;

  /// No description provided for @switchInstance.
  ///
  /// In en, this message translates to:
  /// **'Switch instance'**
  String get switchInstance;

  /// No description provided for @changingInstanceClears.
  ///
  /// In en, this message translates to:
  /// **'Changing instance clears your current session'**
  String get changingInstanceClears;

  /// No description provided for @instanceAddress.
  ///
  /// In en, this message translates to:
  /// **'Instance address'**
  String get instanceAddress;

  /// No description provided for @openInstanceWebsite.
  ///
  /// In en, this message translates to:
  /// **'Open instance website'**
  String get openInstanceWebsite;

  /// No description provided for @couldNotOpenSite.
  ///
  /// In en, this message translates to:
  /// **'Could not open the instance website.'**
  String get couldNotOpenSite;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @feedAndContent.
  ///
  /// In en, this message translates to:
  /// **'Feed & content'**
  String get feedAndContent;

  /// No description provided for @gestures.
  ///
  /// In en, this message translates to:
  /// **'Gestures'**
  String get gestures;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @dataAndPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Data & privacy'**
  String get dataAndPrivacy;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @chooseTheme.
  ///
  /// In en, this message translates to:
  /// **'Choose a theme'**
  String get chooseTheme;

  /// No description provided for @remmyThemes.
  ///
  /// In en, this message translates to:
  /// **'Remmy themes'**
  String get remmyThemes;

  /// No description provided for @material3.
  ///
  /// In en, this message translates to:
  /// **'Material 3'**
  String get material3;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accentColor;

  /// No description provided for @usesThemeAccent.
  ///
  /// In en, this message translates to:
  /// **'Uses the theme accent'**
  String get usesThemeAccent;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @compactCards.
  ///
  /// In en, this message translates to:
  /// **'Compact cards'**
  String get compactCards;

  /// No description provided for @compactCardsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show shorter previews in feeds'**
  String get compactCardsSubtitle;

  /// No description provided for @rememberTab.
  ///
  /// In en, this message translates to:
  /// **'Remember last tab'**
  String get rememberTab;

  /// No description provided for @rememberTabSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reopen the tab you used last'**
  String get rememberTabSubtitle;

  /// No description provided for @haptics.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get haptics;

  /// No description provided for @hapticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Vibrate briefly on vote and save'**
  String get hapticsSubtitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @feedDefaultsListing.
  ///
  /// In en, this message translates to:
  /// **'Default listing'**
  String get feedDefaultsListing;

  /// No description provided for @defaultListingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Feed shown when Home opens'**
  String get defaultListingSubtitle;

  /// No description provided for @postSorting.
  ///
  /// In en, this message translates to:
  /// **'Post sorting'**
  String get postSorting;

  /// No description provided for @defaultSortFeeds.
  ///
  /// In en, this message translates to:
  /// **'Default sort for feeds'**
  String get defaultSortFeeds;

  /// No description provided for @commentSorting.
  ///
  /// In en, this message translates to:
  /// **'Comment sorting'**
  String get commentSorting;

  /// No description provided for @defaultSortDiscussions.
  ///
  /// In en, this message translates to:
  /// **'Default sort for discussions'**
  String get defaultSortDiscussions;

  /// No description provided for @sensitiveContent.
  ///
  /// In en, this message translates to:
  /// **'Sensitive content'**
  String get sensitiveContent;

  /// No description provided for @blurImages.
  ///
  /// In en, this message translates to:
  /// **'Blur images'**
  String get blurImages;

  /// No description provided for @blurImagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blur post media until you tap it'**
  String get blurImagesSubtitle;

  /// No description provided for @loadFeedImages.
  ///
  /// In en, this message translates to:
  /// **'Load feed images'**
  String get loadFeedImages;

  /// No description provided for @postImageHeight.
  ///
  /// In en, this message translates to:
  /// **'Post image height'**
  String get postImageHeight;

  /// No description provided for @inlineMarkdownImages.
  ///
  /// In en, this message translates to:
  /// **'Inline markdown images'**
  String get inlineMarkdownImages;

  /// No description provided for @inlineMarkdownImagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Load images written in post and comment text'**
  String get inlineMarkdownImagesSubtitle;

  /// No description provided for @swipeActions.
  ///
  /// In en, this message translates to:
  /// **'Swipe actions'**
  String get swipeActions;

  /// No description provided for @swipeActionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe posts and comments for quick actions'**
  String get swipeActionsSubtitle;

  /// No description provided for @swipeRightPosts.
  ///
  /// In en, this message translates to:
  /// **'Swipe right on posts'**
  String get swipeRightPosts;

  /// No description provided for @swipeRightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Action when swiping a post right'**
  String get swipeRightSubtitle;

  /// No description provided for @swipeLeftPosts.
  ///
  /// In en, this message translates to:
  /// **'Swipe left on posts'**
  String get swipeLeftPosts;

  /// No description provided for @swipeLeftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Action when swiping a post left'**
  String get swipeLeftSubtitle;

  /// No description provided for @longSwipeRight.
  ///
  /// In en, this message translates to:
  /// **'Long swipe right'**
  String get longSwipeRight;

  /// No description provided for @longSwipeRightPosts.
  ///
  /// In en, this message translates to:
  /// **'Long swipe right on posts'**
  String get longSwipeRightPosts;

  /// No description provided for @longSwipeRightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Action past the heavy threshold, swiping right'**
  String get longSwipeRightSubtitle;

  /// No description provided for @longSwipeLeft.
  ///
  /// In en, this message translates to:
  /// **'Long swipe left'**
  String get longSwipeLeft;

  /// No description provided for @longSwipeLeftPosts.
  ///
  /// In en, this message translates to:
  /// **'Long swipe left on posts'**
  String get longSwipeLeftPosts;

  /// No description provided for @longSwipeLeftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Action past the heavy threshold, swiping left'**
  String get longSwipeLeftSubtitle;

  /// No description provided for @lightSwipeDistance.
  ///
  /// In en, this message translates to:
  /// **'Light swipe distance'**
  String get lightSwipeDistance;

  /// No description provided for @heavySwipeDistance.
  ///
  /// In en, this message translates to:
  /// **'Heavy swipe distance'**
  String get heavySwipeDistance;

  /// No description provided for @backgroundCheckInterval.
  ///
  /// In en, this message translates to:
  /// **'Background check interval'**
  String get backgroundCheckInterval;

  /// No description provided for @backgroundCheckSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How often remmy checks for new activity'**
  String get backgroundCheckSubtitle;

  /// No description provided for @notifReplies.
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get notifReplies;

  /// No description provided for @notifRepliesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Someone replied to your comment'**
  String get notifRepliesSubtitle;

  /// No description provided for @notifMentions.
  ///
  /// In en, this message translates to:
  /// **'Mentions'**
  String get notifMentions;

  /// No description provided for @notifMentionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Someone mentioned you'**
  String get notifMentionsSubtitle;

  /// No description provided for @notifMessages.
  ///
  /// In en, this message translates to:
  /// **'Private messages'**
  String get notifMessages;

  /// No description provided for @notifMessagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'New chat messages'**
  String get notifMessagesSubtitle;

  /// No description provided for @unifiedPush.
  ///
  /// In en, this message translates to:
  /// **'UnifiedPush'**
  String get unifiedPush;

  /// No description provided for @pushEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Push endpoint'**
  String get pushEndpoint;

  /// No description provided for @endpointCopied.
  ///
  /// In en, this message translates to:
  /// **'Endpoint copied'**
  String get endpointCopied;

  /// No description provided for @registerDistributor.
  ///
  /// In en, this message translates to:
  /// **'Register with distributor'**
  String get registerDistributor;

  /// No description provided for @noDistributor.
  ///
  /// In en, this message translates to:
  /// **'No distributor selected yet'**
  String get noDistributor;

  /// No description provided for @pushGateway.
  ///
  /// In en, this message translates to:
  /// **'Push gateway'**
  String get pushGateway;

  /// No description provided for @optionalGateway.
  ///
  /// In en, this message translates to:
  /// **'Optional self-hosted gateway URL'**
  String get optionalGateway;

  /// No description provided for @testNotification.
  ///
  /// In en, this message translates to:
  /// **'Send test notification'**
  String get testNotification;

  /// No description provided for @testNotificationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify notifications are working'**
  String get testNotificationSubtitle;

  /// No description provided for @downloadFolder.
  ///
  /// In en, this message translates to:
  /// **'Download folder'**
  String get downloadFolder;

  /// No description provided for @folderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderName;

  /// No description provided for @clearCachedData.
  ///
  /// In en, this message translates to:
  /// **'Clear cached data'**
  String get clearCachedData;

  /// No description provided for @clearCachedDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Community lists plus downloaded images'**
  String get clearCachedDataSubtitle;

  /// No description provided for @cachedDataCleared.
  ///
  /// In en, this message translates to:
  /// **'Cached data cleared'**
  String get cachedDataCleared;

  /// No description provided for @resetSettings.
  ///
  /// In en, this message translates to:
  /// **'Reset settings'**
  String get resetSettings;

  /// No description provided for @resetSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore every appearance and content default'**
  String get resetSettingsSubtitle;

  /// No description provided for @resetQuestion.
  ///
  /// In en, this message translates to:
  /// **'Reset settings?'**
  String get resetQuestion;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Settings reset'**
  String get settingsReset;

  /// No description provided for @sessionStorage.
  ///
  /// In en, this message translates to:
  /// **'Session storage'**
  String get sessionStorage;

  /// No description provided for @sessionStorageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Android Keystore-backed secure storage; passwords are never saved'**
  String get sessionStorageSubtitle;

  /// No description provided for @tracking.
  ///
  /// In en, this message translates to:
  /// **'Tracking'**
  String get tracking;

  /// No description provided for @trackingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No analytics, telemetry or ad SDKs'**
  String get trackingSubtitle;

  /// No description provided for @nativeClientAndroid.
  ///
  /// In en, this message translates to:
  /// **'A native Lemmy client for Android'**
  String get nativeClientAndroid;

  /// No description provided for @apiText.
  ///
  /// In en, this message translates to:
  /// **'API'**
  String get apiText;

  /// No description provided for @lemmyApiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lemmy v3 REST API'**
  String get lemmyApiSubtitle;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @joinedCommunities.
  ///
  /// In en, this message translates to:
  /// **'Joined communities'**
  String get joinedCommunities;

  /// No description provided for @yourCommunities.
  ///
  /// In en, this message translates to:
  /// **'Your communities'**
  String get yourCommunities;

  /// No description provided for @searchYourCommunities.
  ///
  /// In en, this message translates to:
  /// **'Search your communities'**
  String get searchYourCommunities;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @addFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @joinToSeeHere.
  ///
  /// In en, this message translates to:
  /// **'Join communities to see them here.'**
  String get joinToSeeHere;

  /// No description provided for @signInToSeeCommunities.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see the communities you follow.'**
  String get signInToSeeCommunities;

  /// No description provided for @openProfile.
  ///
  /// In en, this message translates to:
  /// **'Open your profile'**
  String get openProfile;

  /// No description provided for @openProfileSettings.
  ///
  /// In en, this message translates to:
  /// **'Open profile and settings'**
  String get openProfileSettings;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternet;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get sessionExpired;

  /// No description provided for @notNowDlg.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNowDlg;

  /// No description provided for @notificationsMasterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notify about replies, mentions and messages'**
  String get notificationsMasterSubtitle;

  /// No description provided for @onlyWhileOpen.
  ///
  /// In en, this message translates to:
  /// **'Only check while the app is open'**
  String get onlyWhileOpen;

  /// No description provided for @androidMin15.
  ///
  /// In en, this message translates to:
  /// **'Android minimum is 15 minutes'**
  String get androidMin15;

  /// No description provided for @everyMinutes.
  ///
  /// In en, this message translates to:
  /// **'Every {minutes} min'**
  String everyMinutes(int minutes);

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @signOutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutQuestion;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'The session token will be removed from this device. Browsing anonymously will still work.'**
  String get signOutBody;

  /// No description provided for @sessionExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'The instance no longer accepts your saved session. Sign in again to keep voting, commenting and messaging.'**
  String get sessionExpiredBody;

  /// No description provided for @switchInstanceBody.
  ///
  /// In en, this message translates to:
  /// **'Changing instance signs you out. Your account and saved token stay tied to the current instance.'**
  String get switchInstanceBody;

  /// No description provided for @switchInstanceClearsBody.
  ///
  /// In en, this message translates to:
  /// **'Changing instance clears your current session'**
  String get switchInstanceClearsBody;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'Theme, text size, feed defaults and content preferences will be restored to their defaults. Your account and instance are kept.'**
  String get resetBody;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Your session token is stored with flutter_secure_storage, backed by the Android Keystore. Your password is used once to sign in and is never written to disk. The app has no analytics, telemetry or ad SDKs, and never loads images embedded in markdown automatically.\n\nNetwork requests go only to the HTTPS instance you selected.'**
  String get privacyBody;

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'remmy is a native Android client for Lemmy, the federated link aggregator and discussion platform.\n\nBuilt with Flutter and the Lemmy v3 API. It supports browsing, searching, voting, commenting, posting, following communities, saved posts, private messages and an inbox for replies and mentions.\n\nSensitive content is hidden by default; you can choose to blur or show it in Settings. No tracking or telemetry.'**
  String get aboutBody;

  /// No description provided for @gatewayBody.
  ///
  /// In en, this message translates to:
  /// **'Optional server that polls your Lemmy account and pushes to your UnifiedPush endpoint. Leave empty to rely on local background polling only.'**
  String get gatewayBody;

  /// No description provided for @gatewayUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Gateway URL'**
  String get gatewayUrlLabel;

  /// No description provided for @downloadFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Media downloads save to the public gallery in this folder: Pictures/<folder> for images and Movies/<folder> for videos, where your gallery apps can find them.'**
  String get downloadFolderBody;

  /// No description provided for @footerNote.
  ///
  /// In en, this message translates to:
  /// **'remmy is an independent client. Content comes from the Lemmy instance you choose. Instance rules and moderation apply.'**
  String get footerNote;

  /// No description provided for @seeAllCommunities.
  ///
  /// In en, this message translates to:
  /// **'See all {count} communities'**
  String seeAllCommunities(int count);

  /// No description provided for @systemLanguage.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemLanguage;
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
      <String>['de', 'en', 'fr', 'ja', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
