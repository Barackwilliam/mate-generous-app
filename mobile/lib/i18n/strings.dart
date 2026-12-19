/// Every word the app shows, in Swahili and English.
///
/// Content (devotionals) stays in the language it was written in; only the
/// app's own labels switch. Use `context.s.<word>` from widgets.
class S {
  const S(this.lang);
  final String lang;

  bool get en => lang == 'en';
  String _(String sw, String english) => en ? english : sw;

  // Navigation
  String get home => _('Nyumbani', 'Home');
  String get explore => _('Makundi', 'Explore');
  String get listen => _('Sikiliza', 'Listen');
  String get library => _('Maktaba', 'Library');
  String get mainMenu => _('Menyu kuu', 'Main menu');
  String get language => _('Lugha', 'Language');
  String get appLanguage => _('Lugha ya app', 'App language');
  String get back => _('Rudi', 'Back');

  // Greetings and dates
  String greeting(int hour) => hour < 12
      ? _('Habari za asubuhi', 'Good morning')
      : hour < 16
          ? _('Habari za mchana', 'Good afternoon')
          : _('Habari za jioni', 'Good evening');
  String get welcome => _('Karibu', 'Welcome');

  static const _daysSw = ['Jumatatu', 'Jumanne', 'Jumatano', 'Alhamisi', 'Ijumaa', 'Jumamosi', 'Jumapili'];
  static const _daysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _monthsSw = ['Januari', 'Februari', 'Machi', 'Aprili', 'Mei', 'Juni', 'Julai', 'Agosti', 'Septemba', 'Oktoba', 'Novemba', 'Desemba'];
  static const _monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  static const _monShortSw = ['JAN', 'FEB', 'MAC', 'APR', 'MEI', 'JUN', 'JUL', 'AGO', 'SEP', 'OKT', 'NOV', 'DES'];
  static const _monShortEn = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  String longDate(DateTime d) =>
      '${(en ? _daysEn : _daysSw)[d.weekday - 1]}, ${d.day} ${(en ? _monthsEn : _monthsSw)[d.month - 1]}';
  String fullDate(DateTime d) => '${d.day} ${(en ? _monthsEn : _monthsSw)[d.month - 1]} ${d.year}';
  String monthShort(DateTime d) => (en ? _monShortEn : _monShortSw)[d.month - 1];
  String get today => _('LEO', 'TODAY');

  // Home
  String get tonightBadge => _('UJUMBE WA USIKU HUU', "TONIGHT'S MESSAGE");
  String read(int? minutes) => minutes == null ? _('Soma', 'Read') : _('Soma · dk $minutes', 'Read · $minutes min');
  String listenFor(String? time) => time == null ? listen : '$listen · $time';
  String get continueReading => _('ENDELEA', 'CONTINUE');
  String get discover => _('Gundua', 'Discover');
  String get wordOfToday => _('Neno la Leo', 'Word for Today');
  String get readMessage => _('Soma ujumbe', 'Read the message');
  String get fromThePastor => _('Kutoka kwa Mchungaji', 'From the pastor');
  String get meetThePastor => _('Mfahamu mchungaji na huduma yetu', 'Meet the pastor and our ministry');
  String dayAndDate(DateTime d) =>
      '${(en ? _daysEn : _daysSw)[d.weekday - 1]} | ${d.day} ${(en ? _monthsEn : _monthsSw)[d.month - 1]} ${d.year}';
  String get seeAll => _('Yote', 'See all');
  String get emptyHome => _('Jumbe zitaonekana hapa hivi karibuni.', 'Messages will appear here soon.');
  /// Home rows: in Swahili the admin's own title; in English the standard name.
  String section(String kind, String adminTitle) {
    if (!en) return adminTitle;
    return switch (kind) {
      'latest' => 'Latest messages',
      'featured' => 'Recommended for you',
      'series_list' => 'Popular series',
      'audio' => 'Listen',
      _ => adminTitle,
    };
  }

