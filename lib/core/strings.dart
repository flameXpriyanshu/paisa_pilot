/// Every user-facing string lives here, so changing a word never means
/// hunting through widgets. Texts marked "doc" are the exact microcopy from
/// the UX doc.
///
/// Each string has an English and a Hindi version; [language] picks one.
/// They are getters (not constants) so a language switch shows up on the
/// next build, without restarting the app.
abstract final class Strings {
  /// The interface language: "en" (default) or "hi".
  ///
  /// Set ONLY by LanguageCubit, which also rebuilds every widget after a
  /// change. Tests that set it must reset it to "en" in tearDown.
  static String language = 'en';

  static String _t(String en, String hi) => language == 'hi' ? hi : en;

  /// The assistant's voice: "female" (default) or "male".
  ///
  /// Set ONLY by LanguageCubit (mirroring Settings). Tests that set it must
  /// reset it to "female" in tearDown.
  static String voiceGender = 'female';

  /// For Hindi sentences where the app speaks as itself: Hindi verbs follow
  /// the speaker's gender ("सुन रही हूँ" / "सुन रहा हूँ"), and they must
  /// match the voice that reads them aloud.
  static String _g(String en, String hiFemale, String hiMale) =>
      _t(en, voiceGender == 'male' ? hiMale : hiFemale);

  // The same in both languages, so they stay constants.
  static const appName = 'PaisaPilot';
  static const aiTag = 'AI';

  // Language choice: each name is written in its own script, so anyone can
  // find their language whatever the app is showing.
  static const languageEnglish = 'English';
  static const languageHindi = 'हिन्दी';

  // Tabs
  static String get tabHome => _t('Home', 'होम');
  static String get tabTransactions => _t('Transactions', 'लेन-देन');
  static String get tabAsk => _t('Ask', 'पूछें');
  static String get addExpense => _t('Add expense', 'खर्च जोड़ें');

  // Developer setup (shown only before Firebase is configured)
  static String get firebaseNotConfigured => _t(
    'Firebase isn’t set up yet.\n\nRun `flutterfire configure` in the '
        'project folder, then start the app again. See docs/SETUP.md.',
    'Firebase अभी सेट नहीं है।\n\nप्रोजेक्ट फ़ोल्डर में `flutterfire '
        'configure` चलाएँ, फिर ऐप दोबारा खोलें। docs/SETUP.md देखें।',
  );

  // Sign in (doc)
  static String get signInPitch => _t(
    'Log expenses in seconds. Ask where your money went.',
    'सेकंडों में खर्च लिखें। पूछें कि पैसा कहाँ गया।',
  );
  static String get continueWithGoogle =>
      _t('Continue with Google', 'Google से जारी रखें');
  static String get continueWithEmail =>
      _t('Continue with email', 'ईमेल से जारी रखें');
  static String get signInError => _t(
    'Sign-in didn’t work. Please try again.',
    'साइन इन नहीं हो पाया। कृपया फिर से कोशिश करें।',
  );

  // Sign in: email form
  static String get email => _t('Email', 'ईमेल');
  static String get password => _t('Password', 'पासवर्ड');
  static String get signIn => _t('Sign in', 'साइन इन करें');
  static String get createAccount => _t('Create account', 'अकाउंट बनाएँ');
  static String get haveAccount =>
      _t('Already have an account? Sign in', 'पहले से अकाउंट है? साइन इन करें');
  static String get needAccount =>
      _t('New here? Create account', 'नए हैं? अकाउंट बनाएँ');
  static String get back => _t('Back', 'वापस');
  static String get emailInvalid => _t('Enter a valid email', 'सही ईमेल डालें');
  static String get passwordTooShort =>
      _t('Use at least 6 characters', 'कम से कम 6 अक्षर रखें');

  // Home (doc)
  static String greeting(String firstName) =>
      _t('Hi, $firstName', 'नमस्ते, $firstName');
  static String spentIn(String month) =>
      _t('Spent in $month', '$month में खर्च');
  static String lessThanLastMonth(String amount) =>
      _t('$amount less than last month', 'पिछले महीने से $amount कम');
  static String moreThanLastMonth(String amount) =>
      _t('$amount more than last month', 'पिछले महीने से $amount ज़्यादा');
  static String get homeEmpty => _t(
    'No expenses yet. Add your first one with +.',
    'अभी कोई खर्च नहीं। + से पहला खर्च जोड़ें।',
  );
  static String get addFirstExpense =>
      _t('Add your first expense', 'पहला खर्च जोड़ें');
  static String get signOut => _t('Sign out', 'साइन आउट');
  static String get moreOptions => _t('More options', 'और विकल्प');
  static String get topCategories => _t('Top categories', 'टॉप कैटेगरी');
  static String get recent => _t('Recent', 'हाल के खर्च');
  static String get seeAll => _t('See all', 'सभी देखें');

