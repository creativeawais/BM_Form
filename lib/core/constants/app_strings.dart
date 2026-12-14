class AppStrings {
  AppStrings._();

  static const String appName = 'بی ایم ڈی فارم';
  static const String appSubtitle = 'بسم اللہ ڈیری فارم';

  // Starter set — expanded per feature in later phases.
  static const String home = 'ہوم';
  static const String dashboard = 'ڈیش بورڈ';
  static const String welcomeCardTitle = 'خوش آمدید';
  static const String welcomeCardBody =
      'یہ ایپ آپ کے فارم کا حساب کتاب رکھنے میں مدد کرے گی۔';

  // Auth / dashboard
  static const String logout = 'لاگ آؤٹ';
  static const String loading = 'لوڈ ہو رہا ہے...';
  static const String genericError = 'کچھ غلط ہو گیا، دوبارہ کوشش کریں۔';
  static const String roleAdmin = 'ایڈمن';
  static const String roleManager = 'مینیجر';
  static const String roleWorker = 'ورکر';
  static const String yourRole = 'آپ کا کردار';

  // Users screen (صارفین)
  static const String usersTitle = 'صارفین';
  static const String addUser = 'نیا صارف شامل کریں';
  static const String editUser = 'صارف میں ترمیم';
  static const String fullName = 'پورا نام';
  static const String phone = 'فون نمبر';
  static const String email = 'ای میل';
  static const String password = 'پاس ورڈ';
  static const String role = 'کردار';
  static const String active = 'فعال';
  static const String inactive = 'غیر فعال';
  static const String save = 'محفوظ کریں';
  static const String cancel = 'منسوخ کریں';
  static const String viewPassword = 'پاس ورڈ دیکھیں';
  static const String deactivateUser = 'صارف کو غیر فعال کریں';
  static const String activateUser = 'صارف کو فعال کریں';
  static const String deactivateConfirm =
      'کیا آپ واقعی اس صارف کو غیر فعال کرنا چاہتے ہیں؟';
  static const String activateConfirm =
      'کیا آپ واقعی اس صارف کو دوبارہ فعال کرنا چاہتے ہیں؟';
  static const String yes = 'جی ہاں';
  static const String no = 'نہیں';
  static const String noUsersFound = 'ابھی کوئی صارف موجود نہیں';
  static const String accessDenied = 'آپ کو یہ صفحہ دیکھنے کی اجازت نہیں';
  static const String userAddedSuccess = 'صارف کامیابی سے شامل ہو گیا';
  static const String userUpdatedSuccess = 'صارف کی معلومات محفوظ ہو گئیں';
  static const String fieldRequired = 'یہ خانہ خالی نہیں ہو سکتا';
  static const String invalidEmail = 'درست ای میل درج کریں';
  static const String passwordTooShort = 'پاس ورڈ کم از کم 6 حروف کا ہونا چاہیے';

  // App shell — drawer
  static const String animals = 'جانور';
  static const String milkRecord = 'دودھ کا ریکارڈ';
  static const String milkSales = 'دودھ کی فروخت';
  static const String customers = 'گاہک';
  static const String expenses = 'اخراجات';
  static const String fodderAndFeed = 'چارہ اور ونڈا';
  static const String medicines = 'ادویات';
  static const String treatment = 'علاج';
  static const String vaccination = 'ویکسین';
  static const String reports = 'رپورٹس';
  static const String profitAndLoss = 'منافع و نقصان';
  static const String settings = 'سیٹنگز';
  static const String logoutConfirm = 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟';
  static const String comingSoon = 'جلد آ رہا ہے';

  // Bottom nav
  static const String milk = 'دودھ';
  static const String sales = 'فروخت';

  // Dashboard — welcome header
  static const String welcomeGreeting = 'السلام علیکم';
  static const String todaySummary = 'آج کا خلاصہ';

  // Dashboard — summary cards (today-specific + range-generic pairs)
  static const String milkProducedToday = 'آج کی دودھ پیداوار';
  static const String milkProducedGeneric = 'دودھ کی پیداوار';
  static const String milkSoldToday = 'آج فروخت ہونے والا دودھ';
  static const String milkSoldGeneric = 'فروخت ہونے والا دودھ';
  static const String incomeToday = 'آج کی آمدنی';
  static const String incomeGeneric = 'آمدنی';
  static const String expensesToday = 'آج کے اخراجات';
  static const String expensesGeneric = 'اخراجات';
  static const String profitToday = 'آج کا منافع';
  static const String profitGeneric = 'منافع';
  static const String totalAnimals = 'کل جانور';
  static const String milkingAnimals = 'دودھ دینے والے جانور';
  static const String sickAnimals = 'بیمار جانور';

  // Dashboard — chart
  static const String milkProductionChartTitle = 'دودھ کی پیداوار (گزشتہ 7 دن)';

  // Dashboard — quick actions
  static const String quickActions = 'تیز رسائی';
  static const String milkEntry = 'دودھ درج کریں';
  static const String saleEntry = 'فروخت درج کریں';
  static const String expenseEntry = 'خرچہ درج کریں';
  static const String newAnimal = 'نیا جانور';
  static const String treatmentEntry = 'علاج درج کریں';

  // Dashboard — date filter
  static const String today = 'آج';
  static const String yesterday = 'گزشتہ کل';
  static const String last7Days = 'گزشتہ 7 دن';
  static const String last30Days = 'گزشتہ 30 دن';
  static const String thisWeek = 'اس ہفتے';
  static const String lastWeek = 'گزشتہ ہفتہ';
  static const String thisMonth = 'اس مہینے';
  static const String lastMonth = 'گزشتہ مہینہ';
  static const String customRange = 'اپنی تاریخ منتخب کریں';

  // Generic
  static const String retry = 'دوبارہ کوشش کریں';
  static const String notes = 'نوٹس';
  static const String notProvided = 'موجود نہیں';

  // Animals — list screen
  static const String searchAnimalsHint = 'تلاش کریں...';
  static const String statusFilterAll = 'سب';
  static const String filterTitle = 'فلٹر';
  static const String filterBreed = 'نسل';
  static const String filterHealthStatus = 'صحت کی حالت';
  static const String filterMilkingStatus = 'دودھ کی حالت';
  static const String filterPregnancyStatus = 'حمل کی حالت';
  static const String filterAny = 'کوئی بھی';
  static const String applyFilters = 'لاگو کریں';
  static const String clearFilters = 'صاف کریں';
  static const String noBreedsRecorded = 'ابھی کوئی نسل درج نہیں';
  static const String sortTitle = 'ترتیب';
  static const String sortMilkDesc = 'زیادہ دودھ';
  static const String sortMilkAsc = 'کم دودھ';
  static const String sortRecentlyAdded = 'حال ہی میں شامل';
  static const String sortByAge = 'عمر کے حساب سے';
  static const String noAnimalsFound = 'کوئی جانور موجود نہیں';
  static const String addFirstAnimal = 'پہلا جانور شامل کریں';
  static const String litresPerDay = 'لیٹر/دن';
  static const String unitLitres = 'لیٹر';

  // Animals — status / health labels (short forms, used on badges/chips)
  static const String statusMilking = 'دودھ دے رہی ہے';
  static const String statusDry = 'خشک';
  static const String statusPregnant = 'حاملہ';
  static const String statusSick = 'بیمار';
  static const String statusUnderTreatment = 'علاج جاری ہے';
  static const String statusSold = 'فروخت ہو چکی ہے';
  static const String statusDead = 'مر چکی ہے';
  // Full sentence-style forms, used only in the form's status dropdown.
  static const String statusDryFull = 'خشک ہے';
  static const String statusPregnantFull = 'حاملہ ہے';
  static const String statusSickFull = 'بیمار ہے';
  static const String healthHealthy = 'صحت مند';
  static const String healthSick = 'بیمار';
  static const String healthUnderTreatment = 'علاج جاری ہے';
  static const String healthRecovered = 'صحت یاب';

  // Animals — add/edit form
  static const String addAnimalTitle = 'نیا جانور شامل کریں';
  static const String editAnimalTitle = 'جانور میں ترمیم';
  static const String sectionBasicInfo = 'بنیادی معلومات';
  static const String sectionDates = 'تاریخیں';
  static const String sectionPurchase = 'خریداری';
  static const String sectionCondition = 'حالت';
  static const String fieldAnimalName = 'نام';
  static const String fieldTagNumber = 'ٹیگ نمبر';
  static const String fieldAnimalType = 'قسم';
  static const String fieldBreed = 'نسل';
  static const String fieldGender = 'جنس';
  static const String fieldColor = 'رنگ';
  static const String fieldWeight = 'وزن (کلوگرام)';
  static const String fieldDateOfBirth = 'تاریخ پیدائش';
  static const String fieldPurchaseDate = 'خریداری کی تاریخ';
  static const String fieldPurchasePrice = 'خریداری کی قیمت';
  static const String fieldSourceSeller = 'بیچنے والا';
  static const String fieldStatus = 'حالت';
  static const String fieldIsMilking = 'دودھ دے رہی ہے';
  static const String fieldIsPregnant = 'حاملہ ہے';
  static const String fieldHealthStatus = 'صحت کی حالت';
  static const String selectDate = 'تاریخ منتخب کریں';
  static const String takePhoto = 'کیمرے سے تصویر لیں';
  static const String chooseFromGallery = 'گیلری سے منتخب کریں';
  static const String animalTypeCow = 'گائے';
  static const String animalTypeBuffalo = 'بھینس';
  static const String animalTypeGoat = 'بکری';
  static const String animalTypeSheep = 'بھیڑ';
  static const String animalTypeOther = 'دیگر';
  static const String genderMale = 'نر';
  static const String genderFemale = 'مادہ';
  static const String duplicateTagNumber = 'یہ ٹیگ نمبر پہلے سے موجود ہے';
  static const String negativeValueError = 'منفی قدر درج نہیں ہو سکتی';
  static const String invalidNumber = 'درست عدد درج کریں';
  static const String futureDateError = 'مستقبل کی تاریخ درج نہیں ہو سکتی';
  static const String animalSavedSuccess = 'جانور کامیابی سے محفوظ ہو گیا';
  static const String removePhoto = 'تصویر ہٹائیں';

  // Milk records
  static const String morning = 'صبح';
  static const String evening = 'شام';
  static const String afternoon = 'دوپہر';
  static const String includeAfternoonMilk = 'دوپہر کا دودھ شامل کریں';
  static const String totalMilkToday = 'کل دودھ';
  static const String animalsEntered = 'درج شدہ جانور';
  static const String animalsRemaining = 'باقی جانور';
  static const String noMilkingAnimals = 'ابھی کوئی دودھ دینے والا جانور موجود نہیں';
  static const String noEntriesToSave = 'محفوظ کرنے کے لیے کوئی اندراج نہیں';
  static const String unusualQuantityTitle = 'غیر معمولی مقدار';
  static const String unusualQuantityBody =
      'ایک یا زیادہ اندراجات میں غیر معمولی مقدار (60 لیٹر سے زیادہ) درج کی گئی ہے۔ '
      'کیا آپ جاری رکھنا چاہتے ہیں؟';
  static const String continueAnyway = 'جاری رکھیں';
  static const String milkEntriesSaved = 'دودھ کا ریکارڈ محفوظ ہو گیا';
  static const String dailyTab = 'روزانہ';
  static const String byAnimalTab = 'جانور کے حساب سے';
  static const String farmTotalForDay = 'فارم کا کل دودھ';
  static const String noRecordsForDay = 'اس دن کا کوئی ریکارڈ موجود نہیں';
  static const String missingAnimals = 'جن جانوروں کا ریکارڈ درج نہیں ہوا';
  static const String enterMissingEntries = 'باقی اندراج درج کریں';
  static const String selectAnimal = 'جانور منتخب کریں';
  static const String collectiveMilkEntry = 'اکٹھا دودھ';
  static const String collectiveMilkEntryHint = 'تمام جانوروں کا';
  static const String collectiveEntryLabel = 'اکٹھا اندراج';
  static const String averageMilk = 'اوسط دودھ';
  static const String deleteMilkEntryConfirmTitle = 'اندراج حذف کریں؟';
  static const String deleteMilkEntryConfirmBody = 'کیا آپ واقعی یہ اندراج حذف کرنا چاہتے ہیں؟';
  static const String milkEntryDeleted = 'اندراج حذف کر دیا گیا';

  // Animals — profile screen
  static const String tabSummary = 'خلاصہ';
  static const String editAction = 'ترمیم';
  static const String deleteAction = 'حذف کریں';
  static const String deleteAnimalConfirmTitle = 'جانور حذف کریں؟';
  static const String deleteAnimalConfirmBody =
      'کیا آپ واقعی اس جانور کو حذف کرنا چاہتے ہیں؟ اس سے متعلقہ ریکارڈ محفوظ رہیں گے۔';
  static const String animalDeletedSuccess = 'جانور حذف کر دیا گیا';
  static const String currentMilkAverage = 'موجودہ دودھ اوسط';
  static const String totalMilkProduced = 'کل دودھ پیداوار';
  static const String totalIncome = 'کل آمدنی';
  static const String totalExpenses = 'کل اخراجات';
  static const String estimatedProfit = 'تخمینی منافع';
  static const String noRecordsYet = 'ابھی کوئی ریکارڈ موجود نہیں';
  static const String animalAge = 'عمر';
  static const String notesUpdatedSuccess = 'نوٹس محفوظ ہو گئے';

  // Feed & supplements (چارہ اور ونڈا)
  static const String feedRatesTitle = 'خوراک کے نرخ';
  static const String editFeedRateConfirmInfo =
      'نیا نرخ آج سے لاگو ہوگا۔ پرانے ریکارڈ کی قیمت تبدیل نہیں ہوگی۔';
  static const String fieldRatePerUnit = 'نرخ';
  static const String fieldDefaultQty = 'مقررہ مقدار';
  static const String fieldQuantity = 'مقدار';
  static const String effectiveFrom = 'تاریخِ نفاذ';
  static const String feedRateUpdatedSuccess = 'نرخ محفوظ ہو گیا';
  static const String pooledShareHint = 'اس جانور کا حصہ (خودکار)';
  static const String pooledRateSubtitle = 'فعال جانوروں میں برابر تقسیم ہوگا';
  static const String pooledTotalFieldLabel = 'روزانہ کل خرچہ';
  static const String pooledEditConfirmInfo =
      'نیا کل خرچہ آج رات سے فعال جانوروں میں برابر تقسیم ہو کر لاگو ہوگا۔ پرانے ریکارڈ کی قیمت تبدیل نہیں ہوگی۔';
  static const String unitGram = 'گرام';
  static const String unitKg = 'کلوگرام';
  static const String feedEntryTitle = 'خوراک درج کریں';
  static const String applyDefaultsToAll = 'سب کے لیے لاگو کریں';
  static const String totalFeedCostToday = 'کل خوراک کا خرچہ';
  static const String noActiveAnimals = 'ابھی کوئی فعال جانور موجود نہیں';
  static const String unusualCostTitle = 'غیر معمولی خرچہ';
  static const String unusualCostBody =
      'ایک یا زیادہ اندراجات میں غیر معمولی خرچہ (5000 سے زیادہ) درج کیا گیا ہے۔ '
      'کیا آپ جاری رکھنا چاہتے ہیں؟';
  static const String feedEntriesSaved = 'خوراک کا ریکارڈ محفوظ ہو گیا';
  static const String farmTotalFeedCostForDay = 'فارم کا کل خوراک خرچہ';
  static const String noFeedRecordsForDay = 'اس دن کا کوئی خوراک ریکارڈ موجود نہیں';
  static const String missingFeedAnimals = 'جن جانوروں کی خوراک درج نہیں ہوئی';
  static const String itemBreakdown = 'اجزاء کے حساب سے';
  static const String totalFeedCost = 'کل خوراک خرچہ';
  static const String expensesTabFeedSection = 'چارہ اور ونڈا کا خرچہ';
  static const String expensesOtherCategoriesComingSoon =
      'علاج، ویٹرنری اور عمومی اخراجات جلد شامل ہوں گے';
  static const String expensesTabGeneralSection = 'عمومی اخراجات';
  static const String expensesTabTreatmentSection = 'علاج اور ویکسین کا خرچہ';

  // Reports (رپورٹس)
  static const String reportCustomerLedger = 'گاہک کا حساب';
  static const String reportAnimalProfit = 'جانور کا منافع';
  static const String reportFeedLabel = 'خوراک';
  static const String noRecordsInPeriod = 'اس مدت میں کوئی ریکارڈ نہیں';
  static const String exportPdf = 'PDF برآمد کریں';
  static const String exportCsv = 'CSV برآمد کریں';
  static const String share = 'شیئر کریں';
  static const String netProfit = 'خالص منافع';
  static const String expenseBreakdown = 'اخراجات کی تفصیل';
  static const String highestProducer = 'سب سے زیادہ دودھ دینے والا';
  static const String lowestProducer = 'سب سے کم دودھ دینے والا';
  static const String reportGeneratedOn = 'تیار کردہ تاریخ';
  static const String reportPeriod = 'مدت';
  static const String animalAnalytics = 'تجزیہ';
  static const String costRanking = 'خرچے کے لحاظ سے';
  static const String milkRanking = 'دودھ کے لحاظ سے';
  static const String profitRanking = 'منافع کے لحاظ سے';
  static const String topProducers = 'سب سے زیادہ پیداوار';
  static const String bottomProducers = 'سب سے کم پیداوار';
  static const String thisYear = 'اس سال';
  static const String dailyAverage = 'یومیہ اوسط';
  static const String milkChart30DaysTitle = 'دودھ کی پیداوار (گزشتہ 30 دن)';
  static const String totalLitres = 'کل لیٹر';
  static const String totalLabel = 'کل';
  static const String customerWiseBreakdown = 'گاہک کے لحاظ سے';
  static const String feedCostLabel = 'خوراک کا خرچہ';
  static const String treatmentCostLabel = 'علاج کا خرچہ';
  static const String vaccinationCostLabel = 'ویکسین کا خرچہ';
  static const String salaryCostLabel = 'مزدوری کا خرچہ';
  static const String generalCostLabel = 'عمومی اخراجات';

  // Settings (سیٹنگز)
  static const String farmInfo = 'فارم کی معلومات';
  static const String defaultValues = 'ڈیفالٹ اقدار';
  static const String fieldFarmName = 'فارم کا نام';
  static const String fieldOwnerName = 'مالک کا نام';
  static const String fieldDefaultBagWeight = 'ڈیفالٹ بوری کا وزن';
  static const String fieldCurrencyLabel = 'کرنسی کا لیبل';
  static const String fieldUnitLabel = 'یونٹ کا لیبل';
  static const String changePassword = 'پاس ورڈ تبدیل کریں';
  static const String currentPassword = 'موجودہ پاس ورڈ';
  static const String newPassword = 'نیا پاس ورڈ';
  static const String confirmNewPassword = 'نیا پاس ورڈ دوبارہ لکھیں';
  static const String passwordChangedSuccess = 'پاس ورڈ تبدیل ہو گیا';
  static const String passwordsDoNotMatch = 'پاس ورڈ مماثل نہیں ہیں';
  static const String currentPasswordIncorrect = 'موجودہ پاس ورڈ درست نہیں ہے';
  static const String aboutApp = 'ایپ کے بارے میں';
  static const String appDescription = 'یہ ایپ آپ کے ڈیری فارم کا مکمل حساب کتاب رکھنے میں مدد کرتی ہے۔';
  static const String auditLogTitle = 'آڈٹ لاگ';
  static const String performedBy = 'کس نے کیا';
  static const String beforeValue = 'پہلے';
  static const String afterValue = 'بعد میں';
  static const String uploadLogo = 'لوگو اپلوڈ کریں';
  static const String settingsSavedSuccess = 'سیٹنگز محفوظ ہو گئیں';
  static const String paymentLabel = 'ادائیگی';
  static const String allTables = 'تمام';
  static const String actionCreated = 'شامل کیا گیا';
  static const String actionUpdated = 'تبدیل کیا گیا';
  static const String actionDeleted = 'حذف کیا گیا';
  static const String noChangesRecorded = 'کوئی تبدیلی ریکارڈ نہیں';
  static const String appVersionLabel = 'ورژن 1.0.0';
  static const String filteredLabel = '(فلٹر شدہ)';
  static const String removeFilters = 'فلٹر ہٹائیں';

  // Customers (گاہک)
  static const String addCustomerTitle = 'نیا گاہک شامل کریں';
  static const String editCustomerTitle = 'گاہک میں ترمیم';
  static const String fieldCustomerName = 'نام';
  static const String fieldPricePerLitre = 'دودھ کی قیمت فی لیٹر';
  static const String fieldDailyQty = 'روزانہ کی مقدار';
  static const String customerSavedSuccess = 'گاہک کامیابی سے محفوظ ہو گیا';
  static const String noCustomersFound = 'کوئی گاہک موجود نہیں';
  static const String addFirstCustomer = 'پہلا گاہک شامل کریں';
  static const String totalCollected = 'کل وصولی';
  static const String statementTitle = 'حساب کتاب';
  static const String runningBalance = 'چلتا حساب';
  static const String collectPayment = 'رقم وصول کریں';

  // Milk sales (دودھ کی فروخت)
  static const String editSaleTitle = 'فروخت میں ترمیم';
  static const String fieldCustomer = 'گاہک';
  static const String fieldReceivedAmount = 'وصول شدہ رقم';
  static const String fieldQuantityLitres = 'مقدار (لیٹر)';
  static const String totalMilkSoldForRange = 'کل فروخت شدہ دودھ';
  static const String receivedAmountLabel = 'وصول شدہ';
  static const String avgPricePerLitre = 'اوسط قیمت فی لیٹر';
  static const String noSalesFound = 'ابھی کوئی فروخت درج نہیں';
  static const String saleSavedSuccess = 'فروخت محفوظ ہو گئی';
  static const String deleteSaleConfirmTitle = 'فروخت حذف کریں؟';
  static const String deleteSaleConfirmBody = 'کیا آپ واقعی یہ فروخت حذف کرنا چاہتے ہیں؟';
  static const String saleDeleted = 'فروخت حذف کر دی گئی';
  static const String filterPaymentStatus = 'ادائیگی کی حالت';
  static const String receivedExceedsTotalTitle = 'زیادہ وصولی';
  static const String receivedExceedsTotalBody =
      'وصول شدہ رقم کل رقم سے زیادہ ہے۔ اضافی رقم ایڈوانس کے طور پر شمار ہوگی۔ '
      'کیا آپ جاری رکھنا چاہتے ہیں؟';
  static const String fieldDate = 'تاریخ';
  static const String noMilkRecordWarning =
      'اس تاریخ کا دودھ کا ریکارڈ موجود نہیں — منافع کسی جانور سے منسوب نہیں ہوگا';

  // Medicines (ادویات)
  static const String addMedicineTitle = 'نئی دوا شامل کریں';
  static const String editMedicineTitle = 'دوا میں ترمیم';
  static const String fieldMedicineName = 'نام';
  static const String fieldMedicineType = 'قسم';
  static const String fieldManufacturer = 'بنانے والی کمپنی';
  static const String fieldCurrentStock = 'موجودہ اسٹاک';
  static const String fieldMinStock = 'کم از کم اسٹاک';
  static const String fieldExpiryDate = 'میعاد ختم ہونے کی تاریخ';
  static const String fieldInstructions = 'ہدایات';
  static const String medicineSavedSuccess = 'دوا کامیابی سے محفوظ ہو گئی';
  static const String lowStockLabel = 'اسٹاک کم ہے';
  static const String expiredLabel = 'میعاد ختم';
  static const String expiringSoonLabel = 'میعاد قریب ہے';
  static const String filterLowStock = 'کم اسٹاک';
  static const String filterExpired = 'میعاد ختم';
  static const String filterExpiringSoon = 'میعاد قریب';
  static const String noMedicinesFound = 'کوئی دوا موجود نہیں';
  static const String addFirstMedicine = 'پہلی دوا شامل کریں';
  static const String deleteMedicineConfirmTitle = 'دوا حذف کریں؟';
  static const String deleteMedicineConfirmBody = 'کیا آپ واقعی یہ دوا حذف کرنا چاہتے ہیں؟';
  static const String medicineDeleted = 'دوا حذف کر دی گئی';
  static const String medicineEntry = 'دوا درج کریں';

  // Treatments (علاج)
  static const String editTreatmentTitle = 'علاج میں ترمیم';
  static const String fieldProblem = 'بیماری/مسئلہ';
  static const String fieldSymptoms = 'علامات';
  static const String fieldDiagnosis = 'تشخیص';
  static const String fieldDoctorName = 'ڈاکٹر کا نام';
  static const String fieldTreatmentDetails = 'علاج کی تفصیل';
  static const String fieldDose = 'خوراک';
  static const String sectionMedicinesUsed = 'استعمال شدہ ادویات';
  static const String addMedicineRow = 'دوا شامل کریں';
  static const String fieldQuantityUsed = 'مقدار';
  static const String fieldTreatmentCost = 'علاج کا خرچہ';
  static const String fieldDoctorFee = 'ڈاکٹر کی فیس';
  static const String fieldNextDoseDate = 'اگلی خوراک کی تاریخ';
  static const String fieldFollowupDate = 'دوبارہ چیک اپ کی تاریخ';
  static const String fieldRecoveryStatus = 'صحت یابی کی حالت';
  static const String recoveryOngoing = 'علاج جاری ہے';
  static const String recoveryImproving = 'بہتر ہو رہا ہے';
  static const String recoveryRecovered = 'مکمل صحت یاب';
  static const String recoveryNeedsRecheck = 'دوبارہ چیک اپ درکار';
  static const String recoveryCritical = 'حالت تشویشناک';
  static const String treatmentSavedSuccess = 'علاج کا ریکارڈ محفوظ ہو گیا';
  static const String totalTreatments = 'کل علاج';
  static const String totalCostLabel = 'کل خرچہ';
  static const String underTreatmentAnimals = 'زیرِ علاج جانور';
  static const String healthStatusChangeConfirmTitle = 'جانور کی صحت کی حالت تبدیل کریں؟';
  static const String healthStatusChangeToTreatmentBody =
      'کیا آپ اس جانور کی صحت کی حالت "علاج کے تحت" میں تبدیل کرنا چاہتے ہیں؟';
  static const String healthStatusChangeToHealthyBody =
      'کیا آپ اس جانور کی صحت کی حالت "صحت مند" میں تبدیل کرنا چاہتے ہیں؟';
  static const String fieldPrescriptionUpload = 'نسخہ/تصویر اپلوڈ کریں';
  static const String viewPrescription = 'نسخہ دیکھیں';
  static const String deleteTreatmentConfirmTitle = 'علاج حذف کریں؟';
  static const String deleteTreatmentConfirmBody = 'کیا آپ واقعی یہ علاج حذف کرنا چاہتے ہیں؟';

  // Vaccinations (ویکسین)
  static const String editVaccinationTitle = 'ویکسین میں ترمیم';
  static const String fieldVaccineName = 'ویکسین کا نام';
  static const String fieldVaccinationDate = 'ویکسین کی تاریخ';
  static const String fieldNextVaccinationDate = 'اگلی ویکسین کی تاریخ';
  static const String upcomingTab = 'آنے والی';
  static const String completedTab = 'مکمل شدہ';
  static const String daysRemaining = 'دن باقی';
  static const String vaccinationSavedSuccess = 'ویکسین کا ریکارڈ محفوظ ہو گیا';
  static const String nextDateMustBeLaterError = 'اگلی تاریخ ویکسین کی تاریخ سے بعد کی ہونی چاہیے';
  static const String noUpcomingVaccinations = 'کوئی آنے والی ویکسین موجود نہیں';
  static const String addVaccinationTitle = 'ویکسین درج کریں';

  // Notifications (نوٹیفکیشنز)
  static const String notificationsTitle = 'نوٹیفکیشنز';
  static const String markAllRead = 'سب کو پڑھا ہوا نشان زد کریں';
  static const String noNotifications = 'ابھی کوئی نوٹیفکیشن موجود نہیں';
  static const String deleteNotificationConfirmBody = 'کیا آپ واقعی یہ نوٹیفکیشن حذف کرنا چاہتے ہیں؟';
  static const String justNow = 'ابھی ابھی';
  static const String minutesAgoSuffix = 'منٹ پہلے';
  static const String hoursAgoSuffix = 'گھنٹے پہلے';
  static const String daysAgoSuffix = 'دن پہلے';
  static const String weeksAgoSuffix = 'ہفتے پہلے';

  // Suppliers (سپلائر)
  static const String suppliersTitle = 'سپلائر';
  static const String noSuppliersFound = 'کوئی سپلائر موجود نہیں';
  static const String addFirstSupplier = 'پہلا سپلائر شامل کریں';
  static const String remainingBalance = 'باقی رقم';
  static const String addSupplierTitle = 'نیا سپلائر شامل کریں';
  static const String editSupplierTitle = 'سپلائر میں ترمیم';
  static const String fieldSupplierName = 'نام';
  static const String fieldCompanyName = 'کمپنی کا نام';
  static const String fieldAddress = 'پتہ';
  static const String fieldOpeningBalance = 'ابتدائی بقایا';
  static const String supplierSavedSuccess = 'سپلائر کامیابی سے محفوظ ہو گیا';
  static const String invalidPhone = 'درست فون نمبر درج کریں';
  static const String addPurchaseTitle = 'خریداری درج کریں';
  static const String editPurchaseTitle = 'خریداری میں ترمیم';
  static const String fieldSupplier = 'سپلائر';
  static const String fieldItemName = 'چیز کا نام';
  static const String fieldBagCount = 'بوریوں کی تعداد';
  static const String fieldBagWeight = 'فی بوری وزن (کلوگرام)';
  static const String fieldPricePerBag = 'فی بوری قیمت';
  static const String fieldPaidAmount = 'ادا شدہ رقم';
  static const String fieldPaymentMethod = 'ادائیگی کا طریقہ';
  static const String totalWeight = 'کل وزن';
  static const String totalAmountLabel = 'کل رقم';
  static const String paidExceedsTotalError = 'ادا شدہ رقم کل رقم سے زیادہ نہیں ہو سکتی';
  static const String purchaseSavedSuccess = 'خریداری محفوظ ہو گئی';
  static const String uploadReceipt = 'رسید اپلوڈ کریں';
  static const String viewReceipt = 'رسید دیکھیں';
  static const String receiptUploadFailed = 'رسید اپلوڈ نہیں ہو سکی، خرچہ محفوظ ہو گیا ہے۔ دوبارہ کوشش کریں';
  static const String paidAmountLockedNote = 'ادائیگی میں تبدیلی کے لیے "رقم ادا کریں" استعمال کریں';
  static const String receivedAmountLockedNote = 'ادائیگی میں تبدیلی کے لیے "ادائیگیاں" ٹیب میں متعلقہ اندراج پر تھپتھپائیں';
  static const String fieldShift = 'وقت';
  static const String editPaymentTitle = 'ادائیگی میں ترمیم';
  static const String deletePaymentConfirmTitle = 'ادائیگی حذف کریں؟';
  static const String deletePaymentConfirmBody = 'کیا آپ واقعی یہ ادائیگی حذف کرنا چاہتے ہیں؟';
  static const String paymentDeleted = 'ادائیگی حذف کر دی گئی';
  static const String dailyHistoryTitle = 'روزانہ تاریخ کے لحاظ سے تفصیل';
  static const String fieldMonthsLasting = 'کتنے مہینے چلے گا';
  static const String monthsLastingSuffix = 'ماہ';
  static const String milkProfitLabel = 'دودھ کا منافع';
  static const String milkProfitSubtitle = 'دودھ کی آمدنی مائنس یومیہ خوراک';
  static const String overheadExpensesLabel = 'دیگر اخراجات (اوور ہیڈ)';
  static const String animalPurchaseLabel = 'جانور کی خریداری';
  static const String animalPurchaseNote = 'یہ ایک سرمایہ کاری ہے، منافع میں شامل نہیں';
  static const String deletePurchaseConfirmTitle = 'خریداری حذف کریں؟';
  static const String deletePurchaseConfirmBody = 'کیا آپ واقعی یہ خریداری حذف کرنا چاہتے ہیں؟';
  static const String purchaseDeleted = 'خریداری حذف کر دی گئی';
  static const String paymentStatusPaid = 'ادا شدہ';
  static const String paymentStatusPartial = 'جزوی ادائیگی';
  static const String paymentStatusPending = 'زیر التوا';
  // Note: milk_sales' payment_status no longer allows 'credit' (Phase 12).
  static const String totalPurchases = 'کل خریداری';
  static const String totalPayments = 'کل ادائیگی';
  static const String purchasesTab = 'خریداری';
  static const String paymentsTab = 'ادائیگیاں';
  static const String recordPayment = 'رقم ادا کریں';
  static const String fieldAmount = 'رقم';
  static const String linkToPurchaseOptional = 'کسی خریداری سے منسلک کریں (اختیاری)';
  static const String noneOption = 'کوئی نہیں';
  static const String paymentExceedsBalanceWarningTitle = 'زیادہ رقم';
  static const String paymentExceedsBalanceWarningBody =
      'یہ رقم باقی بقایا سے زیادہ ہے۔ یہ ایڈوانس کے طور پر درج ہوگی۔ کیا آپ جاری رکھنا چاہتے ہیں؟';
  static const String paymentSavedSuccess = 'ادائیگی محفوظ ہو گئی';
  static const String paymentMethodCash = 'نقد';
  static const String paymentMethodBank = 'بینک';
  static const String paymentMethodEasypaisa = 'ایزی پیسہ';
  static const String paymentMethodJazzcash = 'جاز کیش';
  static const String paymentMethodOther = 'دیگر';

  // Expenses (اخراجات)
  static const String categoriesTitle = 'کیٹگریز';
  static const String addExpenseTitle = 'خرچہ درج کریں';
  static const String editExpenseTitle = 'خرچہ میں ترمیم';
  static const String fieldCategory = 'کیٹگری';
  static const String fieldTitle = 'عنوان';
  static const String fieldLinkedAnimal = 'متعلقہ جانور';
  static const String expenseSavedSuccess = 'خرچہ محفوظ ہو گیا';
  static const String deleteExpenseConfirmTitle = 'خرچہ حذف کریں؟';
  static const String deleteExpenseConfirmBody = 'کیا آپ واقعی یہ خرچہ حذف کرنا چاہتے ہیں؟';
  static const String expenseDeleted = 'خرچہ حذف کر دیا گیا';
  static const String noExpensesFound = 'ابھی کوئی خرچہ درج نہیں';
  static const String filterAmountRange = 'رقم کی حد';
  static const String minAmount = 'کم از کم';
  static const String maxAmount = 'زیادہ سے زیادہ';
  static const String addCategoryTitle = 'نئی کیٹگری شامل کریں';
  static const String renameCategoryTitle = 'کیٹگری کا نام تبدیل کریں';
  static const String categoryInUseCannotDelete =
      'اس کیٹگری میں اخراجات موجود ہیں، اس لیے اسے غیر فعال کیا جا رہا ہے';
  static const String categoryDeactivated = 'کیٹگری غیر فعال کر دی گئی';
  static const String categoryDeleted = 'کیٹگری حذف کر دی گئی';
  static const String categorySavedSuccess = 'کیٹگری محفوظ ہو گئی';
  static const String fieldUnit = 'یونٹ';
  static const String categoryBreakdown = 'کیٹگری کے حساب سے';

  // Workers & salary (مزدور)
  static const String workersTitle = 'مزدور';
  static const String addWorkerTitle = 'نیا مزدور شامل کریں';
  static const String editWorkerTitle = 'مزدور میں ترمیم';
  static const String fieldWorkerName = 'نام';
  static const String fieldCnic = 'شناختی کارڈ';
  static const String fieldRole = 'کام/عہدہ';
  static const String fieldMonthlySalary = 'ماہانہ تنخواہ';
  static const String fieldJoinDate = 'تاریخ شمولیت';
  static const String workerSavedSuccess = 'مزدور کامیابی سے محفوظ ہو گیا';
  static const String advanceTaken = 'ایڈوانس لیا';
  static const String salaryPaid = 'تنخواہ ادا کی';
  static const String remainingPayable = 'باقی واجب الادا';
  static const String selectMonth = 'مہینہ منتخب کریں';
  static const String noWorkersFound = 'کوئی مزدور موجود نہیں';
  static const String addFirstWorker = 'پہلا مزدور شامل کریں';
  static const String paymentTypeSalary = 'تنخواہ';
  static const String paymentTypeAdvance = 'ایڈوانس';
  static const String paymentTypeBonus = 'بونس';
  static const String paymentTypeDeduction = 'کٹوتی';
  static const String fieldPaymentType = 'قسم';
  static const String fieldForMonth = 'کس مہینے کی';
  static const String advanceExceedsSalaryWarningTitle = 'زیادہ ایڈوانس';
  static const String advanceExceedsSalaryWarningBody =
      'یہ رقم اس مہینے کی تنخواہ سے زیادہ ہو جائے گی۔ کیا آپ جاری رکھنا چاہتے ہیں؟';
}