  String items(int n) => _('jumbe $n', '$n messages');

  // Search
  String get search => _('Tafuta', 'Search');
  String get searchHint => _('Andiko, mada, series au mwandishi', 'Scripture, topic, series or author');
  String get cancel => _('Ghairi', 'Cancel');
  String get all => _('Zote', 'All');
  String get devotionals => _('Ibada', 'Devotionals');
  String get sermons => _('Mahubiri', 'Sermons');
  String get audio => _('Sauti', 'Audio');
  String get articles => _('Makala', 'Articles');
  String get searchStart => _('Andika angalau herufi mbili. Mfano: “Zaburi 23” au “msamaha”.',
      'Type at least two letters, for example “Psalm 23” or “forgiveness”.');
  String get noResults => _('Hakuna kilichopatikana.', 'Nothing found.');
  String get popularTopics => _('Mada maarufu', 'Popular topics');

  // Reader
  String get bookmark => _('Hifadhi', 'Save');
  String get favourite => _('Pendwa', 'Favourite');
  String get share => _('Shiriki', 'Share');
  String get textAndLook => _('Maandishi na mwonekano', 'Text and appearance');
  String get textSize => _('Ukubwa wa maandishi', 'Text size');
  String get appearance => _('Mwonekano', 'Appearance');
  String get dark => _('Usiku', 'Dark');
  String get light => _('Mchana', 'Light');
  String get system => _('Simu', 'System');
  String get application => _('Matumizi ya vitendo', 'Practical application');
  String get prayer => _('Sala', 'Prayer');
  String get previous => _('Kilichotangulia', 'Previous');
  String get next => _('Kinachofuata', 'Next');
  String minutes(int m) => _('dk $m', '$m min');
  String minRead(int m) => _('dk $m kusoma', '$m min read');
  String get readMoreOn => _('Soma zaidi kwenye Kesha la Usiku', 'Read more on Kesha la Usiku');
  String get membersOnly => _('Ujumbe huu ni kwa wanachama.', 'This message is for members.');
  String get premiumOnly => _('Ujumbe huu ni kwa wanachama wa Premium.', 'This message is for Premium members.');
  String get joinToRead => _('Wanachama wanasoma ujumbe kamili, sala na kusikiliza sauti. Ingia kwa akaunti yako ya uanachama.',
      'Members read the full message and prayer, and can listen. Sign in with your member account.');
  String get joinNow => _('Angalia', 'View');
  String get signInOrUp => _('Ingia au jisajili', 'Sign in or register');

  // Listen
  String get nowPlayingFrom => _('INACHEZA KUTOKA', 'PLAYING FROM');
  String get upNext => _('KINAFUATA', 'UP NEXT');
  String get speed => _('Kasi ya kucheza', 'Playback speed');
  String get rewind15 => _('Rudi nyuma sekunde 15', 'Back 15 seconds');
  String get forward15 => _('Songa mbele sekunde 15', 'Forward 15 seconds');
  String get play => _('Cheza', 'Play');
  String get pause => _('Simamisha', 'Pause');
  String get nextEpisode => _('Kipindi kijacho', 'Next episode');
  String get prevEpisode => _('Kipindi kilichopita', 'Previous episode');
  String get close => _('Funga', 'Close');
  String get audioMessages => _('Jumbe za kusikiliza', 'Audio messages');
  String get noAudio => _('Jumbe za sauti zitaonekana hapa zikiwekwa.', 'Audio messages will appear here once added.');
  String get audioFailed => _('Imeshindikana kucheza sauti.', 'Could not play the audio.');
  String get audioNeedsNet => _('Audio hii bado haijapakuliwa. Washa intaneti ili uisikilize.',
      'This audio is not downloaded yet. Turn on the internet to listen.');
  String get savedOnPhone => _('Iko kwenye simu', 'On your phone');
  String audioDownloading(int left) => _('Inapakua audio $left ili uzisikilize hata bila mtandao…',
      'Downloading $left audio so you can listen offline…');
  String audioMissingOffline(int n) => _(
      n == 1 ? 'Audio 1 bado haijapakuliwa. Washa intaneti ili ipakuliwe.' : 'Audio $n bado hazijapakuliwa. Washa intaneti ili zipakuliwe.',
      n == 1 ? '1 audio is not downloaded yet. Turn on the internet to download it.' : '$n audio are not downloaded yet. Turn on the internet to download them.');
  String get turnOnInternet => _('Washa intaneti', 'Turn on the internet');
  String get firstDownloadNeedsNet => _(
      'App inahitaji intaneti ili kupakua jumbe na audio. Zikishapakuliwa, utasoma na kusikiliza hata bila mtandao.',
      'The app needs the internet to download messages and audio. Once downloaded, you can read and listen offline.');