  // Add sheet (doc)
  static String get addTextHint =>
      _t('Type it: 250 auto rickshaw', 'लिखें: आज ऑटो में 250 रुपये दिए');
  static String get scanReceipt => _t('Scan receipt', 'रसीद स्कैन करें');
  static String get enterManually => _t('Enter manually', 'खुद भरें');
  static String get fillingInDetails =>
      _t('Filling in details…', 'जानकारी भर रहे हैं…');
  static String get findingAmount =>
      _t('Finding the amount and date…', 'रकम और तारीख़ देख रहे हैं…');
  static String get pickingCategory =>
      _t('Picking a category…', 'कैटेगरी चुन रहे हैं…');
  static String get almostDone => _t('Almost done…', 'बस हो ही गया…');

  /// Shown when a wait passes a few seconds: usually the server waking up.
  static String get serverWakingUp => _t(
    'Taking a little longer: the server is waking up.',
    'थोड़ा ज़्यादा समय लग रहा है, सर्वर शुरू हो रहा है।',
  );
  static String get readFailed => _t(
    'Couldn’t read that. Try again or enter it manually.',
    'यह पढ़ नहीं पाए। फिर कोशिश करें या खुद भरें।',
  );
  static String get send => _t('Send', 'भेजें');
  static String get takePhoto => _t('Take a photo', 'फ़ोटो लें');
  static String get chooseFromGallery =>
      _t('Choose from gallery', 'गैलरी से चुनें');

  // Confirm (doc)
  static String get confirmTitle =>
      _t('Confirm expense', 'खर्च की पुष्टि करें');
  static String get editTitle => _t('Edit expense', 'खर्च बदलें');
  static String get checkThis => _t('Check this', 'इसे जाँचें');
  static String get save => _t('Save', 'सेव करें');
  static String get discard => _t('Discard', 'छोड़ें');
  static String saved(String amount, String category) =>
      _t('Saved $amount to $category', '$amount $category में सेव हुआ');
  static String get undo => _t('Undo', 'वापस लें');
  static String get duplicateQuestion => _t(
    'Looks like you already added this. Add again?',
    'लगता है यह पहले ही जोड़ा जा चुका है। फिर से जोड़ें?',
  );
  static String get addAgain => _t('Add again', 'फिर से जोड़ें');
  static String get cancel => _t('Cancel', 'रद्द करें');
  static String get receipt => _t('Receipt', 'रसीद');
  static String get tapToZoom =>
      _t('Tap to zoom', 'बड़ा देखने के लिए टैप करें');
  static String get youTyped => _t('You typed', 'आपने लिखा');

  // Confirm: field labels
  static String get amount => _t('Amount', 'रकम');
  static String get merchant => _t('Merchant', 'दुकान');
  static String get date => _t('Date', 'तारीख');
  static String get category => _t('Category', 'कैटेगरी');
  static String get paymentMode => _t('Payment mode', 'भुगतान का तरीका');
  static String get note => _t('Note', 'नोट');
  static String get optional => _t('Optional', 'वैकल्पिक');

  // Category and payment-mode names on screen. The API values stay English
  // (ExpenseCategory.label, PaymentMode.label).
  static String get categoryFood => _t('Food', 'खाना');
  static String get categoryGroceries => _t('Groceries', 'राशन');
  static String get categoryTransport => _t('Transport', 'आना-जाना');
  static String get categoryShopping => _t('Shopping', 'शॉपिंग');
  static String get categoryBills => _t('Bills', 'बिल');
  static String get categoryEntertainment => _t('Entertainment', 'मनोरंजन');
  static String get categoryHealth => _t('Health', 'सेहत');
  static String get categoryOther => _t('Other', 'अन्य');
  static String get paymentUpi => 'UPI';
  static String get paymentCard => _t('Card', 'कार्ड');
  static String get paymentCash => _t('Cash', 'नकद');
  static String get paymentOther => _t('Other', 'अन्य');

