// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'LOG Fitness';

  @override
  String attendanceCellSemantics(String date, String status) {
    return '$date, $status';
  }

  @override
  String attendanceDayMonth(int day, String month) {
    return '$day $month';
  }

  @override
  String get attendanceEmptyMonth =>
      'No visits recorded this month. Your attendance will show up here once you start checking in.';

  @override
  String attendanceHolidayNamed(String name) {
    return 'Holiday: $name';
  }

  @override
  String get attendanceHolidaySheetHint => 'The gym is closed on this day.';

  @override
  String attendanceMonthYear(String month, String year) {
    return '$month $year';
  }

  @override
  String get attendanceNextMonth => 'Next month';

  @override
  String get attendancePreviousMonth => 'Previous month';

  @override
  String get attendanceStatusAbsent => 'Absent';

  @override
  String get attendanceStatusHoliday => 'Holiday';

  @override
  String get attendanceStatusNone => 'No record';

  @override
  String get attendanceStatusOff => 'Day off';

  @override
  String get attendanceStatusPresent => 'Present';

  @override
  String attendanceSummarySemantics(int present, int absent) {
    return '$present present, $absent absent';
  }

  @override
  String get attendanceSummaryTitle => 'Month summary';

  @override
  String get authBack => 'Back';

  @override
  String get authErrorInvalid => 'Card number or PIN is wrong.';

  @override
  String authErrorLocked(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'Too many tries. Try again in $_temp0.';
  }

  @override
  String get authErrorOffline =>
      'No connection. Check your internet and try again.';

  @override
  String get authErrorRateLimited =>
      'Too many attempts from this phone. Please wait a few minutes and try again.';

  @override
  String get authErrorUnknown =>
      'Couldn\'t sign in right now. Please try again.';

  @override
  String get authForgotPinButton => 'Forgot your PIN?';

  @override
  String get authIdentifierInvalid =>
      'Enter a card number (1 to 4 digits) or your 10-digit phone number.';

  @override
  String get authIdentifierLabel => 'Card number or phone';

  @override
  String get authKeyboardDone => 'Done';

  @override
  String get authNotMemberBody =>
      'Your membership is no longer active. Please contact the front desk.';

  @override
  String get authNotMemberTitle => 'Membership not active';

  @override
  String authPinSemantics(int count) {
    return 'PIN, $count of 6 digits entered';
  }

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authSignOut => 'Sign out';

  @override
  String get authSigningIn => 'Signing in';

  @override
  String get bookingsCancel => 'Cancel booking';

  @override
  String bookingsCancelConfirmBody(String name, String when) {
    return '$name, $when';
  }

  @override
  String get bookingsCancelConfirmTitle => 'Cancel this booking?';

  @override
  String get bookingsEmpty => 'No bookings yet';

  @override
  String get bookingsEmptyHint => 'Book a class from the Classes tab.';

  @override
  String get bookingsKeep => 'Keep booking';

  @override
  String get bookingsNoUpcoming => 'Nothing coming up';

  @override
  String get bookingsPast => 'Past';

  @override
  String get bookingsSessionCancelled => 'Class cancelled by the gym';

  @override
  String get bookingsStatusAttended => 'Attended';

  @override
  String get bookingsStatusBooked => 'Booked';

  @override
  String get bookingsStatusCancelled => 'Cancelled';

  @override
  String get bookingsStatusNoShow => 'Missed';

  @override
  String get bookingsStatusWaitlisted => 'On waitlist';

  @override
  String get bookingsTitle => 'My bookings';

  @override
  String get bookingsUpcoming => 'Upcoming';

  @override
  String get bookingsWaitlistNote =>
      'You\'ll move into the class automatically if a spot opens.';

  @override
  String get cancel => 'Cancel';

  @override
  String get checkinCameraErrorBody =>
      'Close other apps that are using the camera, then try again.';

  @override
  String get checkinCameraErrorTitle => 'The camera did not start';

  @override
  String get checkinCameraSemantics =>
      'Camera view. Aim it at the QR code on the door screen.';

  @override
  String get checkinCheckingIn => 'Checking you in…';

  @override
  String get checkinClosedBody => 'The gym is closed right now.';

  @override
  String get checkinClosedTitle => 'Closed';

  @override
  String checkinDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Your membership ends today',
    );
    return '$_temp0';
  }

  @override
  String get checkinDeniedDues => 'You have dues to clear.';

  @override
  String checkinDeniedDuesAmount(String amount) {
    return 'You have $amount due.';
  }

  @override
  String get checkinDeniedExpired => 'Your membership has expired.';

  @override
  String get checkinDeniedFrozen => 'Your membership is frozen.';

  @override
  String get checkinDeniedHint =>
      'Please see the front desk and they will sort it out.';

  @override
  String get checkinDeniedOther => 'We could not let you in this time.';

  @override
  String get checkinDeniedTitle => 'The door stays shut';

  @override
  String get checkinForeignHint =>
      'That is not the gym\'s door code. Look for the QR code on the door screen.';

  @override
  String get checkinInstruction => 'Point at the QR code on the door screen';

  @override
  String get checkinInvalidBody =>
      'That code has expired. Scan the screen again — it refreshes every 30 seconds.';

  @override
  String get checkinInvalidTitle => 'That code has expired';

  @override
  String get checkinNoCameraBody =>
      'This device has no camera we can use. Please ask the front desk to check you in.';

  @override
  String get checkinNoCameraTitle => 'No camera found';

  @override
  String get checkinOfflineBody =>
      'Check your internet connection and try again.';

  @override
  String get checkinOfflineTitle => 'No connection';

  @override
  String checkinOkGreeting(String name) {
    return 'Hi $name';
  }

  @override
  String get checkinOkTitle => 'Door open';

  @override
  String get checkinOkWelcomeBack => 'Welcome back — door open';

  @override
  String get checkinOpenSettings => 'Open settings';

  @override
  String get checkinPermissionBody =>
      'LOG Fitness needs the camera to scan the QR code at the gym door. You can turn it on in Settings.';

  @override
  String get checkinPermissionTitle => 'Camera access is off';

  @override
  String get checkinRateBody => 'Too many tries. Please wait a few minutes.';

  @override
  String get checkinRateTitle => 'Slow down';

  @override
  String get checkinScanAgain => 'Scan again';

  @override
  String get checkinTapToClose => 'Tap anywhere to close';

  @override
  String get checkinTorchOff => 'Turn torch off';

  @override
  String get checkinTorchOn => 'Turn torch on';

  @override
  String get checkinTryAgain => 'Try again';

  @override
  String get checkinUnknownBody =>
      'We could not check you in. Please try again, or see the front desk.';

  @override
  String get checkinUnknownTitle => 'Something went wrong';

  @override
  String get classesBook => 'Book';

  @override
  String get classesBooked => 'Booked';

  @override
  String classesBookedSnack(String name) {
    return 'You\'re booked in for $name.';
  }

  @override
  String get classesCancel => 'Cancel';

  @override
  String get classesCancelledSnack => 'Booking cancelled.';

  @override
  String classesCapacitySemantics(int booked, int capacity) {
    return '$booked of $capacity places taken';
  }

  @override
  String get classesClosed => 'Closed';

  @override
  String get classesDaySelectorLabel => 'Choose a day';

  @override
  String get classesFull => 'Full';

  @override
  String get classesJoinWaitlist => 'Join waitlist';

  @override
  String get classesMyBookings => 'My bookings';

  @override
  String get classesNoClasses => 'No classes this day';

  @override
  String get classesNoClassesHint => 'Pick another day, or check back later.';

  @override
  String get classesOnWaitlist => 'On waitlist';

  @override
  String classesRoom(String room) {
    return 'Room $room';
  }

  @override
  String classesSpotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spots left',
      one: '1 spot left',
    );
    return '$_temp0';
  }

  @override
  String get classesToday => 'Today';

  @override
  String get classesUpdating => 'Updating';

  @override
  String classesWaitlistedSnack(String name) {
    return 'You\'re on the waitlist for $name.';
  }

  @override
  String classesWeekdayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'sun': 'Sun',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get emptyDefault => 'Nothing here yet.';

  @override
  String get failureDuplicate => 'Already exists';

  @override
  String get failureInvalid => 'That would not be valid';

  @override
  String get failureNotFound => 'Not found';

  @override
  String get failureOffline => 'No connection';

  @override
  String get failureRefused => 'Refused';

  @override
  String get failureSignedOut => 'Signed out';

  @override
  String get failureUnknown => 'That did not work';

  @override
  String get gymInfoConfirmPrice =>
      'Please confirm the price at the front desk before paying.';

  @override
  String gymInfoHoliday(String name) {
    return 'Holiday: $name';
  }

  @override
  String get gymInfoHoursTitle => 'Opening hours';

  @override
  String get gymInfoRegularHoursNote =>
      'Based on regular hours; holidays may differ.';

  @override
  String get gymInfoSubtitle => 'Hours, contact and programs';

  @override
  String get gymInfoTitle => 'Gym info';

  @override
  String get gymInfoUnavailable =>
      'Gym info isn\'t available right now. Please ask at the front desk.';

  @override
  String get homeActiveOpen => 'Active';

  @override
  String get homeAmountDue => 'Amount due';

  @override
  String get homeAmountDueHint => 'Pay at the front desk.';

  @override
  String get homeBookings => 'My bookings';

  @override
  String get homeBookingsSubtitle => 'Classes you\'ve booked';

  @override
  String homeCardNo(String number) {
    return 'NO. $number';
  }

  @override
  String homeDaysLeftLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days left',
      one: 'day left',
    );
    return '$_temp0';
  }

  @override
  String get homeEndsLabel => 'Ends';

  @override
  String homeExpiredAgoLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days ago',
      one: 'day ago',
    );
    return '$_temp0';
  }

  @override
  String get homeExpiredHint =>
      'Request a renewal and the front desk will get you back in.';

  @override
  String get homeExpiringHint =>
      'Your plan ends soon. Request a renewal so you don\'t miss a day.';

  @override
  String get homeFrozen => 'Frozen';

  @override
  String get homeFrozenHint =>
      'Your membership is paused. Ask the front desk to resume it.';

  @override
  String homeGreeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get homeLastDay => 'Last day';

  @override
  String get homeLastDayHint => 'Your plan ends today.';

  @override
  String homeLastUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String get homeMembershipEnded => 'Membership ended';

  @override
  String get homeMessages => 'Messages';

  @override
  String get homeMessagesSubtitle => 'Notes from the gym';

  @override
  String get homeNoPlan => 'No active plan';

  @override
  String get homeNoPlanHint => 'Ask the front desk about a plan.';

  @override
  String get homePlanLabel => 'Plan';

  @override
  String get homeRenewButton => 'Request renewal';

  @override
  String get homeRenewNoMember =>
      'We couldn\'t find an active membership on this account. Please contact the front desk.';

  @override
  String get homeRenewNoteLabel => 'Note (optional)';

  @override
  String get homeRenewPhoneLabel => 'Phone (optional)';

  @override
  String homeRenewRequestedAt(String time) {
    return 'Requested at $time. The front desk will call you.';
  }

  @override
  String get homeRenewRequestedButton => 'Request sent';

  @override
  String get homeRenewRequestedNow =>
      'Requested just now. The front desk will call you.';

  @override
  String homeRenewRequestedOn(String date, String time) {
    return 'Requested $date at $time. The front desk will call you.';
  }

  @override
  String get homeRenewSend => 'Send request';

  @override
  String get homeRenewSending => 'Sending';

  @override
  String get homeRenewSent => 'Request sent. The front desk will call you.';

  @override
  String get homeRenewSheetBody =>
      'The front desk will get your request and call you. You pay at the counter. Nothing is charged here.';

  @override
  String get homeRenewSheetTitle => 'Request renewal';

  @override
  String get homeRenewTooSoon =>
      'You asked a moment ago. The front desk already has your request.';

  @override
  String homeSessionsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions left',
      one: '1 session left',
    );
    return '$_temp0';
  }

  @override
  String homeStaleBanner(String time) {
    return 'Couldn\'t refresh. Showing what we had at $time.';
  }

  @override
  String get homeStatusActive => 'Active';

  @override
  String get homeStatusExpired => 'Expired';

  @override
  String get homeStatusExpiring => 'Expiring soon';

  @override
  String get homeStatusFrozen => 'Frozen';

  @override
  String get homeStatusNone => 'No plan';

  @override
  String get homeStatusUpcoming => 'Upcoming';

  @override
  String homeUpcomingOn(String date) {
    return 'Starts $date';
  }

  @override
  String get homeUpcomingSoon => 'Starts soon';

  @override
  String get loading => 'Loading';

  @override
  String get messagesChannelEmail => 'Email';

  @override
  String get messagesChannelSms => 'SMS';

  @override
  String get messagesChannelViber => 'Viber';

  @override
  String get messagesEmpty => 'No messages yet';

  @override
  String get messagesEmptyHint => 'Messages from the gym will appear here.';

  @override
  String get messagesEventAnnouncement => 'Announcement';

  @override
  String get messagesEventBirthdayGreeting => 'Birthday greeting';

  @override
  String get messagesEventCustomMessage => 'Message from the gym';

  @override
  String get messagesEventDuesCleared => 'Balance cleared';

  @override
  String get messagesEventDuesReminder => 'Dues reminder';

  @override
  String get messagesEventMemberWelcome => 'Welcome';

  @override
  String get messagesEventMembershipRenewed => 'Membership renewed';

  @override
  String get messagesEventOther => 'Message from the gym';

  @override
  String get messagesEventPaymentReceived => 'Payment receipt';

  @override
  String get messagesEventRenewalReminder => 'Renewal reminder';

  @override
  String messagesHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String get messagesJustNow => 'Just now';

  @override
  String get messagesMarkAllRead => 'Mark all read';

  @override
  String messagesMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String get messagesTitle => 'Messages';

  @override
  String get messagesUnread => 'Unread';

  @override
  String get offline => 'You\'re offline';

  @override
  String get ok => 'OK';

  @override
  String get paymentsAllSettled => 'All settled - nothing is due';

  @override
  String get paymentsAmountDue => 'Amount due';

  @override
  String get paymentsDiscount => 'Discount';

  @override
  String get paymentsDue => 'Due';

  @override
  String get paymentsEmptyInvoices =>
      'No invoices yet. They appear here when you join or renew.';

  @override
  String get paymentsEmptyPayments =>
      'No payments yet. Payments you make at the front desk appear here.';

  @override
  String paymentsIssuedOn(String date) {
    return 'Issued $date';
  }

  @override
  String get paymentsKindPayment => 'Payment';

  @override
  String get paymentsKindRefund => 'Refund';

  @override
  String get paymentsKindReversal => 'Reversed';

  @override
  String get paymentsMethodBank => 'Bank transfer';

  @override
  String get paymentsMethodCard => 'Card';

  @override
  String get paymentsMethodCash => 'Cash';

  @override
  String get paymentsMethodEsewa => 'eSewa';

  @override
  String get paymentsMethodFonepay => 'Fonepay';

  @override
  String get paymentsMethodKhalti => 'Khalti';

  @override
  String paymentsMethodOnDate(String method, String date) {
    return '$method - $date';
  }

  @override
  String paymentsMonthYear(String month, String year) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'January',
      'm2': 'February',
      'm3': 'March',
      'm4': 'April',
      'm5': 'May',
      'm6': 'June',
      'm7': 'July',
      'm8': 'August',
      'm9': 'September',
      'm10': 'October',
      'm11': 'November',
      'm12': 'December',
      'other': '',
    });
    return '$_temp0 $year';
  }

  @override
  String get paymentsOnThisInvoice => 'Payments on this invoice';

  @override
  String get paymentsPaid => 'Paid';

  @override
  String paymentsPaidAndDue(String paid, String due) {
    return 'Paid $paid - Due $due';
  }

  @override
  String paymentsPaidOnly(String amount) {
    return 'Paid $amount';
  }

  @override
  String get paymentsPayAtDesk => 'Please pay at the front desk.';

  @override
  String paymentsReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get paymentsStatusPaid => 'Paid';

  @override
  String get paymentsStatusPartial => 'Partly paid';

  @override
  String get paymentsStatusUnpaid => 'Unpaid';

  @override
  String get paymentsStatusVoid => 'Void';

  @override
  String get paymentsSubtotal => 'Subtotal';

  @override
  String get paymentsTabInvoices => 'Invoices';

  @override
  String get paymentsTabPayments => 'Payments';

  @override
  String get paymentsTotal => 'Total';

  @override
  String get paymentsTotalPaid => 'Total paid';

  @override
  String get pinResetBack => 'Back to sign in';

  @override
  String get pinResetBody =>
      'Enter your card number or phone. We\'ll let the front desk know.';

  @override
  String get pinResetFailed =>
      'Couldn\'t send. Check your connection and try again.';

  @override
  String get pinResetNoSms => 'No SMS? Visit reception with your card.';

  @override
  String get pinResetRateLimited =>
      'Too many requests. Try again later or visit reception.';

  @override
  String get pinResetSentDeskBody =>
      'The front desk has your request. Visit reception with your card or photo ID to get a new PIN — they may also text it to you.';

  @override
  String get pinResetSentDeskTitle => 'Request sent';

  @override
  String get pinResetSentSmsBody =>
      'If this matches a member, we\'ll text a new PIN to the phone registered with the gym. It can take a few minutes.';

  @override
  String get pinResetSentSmsTitle => 'Check your messages';

  @override
  String get pinResetSubmit => 'Request new PIN';

  @override
  String get pinResetTitle => 'Get a new PIN';

  @override
  String get profileBranch => 'Home branch';

  @override
  String get profileCardNo => 'Card number';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileLanguageEnglish => 'English';

  @override
  String get profileLanguageNepali => 'नेपाली';

  @override
  String get profileMemberCode => 'Member code';

  @override
  String get profileMessages => 'Messages';

  @override
  String get profileNoCard => 'No card yet';

  @override
  String get profilePhone => 'Phone';

  @override
  String get profilePhotoAdjust => 'Move and scale';

  @override
  String get profilePhotoCameraDenied =>
      'Camera access is off. Allow it in Settings to take a photo.';

  @override
  String get profilePhotoChange => 'Change your photo';

  @override
  String get profilePhotoFailed =>
      'Your photo was not saved. Please try again.';

  @override
  String get profilePhotoLibrary => 'Choose from library';

  @override
  String get profilePhotoLibraryDenied =>
      'Photo access is off. Allow it in Settings to choose a photo.';

  @override
  String get profilePhotoOffline =>
      'No connection, so your photo was not saved.';

  @override
  String get profilePhotoPickFailed =>
      'Could not open that photo. Please try again.';

  @override
  String get profilePhotoRotate => 'Rotate';

  @override
  String get profilePhotoSaved => 'Photo updated';

  @override
  String get profilePhotoTake => 'Take photo';

  @override
  String get profilePhotoUploading => 'Uploading your photo';

  @override
  String get profilePhotoUse => 'Use photo';

  @override
  String get profilePhotoZoom => 'Zoom';

  @override
  String get profileSectionAbout => 'About';

  @override
  String get profileSectionDetails => 'Your details';

  @override
  String get profileSectionPreferences => 'Preferences';

  @override
  String get profileSignOut => 'Sign out';

  @override
  String get profileSignOutConfirmBody =>
      'You\'ll need your card number or phone and your PIN to sign in again.';

  @override
  String get profileSignOutConfirmTitle => 'Sign out?';

  @override
  String get profileTheme => 'Appearance';

  @override
  String get profileThemeDark => 'Dark';

  @override
  String get profileThemeLight => 'Light';

  @override
  String get profileThemeSystem => 'System';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileVersion => 'App version';

  @override
  String get qrCheckAgain => 'Check again';

  @override
  String get qrExpired => 'Code expired';

  @override
  String get qrHeadline => 'Show this at the door';

  @override
  String get qrLoading => 'Getting your code…';

  @override
  String qrMemberCode(String code) {
    return 'Member $code';
  }

  @override
  String get qrNotEligibleBody =>
      'The door will turn this code away until the front desk has sorted this out. Please see the front desk and we\'ll get you in.';

  @override
  String get qrNotEligibleTitle => 'Check-in isn\'t available right now';

  @override
  String get qrReconnecting => 'Reconnecting…';

  @override
  String get qrReconnectingHint =>
      'No problem. We\'ll keep trying and show a fresh code as soon as we\'re back.';

  @override
  String qrSecondsLeft(int seconds) {
    return 'Refreshes in ${seconds}s';
  }

  @override
  String qrSemanticsLabel(String name) {
    return 'Check-in QR code for $name';
  }

  @override
  String get qrSemanticsLabelNoName => 'Check-in QR code';

  @override
  String get qrSubtitle => 'Your code refreshes by itself.';

  @override
  String get retry => 'Try again';

  @override
  String get snackRetry => 'Retry';

  @override
  String get tabAttendance => 'Attendance';

  @override
  String get tabCheckin => 'Check-in';

  @override
  String get tabClasses => 'Classes';

  @override
  String get tabHome => 'Home';

  @override
  String get tabPayments => 'Payments';

  @override
  String get tabProfile => 'Profile';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateCheckFailed => 'Couldn\'t check right now. Try again later.';

  @override
  String get updateChecking => 'Checking…';

  @override
  String updateDialogBody(String version) {
    return 'Version $version of LOG Fitness is ready.';
  }

  @override
  String updateDialogBodyAndroid(String version) {
    return 'Version $version of LOG Fitness is ready. Tap Update to download it, then open the downloaded file to install.';
  }

  @override
  String get updateIosAutoHint =>
      'iPhone installs updates itself when Settings > App Store > App Updates is on.';

  @override
  String get updateLater => 'Later';

  @override
  String get updateNow => 'Update';

  @override
  String get updateUpToDate => 'You have the latest version';

  @override
  String updateVersionLine(String version) {
    return 'Version $version';
  }

  @override
  String get welcomeBestValue => 'Best value';

  @override
  String welcomeBookAlready(String day) {
    return 'You\'re already booked for $day.';
  }

  @override
  String get welcomeBookDay => 'Which day will you come?';

  @override
  String get welcomeBookDayGone =>
      'That day is no longer available. Please pick another.';

  @override
  String get welcomeBookDaysFailed => 'Couldn\'t load the days.';

  @override
  String get welcomeBookFailed =>
      'Couldn\'t book your visit. Please try again, or call us.';

  @override
  String get welcomeBookInterest => 'Plan you\'re interested in (optional)';

  @override
  String get welcomeBookInterestNone => 'Not sure yet';

  @override
  String get welcomeBookIntro =>
      'Leave your name and number and pick a day. We\'ll expect you at the front desk.';

  @override
  String get welcomeBookInvalid =>
      'Please check your name, number and day, then try again.';

  @override
  String get welcomeBookMoreDays => 'More days';

  @override
  String get welcomeBookName => 'Your name';

  @override
  String get welcomeBookNoDays =>
      'No days are open for booking right now. Please call us.';

  @override
  String get welcomeBookNote => 'Note (optional)';

  @override
  String welcomeBookNoteCount(String used, String max) {
    return '$used/$max';
  }

  @override
  String get welcomeBookNoteHint =>
      'Anything we should know, like a good time to come';

  @override
  String get welcomeBookOffline =>
      'No connection. Check the network and try again.';

  @override
  String get welcomeBookPhone => 'Mobile number';

  @override
  String get welcomeBookPhoneHelp => '10 digits, starting with 9';

  @override
  String get welcomeBookPhoneHint => '98XXXXXXXX';

  @override
  String get welcomeBookPhoneInvalid =>
      'Enter a 10-digit mobile number starting with 9.';

  @override
  String get welcomeBookRateLimited =>
      'Too many bookings right now. Please try again later.';

  @override
  String get welcomeBookRetry => 'Try again';

  @override
  String get welcomeBookVisit => 'Book a visit';

  @override
  String welcomeBookedBanner(String day) {
    return 'You\'re booked for $day';
  }

  @override
  String get welcomeBookedDone => 'Back to home';

  @override
  String welcomeBookedOn(String day) {
    return 'We\'ll see you on $day. The front desk may call to confirm.';
  }

  @override
  String get welcomeBookedQuestions => 'Questions? Call or message us.';

  @override
  String get welcomeBookedSoon =>
      'We\'ll see you soon. The front desk may call to confirm.';

  @override
  String get welcomeCall => 'Call';

  @override
  String welcomeClock(String period, String time) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'earlyNight': '$time AM',
      'morning': '$time AM',
      'afternoon': '$time PM',
      'evening': '$time PM',
      'lateNight': '$time PM',
      'other': '$time',
    });
    return '$_temp0';
  }

  @override
  String get welcomeClosedNow => 'Closed now';

  @override
  String welcomeClosesAt(String time) {
    return 'Closes at $time';
  }

  @override
  String get welcomeContactTitle => 'Contact';

  @override
  String get welcomeCurrency => 'Rs';

  @override
  String get welcomeDirections => 'Get directions';

  @override
  String get welcomeFeesTitle => 'One-time fees';

  @override
  String get welcomeInstagram => 'Instagram';

  @override
  String get welcomeLandline => 'Landline';

  @override
  String get welcomeLanguageEnglish => 'EN';

  @override
  String get welcomeLanguageNepali => 'ने';

  @override
  String get welcomeLanguageToEnglish => 'Switch to English';

  @override
  String get welcomeLanguageToNepali => 'Switch to Nepali';

  @override
  String get welcomeLogIn => 'Sign in';

  @override
  String welcomeMonthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Jan',
      'm2': 'Feb',
      'm3': 'Mar',
      'm4': 'Apr',
      'm5': 'May',
      'm6': 'Jun',
      'm7': 'Jul',
      'm8': 'Aug',
      'm9': 'Sep',
      'm10': 'Oct',
      'm11': 'Nov',
      'm12': 'Dec',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String welcomeMonthsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'months',
      one: 'month',
    );
    return '$_temp0';
  }

  @override
  String get welcomeOpenFailed => 'Couldn\'t open that. Please try again.';

  @override
  String get welcomeOpenNow => 'Open now';

  @override
  String welcomeOpensAt(String time) {
    return 'Opens at $time';
  }

  @override
  String welcomeOpensDayAt(String day, String time) {
    return 'Opens $day at $time';
  }

  @override
  String welcomeOpensTomorrowAt(String time) {
    return 'Opens tomorrow at $time';
  }

  @override
  String welcomePerMonth(String amount) {
    return '$amount / month';
  }

  @override
  String get welcomePlansSubtitle =>
      'Pick a length to see the price. Longer plans cost less each month.';

  @override
  String get welcomePlansTitle => 'Plans & prices';

  @override
  String get welcomeProgramsTitle => 'What you can train';

  @override
  String welcomeRatingSemantics(String rating) {
    return '$rating out of 5 stars';
  }

  @override
  String get welcomeReviewsReadAll => 'Read all on Google';

  @override
  String get welcomeReviewsTitle => 'What members say';

  @override
  String get welcomeShopNote => 'Ask at the front desk.';

  @override
  String get welcomeShopTitle => 'Supplement bar';

  @override
  String get welcomeTikTok => 'TikTok';

  @override
  String get welcomeToday => 'Today';

  @override
  String get welcomeTomorrow => 'Tomorrow';

  @override
  String get welcomeTrainingTitle => 'Personal training';

  @override
  String get welcomeVisitBooked => 'Visit booked';

  @override
  String welcomeVisitDate(String weekday, String day, String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'January',
      'm2': 'February',
      'm3': 'March',
      'm4': 'April',
      'm5': 'May',
      'm6': 'June',
      'm7': 'July',
      'm8': 'August',
      'm9': 'September',
      'm10': 'October',
      'm11': 'November',
      'm12': 'December',
      'other': '',
    });
    return '$weekday, $day $_temp0';
  }

  @override
  String get welcomeVisitTitle => 'Visit us';

  @override
  String welcomeWasPrice(String amount) {
    return 'Was $amount';
  }

  @override
  String get welcomeWebsite => 'Website';

  @override
  String welcomeWeekday(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'sun': 'Sunday',
      'mon': 'Monday',
      'tue': 'Tuesday',
      'wed': 'Wednesday',
      'thu': 'Thursday',
      'fri': 'Friday',
      'sat': 'Saturday',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String welcomeWeekdayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'sun': 'Sun',
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get welcomeWhatsApp => 'WhatsApp';
}