  // Library
  String get myLibrary => _('Maktaba Yangu', 'My Library');
  String get streak => _('Usiku mfululizo', 'Nights in a row');
  String get completed => _('Jumbe ulizosoma', 'Messages read');
  String get saved => _('Ulizohifadhi', 'Saved');
  String get history => _('Historia', 'History');
  String get mine => _('Vyangu', 'Mine');
  String get finished => _('Umemaliza', 'Finished');
  String get libraryGuest => _('Ingia ili kuhifadhi jumbe, kuona historia yako na kuendelea ulipoishia.',
      'Sign in to save messages, see your history and continue where you left off.');
  String get emptyHistory => _('Ukianza kusoma, historia itaonekana hapa.', 'Your reading history will appear here.');
  String get emptySaved => _('Bado hujahifadhi ujumbe wowote.', 'You have not saved anything yet.');
  String get emptyFavourites => _('Bado huna jumbe pendwa.', 'No favourites yet.');
  String get emptyOwned => _('Vitabu na rasilimali ulizonunua vitaonekana hapa.', 'Books and resources you buy will appear here.');

  // Plans
  String get plansTitle => _('Kila usiku, ujumbe kamili.', 'Every night, the full message.');
  String get plansIntro => _('Fungua ibada zote, sauti, series na maktaba nzima. Usajili ukiisha, vitabu ulivyonunua vinabaki vyako.',
      'Unlock every devotional, audio, series and the whole library. If your plan ends, the books you bought stay yours.');
  String days(int d) => _('Siku $d', '$d days');
  String get payWith => _('LIPA KWA', 'PAY WITH');

  // Account
  String get account => _('Akaunti', 'Account');
  String get editProfile => _('Hariri wasifu', 'Edit profile');
  String get fullName => _('Jina kamili', 'Full name');
  String get phoneOptional => _('Namba ya simu (hiari)', 'Phone number (optional)');
  String get save => _('Hifadhi', 'Save');
  String get freePlan => _('Mpango wa bure', 'Free plan');
  String get freePlanSub => _('Jumbe za bure ziko wazi kwako', 'Free messages are open to you');
  String planUntil(String date) => _('Inaisha $date', 'Ends $date');
  String get active => _('Hai', 'Active');
  String get manage => _('Simamia', 'Manage');
  String get signOut => _('Toka', 'Sign out');
  String get openSourceFonts => _('Fonti: Lora na Plus Jakarta Sans (SIL OFL)', 'Fonts: Lora and Plus Jakarta Sans (SIL OFL)');