  // Validation (doc)
  static String get amountInvalid => _t(
    'Enter an amount between ₹1 and ₹10,00,000',
    '₹1 से ₹10,00,000 के बीच रकम डालें',
  );
  static String get merchantInvalid =>
      _t('Add where you spent this', 'बताएँ कि खर्च कहाँ किया');
  static String get dateInvalid => _t(
    'Pick a date that isn’t in the future',
    'आज की या उससे पहले की तारीख चुनें',
  );
  static String get categoryInvalid => _t('Pick a category', 'कैटेगरी चुनें');
  static String get paymentModeInvalid =>
      _t('Pick how you paid', 'चुनें कि भुगतान कैसे किया');
  static String get noteTooLong =>
      _t('Keep the note under 200 characters', 'नोट 200 अक्षरों से छोटा रखें');
  static String get questionTooLong => _t(
    'Keep your question under 500 characters',
    'सवाल 500 अक्षरों से छोटा रखें',
  );

  // Transactions (doc)
  static String get searchHint =>
      _t('Search by merchant or note', 'दुकान या नोट से खोजें');
  static String get expenseDeleted => _t('Expense deleted', 'खर्च हटा दिया');
  static String get transactionsEmpty =>
      _t('Nothing here yet', 'अभी यहाँ कुछ नहीं है');
  static String noResults(String query) =>
      _t('No results for “$query”', '“$query” के लिए कुछ नहीं मिला');
  static String get allCategories => _t('All', 'सभी');
  static String get clearSearch => _t('Clear search', 'खोज साफ़ करें');
  static String get today => _t('Today', 'आज');
  static String get yesterday => _t('Yesterday', 'कल');

  // Ask (doc)
  static String get askTitle => _t('Ask PaisaPilot', 'PaisaPilot से पूछें');
  static String get askEmptyTitle =>
      _t('Ask about your spending', 'अपने खर्च के बारे में पूछें');
  static List<String> get askChips => language == 'hi'
      ? const [
          'इस महीने खाने पर कितना खर्च हुआ',
          'पिछले हफ़्ते का सबसे बड़ा खर्च',
          'पिछले महीने से तुलना करो',
        ]
      : const [
          'Food spend this month',
          'Biggest expense last week',
          'Compare with last month',
        ];
  static String get askInputHint => _t(
    'Ask anything about your expenses',
    'अपने खर्चों के बारे में कुछ भी पूछें',
  );
  static String get askThinking =>
      _t('Checking your expenses…', 'आपके खर्च देख रहे हैं…');
  static String get askError =>
      _t('I couldn’t answer that right now.', 'अभी इसका जवाब नहीं मिल पाया।');
  static String get retry => _t('Retry', 'फिर कोशिश करें');
  static String get dailyLimit => _t(
    'You’ve used today’s 30 questions. Try again tomorrow.',
    'आज के 30 सवाल पूरे हो गए। कल फिर पूछें।',
  );

  // Any screen (doc)
  static String get offline => _t(
    'You’re offline. Check your connection and try again.',
    'आप ऑफ़लाइन हैं। इंटरनेट देखें और फिर कोशिश करें।',
  );
  static String get serverError => _t(
    'Something went wrong on our side. Please try again.',
    'हमारी तरफ़ से कुछ गड़बड़ हुई। कृपया फिर कोशिश करें।',
  );
  static String get sessionExpired =>
      _t('Please sign in again.', 'कृपया फिर से साइन इन करें।');

  // Redesign: add sheet, confirm and ask extras
  static String get typeASentence => _t('Type a sentence', 'एक लाइन लिखें');
  static String get typeASentenceHint => _t(
    'AI fills in amount, merchant and category',
    'AI रकम, दुकान और कैटेगरी भर देगा',
  );
  static String get scanReceiptHint =>
      _t('AI reads the total from a photo', 'AI फ़ोटो से कुल रकम पढ़ लेगा');
  static String get enterManuallyHint =>
      _t('Fill in the form yourself', 'फ़ॉर्म खुद भरें');
  static String get filledByAi => _t('Filled by AI', 'AI ने भरा');
  static String get askEmptySubtitle => _t(
    'I can total, compare and find expenses for you. Try one:',
    'खर्चों का जोड़, तुलना या खोज, सब पूछ सकते हैं। इनमें से एक आज़माएँ:',
  );

  // Redesign: home and sign-in extras
  static String get homeSubtitle =>
      _t('Here’s your month so far', 'इस महीने का अब तक का हिसाब');
  static String get homeEmptyTitle =>
      _t('Your month starts here', 'आपका महीना यहाँ से शुरू होता है');
  static String expenseCount(int count) => count == 1
      ? _t('1 expense', '1 खर्च')
      : _t('$count expenses', '$count खर्च');
  static String get signInWelcome => _t('Welcome', 'स्वागत है');
  static String get signInCardSubtitle => _t(
    'Sign in to track your spending',
    'खर्च का हिसाब रखने के लिए साइन इन करें',
  );
  static String get orDivider => _t('or', 'या');
  static String get showPassword => _t('Show password', 'पासवर्ड दिखाएँ');
  static String get hidePassword => _t('Hide password', 'पासवर्ड छिपाएँ');

  // Budget (shared by Home and Settings)
  static String get budgetTitle => _t('Monthly budget', 'महीने का बजट');
  static String get budgetHelp => _t(
    'How much do you want to spend this month? We\'ll show what\'s left.',
    'इस महीने कितना खर्च करना चाहते हैं? हम बताएँगे कितना बचा है।',
  );
  static String get budgetInvalid => _t(
    'Enter an amount between ₹1 and ₹1,00,00,000',
    '₹1 से ₹1,00,00,000 के बीच रकम डालें',
  );
  static String get budgetRemove => _t('Remove', 'हटाएँ');

  // Settings & profile (names start with "settings" so they never clash
  // with strings other features add)
  static String get settingsTitle => _t('Settings', 'सेटिंग्स');
  static String get settingsOpen =>
      _t('Profile and settings', 'प्रोफ़ाइल और सेटिंग्स');
  static String get settingsSignedInGoogle =>
      _t('Signed in with Google', 'Google से साइन इन');
  static String get settingsSignedInEmail =>
      _t('Signed in with email', 'ईमेल से साइन इन');
  static String get settingsLanguage => _t('Language', 'भाषा');
  static String get settingsAppLanguage => _t('App language', 'ऐप की भाषा');
  static String get settingsAppLanguageHelp => _t(
    'AI notes and answers use this language too',
    'AI के नोट और जवाब भी इसी भाषा में आएँगे',
  );
  static String get settingsAppearance => _t('Appearance', 'दिखावट');
  static String get settingsTheme => _t('Theme', 'थीम');
  static String get settingsThemeHelp => _t(
    'Or just say “dark mode” to the mic on Home.',
    'या होम पर माइक से बोलें “डार्क मोड”।',
  );
  static String get settingsThemeLight => _t('Light', 'लाइट');
  static String get settingsThemeDark => _t('Dark', 'डार्क');
  static String get settingsMoney => _t('Money', 'पैसे');
  static String get settingsBudgetNotSet => _t('Not set', 'सेट नहीं है');
  static String settingsBudgetPerMonth(String amount) =>
      _t('$amount a month', '$amount हर महीने');
  static String get settingsVoice => _t('Voice', 'आवाज़');
  static String get settingsVoiceLanguage =>
      _t('Voice language', 'आवाज़ की भाषा');
  static String get settingsVoiceLanguageHelp => _t(
    'Used when you speak to the app and when it reads answers aloud.',
    'जब आप ऐप से बोलते हैं और जब ऐप जवाब पढ़कर सुनाता है।',
  );
  static String get settingsVoiceHindi => _t('हिन्दी (Hindi)', 'हिन्दी');
  static String get settingsVoiceEnglish => 'English';
  static String get settingsReadAloud =>
      _t('Read answers aloud', 'जवाब पढ़कर सुनाएँ');
  static String get settingsReadAloudHelp => _t(
    'Speak each Ask answer when it’s ready',
    'हर जवाब तैयार होते ही बोलकर सुनाएँ',
  );
  static String get settingsTestVoice => _t('Test voice', 'आवाज़ सुनें');
  // Voice samples: each is in the voice's own language, whatever the app
  // language, so they stay constants.
  static const settingsVoiceSampleHindi =
      'नमस्ते! मैं पैसापायलट हूँ। आपके खर्चों में मदद के लिए तैयार हूँ।';
  static const settingsVoiceSampleEnglish =
      'Hi! I’m PaisaPilot, ready to help with your spending.';
  static String get settingsVoiceFailed => _t(
    'Couldn’t play the voice on this phone.',
    'इस फ़ोन पर आवाज़ नहीं चल पाई।',
  );
  static String get settingsPrivacy =>
      _t('Privacy & data', 'प्राइवेसी और डेटा');
  static String get settingsPrivacyAiText => _t(
    'AI sees only the text you send: a sentence, a receipt’s text or a '
        'question.',
    'AI सिर्फ़ वही टेक्स्ट देखता है जो आप भेजते हैं: एक लाइन, रसीद का '
        'टेक्स्ट या एक सवाल।',
  );
  static String get settingsPrivacyMasking => _t(
    'Card and account numbers are masked before anything reaches the AI.',
    'AI तक कुछ भी पहुँचने से पहले कार्ड और अकाउंट नंबर छिपा दिए जाते हैं।',
  );
  static String get settingsPrivacyKey => _t(
    'The AI key stays on our server, never inside the app.',
    'AI की key हमारे सर्वर पर रहती है, ऐप में कभी नहीं।',
  );
  static String get settingsPrivacyYours => _t(
    'Your data is only yours. No one else can see your expenses.',
    'आपका डेटा सिर्फ़ आपका है। आपके खर्च कोई और नहीं देख सकता।',
  );
  static String get settingsAbout => _t('About', 'ऐप के बारे में');
  static String settingsVersion(String version, String build) =>
      _t('Version $version ($build)', 'वर्ज़न $version ($build)');
  static String get settingsBuiltWith => _t(
    'Built with Flutter, FastAPI, Supabase and Claude',
    'Flutter, FastAPI, Supabase और Claude से बना',
  );
  static String get settingsLicenses =>
      _t('Open-source licences', 'ओपन-सोर्स लाइसेंस');
  static String get settingsSignOutQuestion =>
      _t('Sign out?', 'साइन आउट करें?');
  static String get settingsSignOutHelp => _t(
    'Your expenses stay saved. Sign in again any time to see them.',
    'आपके खर्च सेव रहेंगे। कभी भी दोबारा साइन इन करके देख सकते हैं।',
  );