  // Auth
  String get signIn => _('Ingia', 'Sign in');
  String get register => _('Jisajili', 'Register');
  String get welcomeBack => _('Karibu tena', 'Welcome back');
  String get welcomeBackSub => _('Endelea ulipoishia usiku wa jana.', 'Pick up where you left off last night.');
  String get createAccount => _('Fungua akaunti', 'Create an account');
  String get createAccountSub => _('Hifadhi jumbe na uendelee kwenye simu yoyote.', 'Save messages and continue on any phone.');
  String get emailOrPhone => _('Barua pepe au namba ya simu', 'Email or phone number');
  String get email => _('Barua pepe', 'Email');
  String get password => _('Nenosiri', 'Password');
  String get passwordHelp => _('Angalau herufi 8, isiwe namba tu', 'At least 8 characters, not only numbers');
  String get required => _('Tafadhali jaza hapa', 'Please fill this in');
  String get badEmail => _('Weka barua pepe sahihi', 'Enter a valid email');
  String get shortPassword => _('Angalau herufi 8', 'At least 8 characters');
  String get continueAsGuest => _('Endelea kama mgeni', 'Continue as a guest');
  String get or => _('au', 'or');
  String get noAccount => _('Huna akaunti?', 'No account?');
  String get registerFree => _('Jisajili bure', 'Register free');
  String get haveAccount => _('Tayari una akaunti?', 'Already have an account?');
  String get showPassword => _('Onyesha nenosiri', 'Show password');

  // Template additions
  String get nothingYet => _('Bado hakuna ujumbe', 'No messages yet');
  String get loadingTitle => _('Inapakia maudhui...', 'Loading content...');
  String get pleaseWait => _('Tafadhali subiri kidogo.', 'Please wait a moment.');
  String get backHome => _('Rudi Nyumbani', 'Back home');
  String get tagline => _('Kua katika Imani,\nIshi kwa Kusudi.', 'Grow in Faith,\nLive in Purpose.');
  String get splashVerse => _('“Neno lako ni taa ya miguu yangu,\nNa mwanga wa njia yangu.”', '“Thy word is a lamp unto my feet,\nand a light unto my path.”');
  String get splashVerseRef => _('ZABURI 119:105', 'PSALM 119:105');
  String get byPastor => _('NA PASTOR MAKORE', 'WITH PASTOR MAKORE');
  // ---- Nightly reminder
  String get reminderTitle => 'Kesha la Usiku';
  String get reminderChannel => _('Ukumbusho wa Kesha', 'Kesha reminder');
  List<String> get reminderBodies => en
      ? const [
          "Tonight's message is ready. Spend a few quiet minutes with God before you sleep.",
          "God's Word is waiting for you tonight. Open today's Kesha.",
          'End your day in prayer. Tonight\'s devotional is ready.',
          '"Thy word is a lamp unto my feet." Read tonight\'s message.',
          'Rest in the heart of God. A new Kesha message is waiting for you.',
          'Before the day closes, let His Word speak to you. Tonight\'s Kesha is here.',
          'Your nightly time with God: the message for today is ready.',
        ]
      : const [
          'Ujumbe wa leo uko tayari. Tenga dakika chache na Mungu kabla ya kulala.',
          'Neno la Mungu linakusubiri usiku huu. Fungua Kesha la leo.',
          'Maliza siku yako kwa maombi. Ibada ya usiku huu iko tayari.',
          '"Neno lako ni taa ya miguu yangu." Soma ujumbe wa usiku huu.',
          'Pumzika moyoni mwa Mungu. Ujumbe mpya wa Kesha unakungoja.',
          'Kabla siku haijaisha, acha Neno lake liseme nawe. Kesha la leo limefika.',
          'Muda wako wa usiku na Mungu: ujumbe wa leo uko tayari.',
        ];
  String get reminder => _('Ukumbusho wa kila usiku', 'Nightly reminder');
  String reminderAt(String time) => _('Kila siku saa $time', 'Every day at $time');
  String get reminderOff => _('Umezimwa', 'Off');
  String get changeTime => _('Badili muda', 'Change time');
  String get notificationsBlocked =>
      _('Notification zimezuiwa. Ziruhusu kwenye Mipangilio ya simu → Programu → Kesha la Usiku.',
          'Notifications are blocked. Allow them in phone Settings → Apps → Kesha la Usiku.');