  // Home insights: budget ring, insight tiles, daily chart, category donut
  static String get homeSetBudget =>
      _t('Set a monthly budget', 'महीने का बजट सेट करें');
  static String get homeEditBudget =>
      _t('Change monthly budget', 'महीने का बजट बदलें');
  static String homeBudgetLeft(String left, String budget) =>
      _t('$left left of $budget', '$budget में से $left बचे');
  static String homeBudgetOver(String over) =>
      _t('$over over budget', 'बजट से $over ज़्यादा');
  static String homeBudgetUsed(int percent, String budget) =>
      _t('$percent% of $budget used', '$budget का $percent% खर्च हुआ');
  static String homeBudgetPerDay(String amount, int days) => days == 1
      ? _t('About $amount left for today', 'आज के लिए करीब $amount बचे')
      : _t(
          'About $amount a day for the next $days days',
          'अगले $days दिन, रोज़ करीब $amount',
        );
  static String get homeDailyAverage => _t('Daily average', 'रोज़ का औसत');
  static String get homeHighestDay => _t('Highest day', 'सबसे महंगा दिन');
  static String get homeExpenses => _t('Expenses', 'खर्चे');
  static String homeOverDays(int days) => days == 1
      ? _t('over 1 day', '1 दिन में')
      : _t('over $days days', '$days दिनों में');
  static String homePerExpense(String amount) =>
      _t('$amount each', 'हर खर्च $amount');
  static String get homeThisMonth => _t('This month', 'इस महीने');
  static String homeDayAmount(String day, String amount) => '$day · $amount';
  static String homeAverageLine(String amount) =>
      _t('avg $amount', 'औसत $amount');
  static String homeDailyChartLabel(String average, String highest) => _t(
    'Daily spending this month. Average $average a day. $highest',
    'इस महीने का रोज़ का खर्च। औसत $average रोज़। $highest',
  );
  static String homeHighestOn(String day, String amount) =>
      _t('Highest: $amount on $day.', 'सबसे ज़्यादा: $day को $amount।');
  static String get homeWhereItWent => _t('Where it went', 'पैसा कहाँ गया');
  static String get homeSpent => _t('Spent', 'खर्च');
  static String homeDonutLabel(String parts) =>
      _t('Spending by category: $parts', 'कैटेगरी के हिसाब से खर्च: $parts');

  // Voice: speech-to-text on any field, answers read aloud (names start
  // with "voice" so they never clash with strings other features add)
  static String get voiceSpeakHindi => _t('Speak (Hindi)', 'बोलें (हिन्दी)');
  static String get voiceSpeakEnglish =>
      _t('Speak (English)', 'बोलें (English)');
  static String get voiceStopListening =>
      _t('Stop listening', 'सुनना बंद करें');
  static String get voiceReadAloud => _t('Read aloud', 'पढ़कर सुनाएँ');
  static String get voiceStopReading => _t('Stop reading', 'सुनाना बंद करें');
  static String get voiceUnavailable => _t(
    'Voice input isn’t available. Allow microphone access for PaisaPilot '
        'in your phone’s settings and try again.',
    'बोलकर लिखना अभी नहीं चल रहा। फ़ोन की सेटिंग में PaisaPilot को '
        'माइक्रोफ़ोन की अनुमति दें और फिर कोशिश करें।',
  );
  static String get voiceNoMatch => _t(
    'Didn’t catch that. Tap the mic and try again.',
    'समझ नहीं आया। माइक पर टैप करके फिर बोलें।',
  );
  static String get voiceNeedsInternet => _t(
    'Voice input needs an internet connection. Check it and try again.',
    'बोलकर लिखने के लिए इंटरनेट चाहिए। कनेक्शन देखें और फिर कोशिश करें।',
  );
  static String get voiceLanguageMissing => _t(
    'This phone can’t understand that language yet. Install it in Google '
        'voice typing settings, or switch to English in Settings.',
    'यह फ़ोन अभी यह भाषा नहीं समझता। Google voice typing की सेटिंग में '
        'इसे इंस्टॉल करें, या सेटिंग्स में English चुनें।',
  );
  static String get voiceFailed => _t(
    'Voice input stopped. Please try again.',
    'बोलकर लिखना रुक गया। कृपया फिर कोशिश करें।',
  );
  static String get voiceSpeakFailed => _t(
    'Couldn’t read that aloud on this phone.',
    'इस फ़ोन पर इसे पढ़कर नहीं सुना पाए।',
  );
  static String get voiceAddHint => _t(
    'Type or speak, in Hindi or English',
    'हिन्दी या English में लिखें या बोलें',
  );
  static String get voiceAddExample => _t(
    'Try “250 auto rickshaw” or say “आज ऑटो में 250 रुपये दिए”',
    'बोलें “आज ऑटो में 250 रुपये दिए” या लिखें “250 auto rickshaw”',
  );

  // Confirm extras: AI notes, a missing shop, delete in edit mode (names
  // start with "confirm" so they never clash with strings others add)
  static String get confirmMerchantAsk => _t(
    'Where did you buy it? e.g. Blinkit, Instamart, local shop',
    'कहाँ से खरीदा? जैसे Blinkit, Instamart, पास की दुकान',
  );
  static String get confirmNoteHint =>
      _t('What did you buy? e.g. Dal and oil', 'क्या खरीदा? जैसे दाल और तेल');
  static String get confirmDelete => _t('Delete', 'हटाएँ');
  static String get confirmDeleteTooltip => _t('Delete expense', 'खर्च हटाएँ');
  static String get confirmDeleteQuestion =>
      _t('Delete this expense?', 'यह खर्च हटाएँ?');
  static String get confirmDeleteBody => _t(
    'It will be removed from all your totals.',
    'यह आपके सारे हिसाब से हट जाएगा।',
  );

  // Settings: the assistant's voice (female / male)
  static String get settingsVoiceGender =>
      _t('Assistant voice', 'सहायक की आवाज़');
  static String get settingsVoiceGenderHelp => _t(
    'Hindi replies match this voice: “सकती हूँ” or “सकता हूँ”.',
    'हिन्दी जवाब इसी आवाज़ के हिसाब से होंगे: “सकती हूँ” या “सकता हूँ”।',
  );
  static String get settingsVoiceFemale => _t('Female', 'महिला');
  static String get settingsVoiceMale => _t('Male', 'पुरुष');