  // ---- Delete account
  String get deleteAccount => _('Futa akaunti', 'Delete account');
  String get deleteAccountBody => _(
      'Jina, email, namba ya simu, ulichohifadhi na historia ya kusoma vitafutwa kabisa. Kumbukumbu za malipo hubaki bila jina lako kwa sababu za kisheria. Usajili uliobaki hautarudishwa.',
      'Your name, email, phone number, saved items and reading history will be deleted for good. Payment records are kept without your name for legal reasons. Any remaining subscription is not refunded.');
  String get enterPasswordToConfirm => _('Weka nenosiri lako kuthibitisha', 'Enter your password to confirm');
  String get deleteForever => _('Futa kabisa', 'Delete for good');
  String get accountDeleted => _('Akaunti yako imefutwa. Mungu akubariki.', 'Your account has been deleted. God bless you.');

  String get libraryLine => _('Maktaba ya Kikristo ya Kidijitali', 'Christian Digital Library');
  String get exploreMore => _('Gundua Zaidi', 'Explore more');
  String get otherResults => _('Matokeo mengine', 'Other results');
  String get searchContent => _('Tafuta maudhui...', 'Search content...');
  String get nights => _('Usiku', 'Nights');
  String get lessons => _('Mafundisho', 'Read');
  String get favourites => _('Vipendwa', 'Favourites');
  String get myBooks => _('Vitabu Vyangu', 'My Books');
  String get booksAndSeries => _('Vitabu na Series', 'Books & Series');
  String get seeAllArrow => _('Ona Zote', 'See all');
  String get settings => _('Mipangilio', 'Settings');
  String get upNextShort => _('Ijayo', 'Up next');
  String get perkPremium => _('Maktaba ya mahubiri (Premium)', 'The sermon library (Premium)');
  String get perkAllMessages => _('Jumbe zote za Kesha la Usiku, za leo na za nyuma', 'Every Kesha la Usiku message, today\'s and past ones');
  String get perkAudio => _('Kusikiliza jumbe kwa sauti', 'Listen to messages as audio');
  String get perkShare => _('Kushiriki jumbe na marafiki', 'Share messages with friends');
  String get membershipTitle => _('Uanachama wa Kesha la Usiku', 'Kesha la Usiku membership');
  String get membershipSub => _('Wanachama wanafungua:', 'Members can open:');
  String get freeTrial => _('Mwezi wa bure', 'Free first month');
  String trialDaysLeft(int days) => _(
      days == 1 ? 'Siku 1 ya bure imebaki. Unasoma jumbe zote, hata za premium.' : 'Siku $days za bure zimebaki. Unasoma jumbe zote, hata za premium.',
      days == 1 ? '1 free day left. You can read every message, premium too.' : '$days free days left. You can read every message, premium too.');
  String get trialOnSignUp => _('Fungua akaunti upate mwezi mmoja wa bure wa kusoma jumbe zote.',
      'Create an account and read every message free for a month.');
  String get membershipSignInTitle => _('Tayari ni mwanachama?', 'Already a member?');
  String get membershipSignInBody => _('Ingia kwa akaunti yako ili kufungua jumbe zote kwenye simu hii.',
      'Sign in with your account to open every message on this phone.');
  String get membershipNone => _('Huna uanachama hai kwa sasa', 'No active membership right now');
  String get membershipNoneBody => _('Jumbe za bure ziko wazi kwako. Uanachama ukiwashwa kwenye akaunti hii, jumbe zote zitafunguka hapa zenyewe.',
      'Free messages are open to you. When a membership is active on this account, every message opens here automatically.');
  String get membershipActive => _('Uanachama wako uko hai.', 'Your membership is active.');
  String get checkAgain => _('Angalia tena', 'Check again');
  String get privacyPolicy => _('Sera ya Faragha', 'Privacy policy');
  String get agreePrivacy => _('Kwa kujisajili, unakubali', 'By registering, you agree to the');
  String get linkCopied => _('Kiungo kimenakiliwa', 'Link copied');
  String get aboutUs => _('Kuhusu Sisi', 'About us');
  String get pastorBadge => _('MCHUNGAJI', 'PASTOR');
  String get ourStory => _('Hadithi Yetu', 'Our Story');
  String get ourVision => _('Maono Yetu', 'Our Vision');
  String get whatWeDo => _('Tunachofanya', 'What We Do');
  String get contactUs => _('Wasiliana Nasi', 'Contact Us');
  String get phone => _('Simu', 'Phone');
  String get whatsapp => _('WhatsApp', 'WhatsApp');
  String get location => _('Mahali', 'Location');
  String get copied => _('Imenakiliwa', 'Copied');
  String get joinNowArrow => _('Uanachama wangu', 'My membership');
  String get continueBtn => _('Endelea', 'Continue');
  String get signInToContinue => _('Ingia ili kuendelea', 'Sign in to continue');
  String get welcomeBang => _('Karibu tena!', 'Welcome back!');
  String get createAccountShort => _('Sajili Akaunti', 'Create account');
  String get forgotPassword => _('Umesahau Nenosiri?', 'Forgot password?');
  String get resetTitle => _('Badilisha nenosiri', 'Reset password');
  String get resetIntro => _('Andika barua pepe au namba ya simu uliyosajili. Tutatuma namba ya siri ya tarakimu 6 kwenye barua pepe yako.',
      'Enter the email or phone number you registered with. We will email you a 6-digit code.');
  String get sendCode => _('Tuma namba', 'Send code');
  String get codeSent => _('Kama akaunti ipo, tumetuma namba kwenye barua pepe yake. Angalia pia folda ya Spam.',
      'If the account exists, we emailed a code to it. Check your spam folder too.');
  String get code => _('Namba ya siri (tarakimu 6)', '6-digit code');
  String get newPassword => _('Nenosiri jipya', 'New password');
  String get setPassword => _('Badilisha na uingie', 'Reset and sign in');
  String get sixDigits => _('Weka tarakimu 6', 'Enter 6 digits');
  String get readerLook => _('Mwonekano wa kusoma', 'Reading look');
  String get syncedOffline => _('Unatumia nakala iliyohifadhiwa kwenye simu.', 'Showing the copy saved on your phone.');