  // Voice commands on Home (names start with "command" so they never clash
  // with strings other features add). Hindi lines where the assistant
  // speaks as itself use _g, so the verb matches the voice's gender.
  static String get commandButton => _t('Voice command', 'आवाज़ से चलाएँ');
  static String get commandTitle =>
      _t('What can I do for you?', 'बताइए, क्या करना है?');
  static String get commandSubtitle => _t(
    'Add a spend, find transactions, ask a question or change a setting.',
    'खर्च जोड़ें, लेन-देन देखें, सवाल पूछें या कोई सेटिंग बदलें।',
  );
  static String get commandListening =>
      _g('Listening…', 'सुन रही हूँ…', 'सुन रहा हूँ…');
  static String get commandUnderstanding =>
      _g('Understanding…', 'समझ रही हूँ…', 'समझ रहा हूँ…');
  static String get commandTapToSpeak =>
      _t('Tap the mic and speak', 'माइक पर टैप करके बोलें');
  static String get commandTapToStop =>
      _t('Tap to stop and go', 'रोककर आगे बढ़ने के लिए टैप करें');
  static String get commandTryHint =>
      _t('Try “Show my transactions”', 'बोलकर देखें “मेरे लेन-देन दिखाओ”');
  static String get commandTypeHint =>
      _t('Or type a command', 'या यहाँ लिखकर बताइए');
  static String get commandMicOff => _t(
    'The mic isn’t available. Type your command below.',
    'माइक नहीं चल रहा। नीचे लिखकर बताइए।',
  );
  static String get commandNotUnderstood => _g(
    'Sorry, I didn’t catch that. Try one of these:',
    'माफ़ कीजिए, मैं समझ नहीं पाई। इनमें से कुछ आज़माएँ:',
    'माफ़ कीजिए, मैं समझ नहीं पाया। इनमें से कुछ आज़माएँ:',
  );
  static String get commandSorrySpoken => _g(
    'Sorry, I didn’t catch that.',
    'माफ़ कीजिए, मैं समझ नहीं पाई।',
    'माफ़ कीजिए, मैं समझ नहीं पाया।',
  );
  static List<String> commandSuggestions({required bool dark}) =>
      language == 'hi'
      ? [
          '₹200 दाल और तेल',
          'मेरे लेन-देन दिखाओ',
          'इस महीने कितना खर्च हुआ?',
          dark ? 'लाइट मोड' : 'डार्क मोड',
        ]
      : [
          '₹200 on dal and oil',
          'Show my transactions',
          'How much did I spend this month?',
          dark ? 'Light mode' : 'Dark mode',
        ];

  // What the assistant says (and shows) once it knows what to do.
  static String get commandAdding => _g(
    'Adding your expense',
    'ठीक है, खर्च जोड़ रही हूँ',
    'ठीक है, खर्च जोड़ रहा हूँ',
  );
  static String get commandOpeningAdd =>
      _t('Let’s add an expense', 'ठीक है, नया खर्च जोड़ते हैं');
  static String get commandOpeningTransactions => _g(
    'Opening your transactions',
    'ठीक है, लेन-देन खोल रही हूँ',
    'ठीक है, लेन-देन खोल रहा हूँ',
  );
  static String commandShowingFiltered(String what) => _g(
    'Showing $what transactions',
    'ठीक है, $what वाले लेन-देन दिखा रही हूँ',
    'ठीक है, $what वाले लेन-देन दिखा रहा हूँ',
  );
  static String get commandAsking =>
      _g('Asking PaisaPilot', 'सवाल पूछ रही हूँ', 'सवाल पूछ रहा हूँ');
  static String get commandOpeningHome =>
      _g('Going home', 'ठीक है, होम खोल रही हूँ', 'ठीक है, होम खोल रहा हूँ');
  static String get commandOpeningSettings => _g(
    'Opening settings',
    'ठीक है, सेटिंग्स खोल रही हूँ',
    'ठीक है, सेटिंग्स खोल रहा हूँ',
  );
  static String get commandDarkOn =>
      _t('Dark mode is on', 'डार्क मोड चालू कर दिया');
  static String get commandLightOn =>
      _t('Light mode is on', 'लाइट मोड चालू कर दिया');

  /// In the NEW language, whatever the app shows now: it is said as the
  /// switch happens.
  static String commandLanguageSetTo(String language) => language == 'hi'
      ? 'ठीक है, अब ऐप हिन्दी में है'
      : 'Okay, the app is now in English';
  static String commandBudgetSet(String amount) =>
      _t('Monthly budget set to $amount', 'महीने का बजट $amount रख दिया');
  static String get commandOpeningBudget =>
      _t('Let’s set your budget', 'ठीक है, बजट सेट करते हैं');
}