  // Header, menu and sharing
  String get appTitle => 'KESHA LA USIKU';
  String get menu => _('Menyu', 'Menu');
  String get accountSettings => _('Akaunti na Mipangilio', 'Account & Settings');
  String get joinPremium => _('Uanachama', 'Membership');
  String get guest => _('Mgeni', 'Guest');
  String get shareLockedTitle => _('Kushiriki ni huduma ya wanachama', 'Sharing is for members');
  String get shareLockedBody => _('Wanachama wanaweza kushiriki jumbe na marafiki kupitia WhatsApp, Facebook na mitandao mingine.',
      'Members can share messages with friends on WhatsApp, Facebook and other apps.');
  String get shareSignIn => _('Ingia kwa akaunti yako ya uanachama ili kushiriki jumbe na marafiki zako.',
      'Sign in with your member account to share messages with your friends.');

  // Errors
  String get retry => _('Jaribu tena', 'Try again');
  String get offline => _('Hakuna mtandao. Jaribu tena.', 'No connection. Please try again.');
  String get serverWakingTitle => _('Seva inaamka', 'The server is waking up');
  String get serverWaking => _('Intaneti yako iko sawa; seva yetu ilikuwa imelala. Tunajaribu tena wenyewe, subiri kidogo.',
      'Your internet is fine; our server was asleep. We are trying again for you, please wait a moment.');
  String get slow => _('Seva inachelewa kujibu. Jaribu tena baada ya muda mfupi.',
      'The server is slow to respond. Try again in a moment.');
}
