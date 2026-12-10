import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ne.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ne'),
  ];

  /// Store name of the app.
  ///
  /// In en, this message translates to:
  /// **'LOG Fitness'**
  String get appName;

  /// Screen-reader label for one calendar day, e.g. '3 November, present'.
  ///
  /// In en, this message translates to:
  /// **'{date}, {status}'**
  String attendanceCellSemantics(String date, String status);

  /// A day and month name, e.g. '3 November'.
  ///
  /// In en, this message translates to:
  /// **'{day} {month}'**
  String attendanceDayMonth(int day, String month);

  /// No description provided for @attendanceEmptyMonth.
  ///
  /// In en, this message translates to:
  /// **'No visits recorded this month. Your attendance will show up here once you start checking in.'**
  String get attendanceEmptyMonth;

  /// Cell description for a holiday that has a name.
  ///
  /// In en, this message translates to:
  /// **'Holiday: {name}'**
  String attendanceHolidayNamed(String name);

  /// No description provided for @attendanceHolidaySheetHint.
  ///
  /// In en, this message translates to:
  /// **'The gym is closed on this day.'**
  String get attendanceHolidaySheetHint;

  /// Calendar header, e.g. 'November 2026'. Year is shown with ASCII digits.
  ///
  /// In en, this message translates to:
  /// **'{month} {year}'**
  String attendanceMonthYear(String month, String year);

  /// No description provided for @attendanceNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get attendanceNextMonth;

  /// No description provided for @attendancePreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get attendancePreviousMonth;

  /// No description provided for @attendanceStatusAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get attendanceStatusAbsent;

  /// No description provided for @attendanceStatusHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get attendanceStatusHoliday;

  /// No description provided for @attendanceStatusNone.
  ///
  /// In en, this message translates to:
  /// **'No record'**
  String get attendanceStatusNone;

  /// No description provided for @attendanceStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get attendanceStatusOff;

  /// No description provided for @attendanceStatusPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get attendanceStatusPresent;

  /// Screen-reader summary of the month's counts.
  ///
  /// In en, this message translates to:
  /// **'{present} present, {absent} absent'**
  String attendanceSummarySemantics(int present, int absent);

  /// No description provided for @attendanceSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Month summary'**
  String get attendanceSummaryTitle;

  /// No description provided for @authBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get authBack;

  /// No description provided for @authErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Card number or PIN is wrong.'**
  String get authErrorInvalid;

  /// No description provided for @authErrorLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again in {minutes, plural, =1{1 minute} other{{minutes} minutes}}.'**
  String authErrorLocked(int minutes);

  /// No description provided for @authErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get authErrorOffline;

  /// No description provided for @authErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts from this phone. Please wait a few minutes and try again.'**
  String get authErrorRateLimited;

  /// No description provided for @authErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in right now. Please try again.'**
  String get authErrorUnknown;

  /// No description provided for @authForgotPinButton.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN?'**
  String get authForgotPinButton;

  /// No description provided for @authIdentifierInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a card number (1 to 4 digits) or your 10-digit phone number.'**
  String get authIdentifierInvalid;

  /// No description provided for @authIdentifierLabel.
  ///
  /// In en, this message translates to:
  /// **'Card number or phone'**
  String get authIdentifierLabel;

  /// No description provided for @authKeyboardDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get authKeyboardDone;

  /// No description provided for @authNotMemberBody.
  ///
  /// In en, this message translates to:
  /// **'Your membership is no longer active. Please contact the front desk.'**
  String get authNotMemberBody;

  /// No description provided for @authNotMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Membership not active'**
  String get authNotMemberTitle;

  /// No description provided for @authPinSemantics.
  ///
  /// In en, this message translates to:
  /// **'PIN, {count} of 6 digits entered'**
  String authPinSemantics(int count);

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get authSignOut;

  /// No description provided for @authSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in'**
  String get authSigningIn;

  /// No description provided for @bookingsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get bookingsCancel;

  /// No description provided for @bookingsCancelConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name}, {when}'**
  String bookingsCancelConfirmBody(String name, String when);

  /// No description provided for @bookingsCancelConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get bookingsCancelConfirmTitle;

  /// No description provided for @bookingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet'**
  String get bookingsEmpty;

  /// No description provided for @bookingsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Book a class from the Classes tab.'**
  String get bookingsEmptyHint;

  /// No description provided for @bookingsKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get bookingsKeep;

  /// No description provided for @bookingsNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Nothing coming up'**
  String get bookingsNoUpcoming;

  /// No description provided for @bookingsPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get bookingsPast;

  /// No description provided for @bookingsSessionCancelled.
  ///
  /// In en, this message translates to:
  /// **'Class cancelled by the gym'**
  String get bookingsSessionCancelled;

  /// No description provided for @bookingsStatusAttended.
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get bookingsStatusAttended;

  /// No description provided for @bookingsStatusBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get bookingsStatusBooked;

  /// No description provided for @bookingsStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingsStatusCancelled;

  /// No description provided for @bookingsStatusNoShow.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get bookingsStatusNoShow;

  /// No description provided for @bookingsStatusWaitlisted.
  ///
  /// In en, this message translates to:
  /// **'On waitlist'**
  String get bookingsStatusWaitlisted;

  /// No description provided for @bookingsTitle.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get bookingsTitle;

  /// No description provided for @bookingsUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get bookingsUpcoming;

  /// No description provided for @bookingsWaitlistNote.
  ///
  /// In en, this message translates to:
  /// **'You\'ll move into the class automatically if a spot opens.'**
  String get bookingsWaitlistNote;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @checkinCameraErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Close other apps that are using the camera, then try again.'**
  String get checkinCameraErrorBody;

  /// No description provided for @checkinCameraErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The camera did not start'**
  String get checkinCameraErrorTitle;

  /// No description provided for @checkinCameraSemantics.
  ///
  /// In en, this message translates to:
  /// **'Camera view. Aim it at the QR code on the door screen.'**
  String get checkinCameraSemantics;

  /// No description provided for @checkinCheckingIn.
  ///
  /// In en, this message translates to:
  /// **'Checking you in…'**
  String get checkinCheckingIn;

  /// No description provided for @checkinClosedBody.
  ///
  /// In en, this message translates to:
  /// **'The gym is closed right now.'**
  String get checkinClosedBody;

  /// No description provided for @checkinClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get checkinClosedTitle;

  /// Days of membership remaining, shown on the success screen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Your membership ends today} =1{1 day left} other{{count} days left}}'**
  String checkinDaysLeft(int count);

  /// No description provided for @checkinDeniedDues.
  ///
  /// In en, this message translates to:
  /// **'You have dues to clear.'**
  String get checkinDeniedDues;

  /// Dues owed; amount is already formatted with the currency.
  ///
  /// In en, this message translates to:
  /// **'You have {amount} due.'**
  String checkinDeniedDuesAmount(String amount);

  /// No description provided for @checkinDeniedExpired.
  ///
  /// In en, this message translates to:
  /// **'Your membership has expired.'**
  String get checkinDeniedExpired;

  /// No description provided for @checkinDeniedFrozen.
  ///
  /// In en, this message translates to:
  /// **'Your membership is frozen.'**
  String get checkinDeniedFrozen;

  /// No description provided for @checkinDeniedHint.
  ///
  /// In en, this message translates to:
  /// **'Please see the front desk and they will sort it out.'**
  String get checkinDeniedHint;

  /// No description provided for @checkinDeniedOther.
  ///
  /// In en, this message translates to:
  /// **'We could not let you in this time.'**
  String get checkinDeniedOther;

  /// No description provided for @checkinDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'The door stays shut'**
  String get checkinDeniedTitle;

  /// No description provided for @checkinForeignHint.
  ///
  /// In en, this message translates to:
  /// **'That is not the gym\'s door code. Look for the QR code on the door screen.'**
  String get checkinForeignHint;

  /// No description provided for @checkinInstruction.
  ///
  /// In en, this message translates to:
  /// **'Point at the QR code on the door screen'**
  String get checkinInstruction;

  /// No description provided for @checkinInvalidBody.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Scan the screen again — it refreshes every 30 seconds.'**
  String get checkinInvalidBody;

  /// No description provided for @checkinInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'That code has expired'**
  String get checkinInvalidTitle;

  /// No description provided for @checkinNoCameraBody.
  ///
  /// In en, this message translates to:
  /// **'This device has no camera we can use. Please ask the front desk to check you in.'**
  String get checkinNoCameraBody;

  /// No description provided for @checkinNoCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'No camera found'**
  String get checkinNoCameraTitle;

  /// No description provided for @checkinOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again.'**
  String get checkinOfflineBody;

  /// No description provided for @checkinOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get checkinOfflineTitle;

  /// Greeting on the success screen, with the member's first name.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}'**
  String checkinOkGreeting(String name);

  /// No description provided for @checkinOkTitle.
  ///
  /// In en, this message translates to:
  /// **'Door open'**
  String get checkinOkTitle;

  /// No description provided for @checkinOkWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back — door open'**
  String get checkinOkWelcomeBack;

  /// No description provided for @checkinOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get checkinOpenSettings;

  /// No description provided for @checkinPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'LOG Fitness needs the camera to scan the QR code at the gym door. You can turn it on in Settings.'**
  String get checkinPermissionBody;

  /// No description provided for @checkinPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off'**
  String get checkinPermissionTitle;

  /// No description provided for @checkinRateBody.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait a few minutes.'**
  String get checkinRateBody;

  /// No description provided for @checkinRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Slow down'**
  String get checkinRateTitle;

  /// No description provided for @checkinScanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get checkinScanAgain;

  /// No description provided for @checkinTapToClose.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere to close'**
  String get checkinTapToClose;

  /// No description provided for @checkinTorchOff.
  ///
  /// In en, this message translates to:
  /// **'Turn torch off'**
  String get checkinTorchOff;

  /// No description provided for @checkinTorchOn.
  ///
  /// In en, this message translates to:
  /// **'Turn torch on'**
  String get checkinTorchOn;

  /// No description provided for @checkinTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get checkinTryAgain;

  /// No description provided for @checkinUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'We could not check you in. Please try again, or see the front desk.'**
  String get checkinUnknownBody;

  /// No description provided for @checkinUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get checkinUnknownTitle;

  /// No description provided for @classesBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get classesBook;

  /// No description provided for @classesBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get classesBooked;

  /// No description provided for @classesBookedSnack.
  ///
  /// In en, this message translates to:
  /// **'You\'re booked in for {name}.'**
  String classesBookedSnack(String name);

  /// No description provided for @classesCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get classesCancel;

  /// No description provided for @classesCancelledSnack.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled.'**
  String get classesCancelledSnack;

  /// No description provided for @classesCapacitySemantics.
  ///
  /// In en, this message translates to:
  /// **'{booked} of {capacity} places taken'**
  String classesCapacitySemantics(int booked, int capacity);

  /// No description provided for @classesClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get classesClosed;

  /// No description provided for @classesDaySelectorLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose a day'**
  String get classesDaySelectorLabel;

  /// No description provided for @classesFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get classesFull;

  /// No description provided for @classesJoinWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Join waitlist'**
  String get classesJoinWaitlist;

  /// No description provided for @classesMyBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get classesMyBookings;

  /// No description provided for @classesNoClasses.
  ///
  /// In en, this message translates to:
  /// **'No classes this day'**
  String get classesNoClasses;

  /// No description provided for @classesNoClassesHint.
  ///
  /// In en, this message translates to:
  /// **'Pick another day, or check back later.'**
  String get classesNoClassesHint;

  /// No description provided for @classesOnWaitlist.
  ///
  /// In en, this message translates to:
  /// **'On waitlist'**
  String get classesOnWaitlist;

  /// No description provided for @classesRoom.
  ///
  /// In en, this message translates to:
  /// **'Room {room}'**
  String classesRoom(String room);

  /// No description provided for @classesSpotsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot left} other{{count} spots left}}'**
  String classesSpotsLeft(int count);

  /// No description provided for @classesToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get classesToday;

  /// No description provided for @classesUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get classesUpdating;

  /// No description provided for @classesWaitlistedSnack.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waitlist for {name}.'**
  String classesWaitlistedSnack(String name);

  /// No description provided for @classesWeekdayShort.
  ///
  /// In en, this message translates to:
  /// **'{day, select, mon{Mon} tue{Tue} wed{Wed} thu{Thu} fri{Fri} sat{Sat} sun{Sun} other{}}'**
  String classesWeekdayShort(String day);

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @emptyDefault.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get emptyDefault;

  /// No description provided for @failureDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Already exists'**
  String get failureDuplicate;

  /// No description provided for @failureInvalid.
  ///
  /// In en, this message translates to:
  /// **'That would not be valid'**
  String get failureInvalid;

  /// No description provided for @failureNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get failureNotFound;

  /// No description provided for @failureOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get failureOffline;

  /// No description provided for @failureRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get failureRefused;

  /// No description provided for @failureSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get failureSignedOut;

  /// No description provided for @failureUnknown.
  ///
  /// In en, this message translates to:
  /// **'That did not work'**
  String get failureUnknown;

  /// No description provided for @gymInfoConfirmPrice.
  ///
  /// In en, this message translates to:
  /// **'Please confirm the price at the front desk before paying.'**
  String get gymInfoConfirmPrice;

  /// No description provided for @gymInfoHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday: {name}'**
  String gymInfoHoliday(String name);

  /// No description provided for @gymInfoHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get gymInfoHoursTitle;

  /// No description provided for @gymInfoRegularHoursNote.
  ///
  /// In en, this message translates to:
  /// **'Based on regular hours; holidays may differ.'**
  String get gymInfoRegularHoursNote;

  /// No description provided for @gymInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hours, contact and programs'**
  String get gymInfoSubtitle;

  /// No description provided for @gymInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Gym info'**
  String get gymInfoTitle;

  /// No description provided for @gymInfoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Gym info isn\'t available right now. Please ask at the front desk.'**
  String get gymInfoUnavailable;

  /// No description provided for @homeActiveOpen.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get homeActiveOpen;

  /// No description provided for @homeAmountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get homeAmountDue;

  /// No description provided for @homeAmountDueHint.
  ///
  /// In en, this message translates to:
  /// **'Pay at the front desk.'**
  String get homeAmountDueHint;

  /// No description provided for @homeBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get homeBookings;

  /// No description provided for @homeBookingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Classes you\'ve booked'**
  String get homeBookingsSubtitle;

  /// No description provided for @homeCardNo.
  ///
  /// In en, this message translates to:
  /// **'NO. {number}'**
  String homeCardNo(String number);

  /// No description provided for @homeDaysLeftLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day left} other{days left}}'**
  String homeDaysLeftLabel(int count);

  /// No description provided for @homeEndsLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get homeEndsLabel;

  /// No description provided for @homeExpiredAgoLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day ago} other{days ago}}'**
  String homeExpiredAgoLabel(int count);

  /// No description provided for @homeExpiredHint.
  ///
  /// In en, this message translates to:
  /// **'Request a renewal and the front desk will get you back in.'**
  String get homeExpiredHint;

  /// No description provided for @homeExpiringHint.
  ///
  /// In en, this message translates to:
  /// **'Your plan ends soon. Request a renewal so you don\'t miss a day.'**
  String get homeExpiringHint;

  /// No description provided for @homeFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get homeFrozen;

  /// No description provided for @homeFrozenHint.
  ///
  /// In en, this message translates to:
  /// **'Your membership is paused. Ask the front desk to resume it.'**
  String get homeFrozenHint;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get homeLastDay;

  /// No description provided for @homeLastDayHint.
  ///
  /// In en, this message translates to:
  /// **'Your plan ends today.'**
  String get homeLastDayHint;

  /// No description provided for @homeLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String homeLastUpdated(String time);

  /// No description provided for @homeMembershipEnded.
  ///
  /// In en, this message translates to:
  /// **'Membership ended'**
  String get homeMembershipEnded;

  /// No description provided for @homeMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get homeMessages;

  /// No description provided for @homeMessagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes from the gym'**
  String get homeMessagesSubtitle;

  /// No description provided for @homeNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No active plan'**
  String get homeNoPlan;

  /// No description provided for @homeNoPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Ask the front desk about a plan.'**
  String get homeNoPlanHint;

  /// No description provided for @homePlanLabel.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get homePlanLabel;

  /// No description provided for @homeRenewButton.
  ///
  /// In en, this message translates to:
  /// **'Request renewal'**
  String get homeRenewButton;

  /// No description provided for @homeRenewNoMember.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find an active membership on this account. Please contact the front desk.'**
  String get homeRenewNoMember;

  /// No description provided for @homeRenewNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get homeRenewNoteLabel;

  /// No description provided for @homeRenewPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get homeRenewPhoneLabel;

  /// No description provided for @homeRenewRequestedAt.
  ///
  /// In en, this message translates to:
  /// **'Requested at {time}. The front desk will call you.'**
  String homeRenewRequestedAt(String time);

  /// No description provided for @homeRenewRequestedButton.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get homeRenewRequestedButton;

  /// No description provided for @homeRenewRequestedNow.
  ///
  /// In en, this message translates to:
  /// **'Requested just now. The front desk will call you.'**
  String get homeRenewRequestedNow;

  /// No description provided for @homeRenewRequestedOn.
  ///
  /// In en, this message translates to:
  /// **'Requested {date} at {time}. The front desk will call you.'**
  String homeRenewRequestedOn(String date, String time);

  /// No description provided for @homeRenewSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get homeRenewSend;

  /// No description provided for @homeRenewSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get homeRenewSending;

  /// No description provided for @homeRenewSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The front desk will call you.'**
  String get homeRenewSent;

  /// No description provided for @homeRenewSheetBody.
  ///
  /// In en, this message translates to:
  /// **'The front desk will get your request and call you. You pay at the counter. Nothing is charged here.'**
  String get homeRenewSheetBody;

  /// No description provided for @homeRenewSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Request renewal'**
  String get homeRenewSheetTitle;

  /// No description provided for @homeRenewTooSoon.
  ///
  /// In en, this message translates to:
  /// **'You asked a moment ago. The front desk already has your request.'**
  String get homeRenewTooSoon;

  /// No description provided for @homeSessionsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session left} other{{count} sessions left}}'**
  String homeSessionsLeft(int count);

  /// No description provided for @homeStaleBanner.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh. Showing what we had at {time}.'**
  String homeStaleBanner(String time);

  /// No description provided for @homeStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get homeStatusActive;

  /// No description provided for @homeStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get homeStatusExpired;

  /// No description provided for @homeStatusExpiring.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get homeStatusExpiring;

  /// No description provided for @homeStatusFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get homeStatusFrozen;

  /// No description provided for @homeStatusNone.
  ///
  /// In en, this message translates to:
  /// **'No plan'**
  String get homeStatusNone;

  /// No description provided for @homeStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get homeStatusUpcoming;

  /// No description provided for @homeUpcomingOn.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String homeUpcomingOn(String date);

  /// No description provided for @homeUpcomingSoon.
  ///
  /// In en, this message translates to:
  /// **'Starts soon'**
  String get homeUpcomingSoon;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @messagesChannelEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get messagesChannelEmail;

  /// No description provided for @messagesChannelSms.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get messagesChannelSms;

  /// No description provided for @messagesChannelViber.
  ///
  /// In en, this message translates to:
  /// **'Viber'**
  String get messagesChannelViber;

  /// No description provided for @messagesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get messagesEmpty;

  /// No description provided for @messagesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Messages from the gym will appear here.'**
  String get messagesEmptyHint;

  /// No description provided for @messagesEventAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get messagesEventAnnouncement;

  /// No description provided for @messagesEventBirthdayGreeting.
  ///
  /// In en, this message translates to:
  /// **'Birthday greeting'**
  String get messagesEventBirthdayGreeting;

  /// No description provided for @messagesEventCustomMessage.
  ///
  /// In en, this message translates to:
  /// **'Message from the gym'**
  String get messagesEventCustomMessage;

  /// No description provided for @messagesEventDuesCleared.
  ///
  /// In en, this message translates to:
  /// **'Balance cleared'**
  String get messagesEventDuesCleared;

  /// No description provided for @messagesEventDuesReminder.
  ///
  /// In en, this message translates to:
  /// **'Dues reminder'**
  String get messagesEventDuesReminder;

  /// No description provided for @messagesEventMemberWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get messagesEventMemberWelcome;

  /// No description provided for @messagesEventMembershipRenewed.
  ///
  /// In en, this message translates to:
  /// **'Membership renewed'**
  String get messagesEventMembershipRenewed;

  /// No description provided for @messagesEventOther.
  ///
  /// In en, this message translates to:
  /// **'Message from the gym'**
  String get messagesEventOther;

  /// No description provided for @messagesEventPaymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Payment receipt'**
  String get messagesEventPaymentReceived;

  /// No description provided for @messagesEventRenewalReminder.
  ///
  /// In en, this message translates to:
  /// **'Renewal reminder'**
  String get messagesEventRenewalReminder;

  /// No description provided for @messagesHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String messagesHoursAgo(int count);

  /// No description provided for @messagesJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get messagesJustNow;

  /// No description provided for @messagesMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get messagesMarkAllRead;

  /// No description provided for @messagesMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String messagesMinutesAgo(int count);

  /// No description provided for @messagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messagesTitle;

  /// No description provided for @messagesUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get messagesUnread;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get offline;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @paymentsAllSettled.
  ///
  /// In en, this message translates to:
  /// **'All settled - nothing is due'**
  String get paymentsAllSettled;

  /// No description provided for @paymentsAmountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get paymentsAmountDue;

  /// No description provided for @paymentsDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get paymentsDiscount;

  /// No description provided for @paymentsDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get paymentsDue;

  /// No description provided for @paymentsEmptyInvoices.
  ///
  /// In en, this message translates to:
  /// **'No invoices yet. They appear here when you join or renew.'**
  String get paymentsEmptyInvoices;

  /// No description provided for @paymentsEmptyPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet. Payments you make at the front desk appear here.'**
  String get paymentsEmptyPayments;

  /// No description provided for @paymentsIssuedOn.
  ///
  /// In en, this message translates to:
  /// **'Issued {date}'**
  String paymentsIssuedOn(String date);

  /// No description provided for @paymentsKindPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentsKindPayment;

  /// No description provided for @paymentsKindRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get paymentsKindRefund;

  /// No description provided for @paymentsKindReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get paymentsKindReversal;

  /// No description provided for @paymentsMethodBank.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get paymentsMethodBank;

  /// No description provided for @paymentsMethodCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get paymentsMethodCard;

  /// No description provided for @paymentsMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentsMethodCash;

  /// No description provided for @paymentsMethodEsewa.
  ///
  /// In en, this message translates to:
  /// **'eSewa'**
  String get paymentsMethodEsewa;

  /// No description provided for @paymentsMethodFonepay.
  ///
  /// In en, this message translates to:
  /// **'Fonepay'**
  String get paymentsMethodFonepay;

  /// No description provided for @paymentsMethodKhalti.
  ///
  /// In en, this message translates to:
  /// **'Khalti'**
  String get paymentsMethodKhalti;

  /// No description provided for @paymentsMethodOnDate.
  ///
  /// In en, this message translates to:
  /// **'{method} - {date}'**
  String paymentsMethodOnDate(String method, String date);

  /// No description provided for @paymentsMonthYear.
  ///
  /// In en, this message translates to:
  /// **'{month, select, m1{January} m2{February} m3{March} m4{April} m5{May} m6{June} m7{July} m8{August} m9{September} m10{October} m11{November} m12{December} other{}} {year}'**
  String paymentsMonthYear(String month, String year);

  /// No description provided for @paymentsOnThisInvoice.
  ///
  /// In en, this message translates to:
  /// **'Payments on this invoice'**
  String get paymentsOnThisInvoice;

  /// No description provided for @paymentsPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentsPaid;

  /// No description provided for @paymentsPaidAndDue.
  ///
  /// In en, this message translates to:
  /// **'Paid {paid} - Due {due}'**
  String paymentsPaidAndDue(String paid, String due);

  /// No description provided for @paymentsPaidOnly.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount}'**
  String paymentsPaidOnly(String amount);

  /// No description provided for @paymentsPayAtDesk.
  ///
  /// In en, this message translates to:
  /// **'Please pay at the front desk.'**
  String get paymentsPayAtDesk;

  /// No description provided for @paymentsReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String paymentsReason(String reason);

  /// No description provided for @paymentsStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentsStatusPaid;

  /// No description provided for @paymentsStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly paid'**
  String get paymentsStatusPartial;

  /// No description provided for @paymentsStatusUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get paymentsStatusUnpaid;

  /// No description provided for @paymentsStatusVoid.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get paymentsStatusVoid;

  /// No description provided for @paymentsSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get paymentsSubtotal;

  /// No description provided for @paymentsTabInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get paymentsTabInvoices;

  /// No description provided for @paymentsTabPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentsTabPayments;

  /// No description provided for @paymentsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get paymentsTotal;

  /// No description provided for @paymentsTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get paymentsTotalPaid;

  /// No description provided for @pinResetBack.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get pinResetBack;

  /// No description provided for @pinResetBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your card number or phone. We\'ll let the front desk know.'**
  String get pinResetBody;

  /// No description provided for @pinResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send. Check your connection and try again.'**
  String get pinResetFailed;

  /// No description provided for @pinResetNoSms.
  ///
  /// In en, this message translates to:
  /// **'No SMS? Visit reception with your card.'**
  String get pinResetNoSms;

  /// No description provided for @pinResetRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Try again later or visit reception.'**
  String get pinResetRateLimited;

  /// No description provided for @pinResetSentDeskBody.
  ///
  /// In en, this message translates to:
  /// **'The front desk has your request. Visit reception with your card or photo ID to get a new PIN — they may also text it to you.'**
  String get pinResetSentDeskBody;

  /// No description provided for @pinResetSentDeskTitle.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get pinResetSentDeskTitle;

  /// No description provided for @pinResetSentSmsBody.
  ///
  /// In en, this message translates to:
  /// **'If this matches a member, we\'ll text a new PIN to the phone registered with the gym. It can take a few minutes.'**
  String get pinResetSentSmsBody;

  /// No description provided for @pinResetSentSmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your messages'**
  String get pinResetSentSmsTitle;

  /// No description provided for @pinResetSubmit.
  ///
  /// In en, this message translates to:
  /// **'Request new PIN'**
  String get pinResetSubmit;

  /// No description provided for @pinResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Get a new PIN'**
  String get pinResetTitle;

  /// No description provided for @profileBranch.
  ///
  /// In en, this message translates to:
  /// **'Home branch'**
  String get profileBranch;

  /// No description provided for @profileCardNo.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get profileCardNo;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguage;

  /// No description provided for @profileLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get profileLanguageEnglish;

  /// No description provided for @profileLanguageNepali.
  ///
  /// In en, this message translates to:
  /// **'नेपाली'**
  String get profileLanguageNepali;

  /// No description provided for @profileMemberCode.
  ///
  /// In en, this message translates to:
  /// **'Member code'**
  String get profileMemberCode;

  /// No description provided for @profileMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get profileMessages;

  /// No description provided for @profileNoCard.
  ///
  /// In en, this message translates to:
  /// **'No card yet'**
  String get profileNoCard;

  /// No description provided for @profilePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get profilePhone;

  /// No description provided for @profilePhotoAdjust.
  ///
  /// In en, this message translates to:
  /// **'Move and scale'**
  String get profilePhotoAdjust;

  /// No description provided for @profilePhotoCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off. Allow it in Settings to take a photo.'**
  String get profilePhotoCameraDenied;

  /// No description provided for @profilePhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Change your photo'**
  String get profilePhotoChange;

  /// No description provided for @profilePhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Your photo was not saved. Please try again.'**
  String get profilePhotoFailed;

  /// No description provided for @profilePhotoLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get profilePhotoLibrary;

  /// No description provided for @profilePhotoLibraryDenied.
  ///
  /// In en, this message translates to:
  /// **'Photo access is off. Allow it in Settings to choose a photo.'**
  String get profilePhotoLibraryDenied;

  /// No description provided for @profilePhotoOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection, so your photo was not saved.'**
  String get profilePhotoOffline;

  /// No description provided for @profilePhotoPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open that photo. Please try again.'**
  String get profilePhotoPickFailed;

  /// No description provided for @profilePhotoRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get profilePhotoRotate;

  /// No description provided for @profilePhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'Photo updated'**
  String get profilePhotoSaved;

  /// No description provided for @profilePhotoTake.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get profilePhotoTake;

  /// No description provided for @profilePhotoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading your photo'**
  String get profilePhotoUploading;

  /// No description provided for @profilePhotoUse.
  ///
  /// In en, this message translates to:
  /// **'Use photo'**
  String get profilePhotoUse;

  /// No description provided for @profilePhotoZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get profilePhotoZoom;

  /// No description provided for @profileSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get profileSectionAbout;

  /// No description provided for @profileSectionDetails.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get profileSectionDetails;

  /// No description provided for @profileSectionPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get profileSectionPreferences;

  /// No description provided for @profileSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get profileSignOut;

  /// No description provided for @profileSignOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need your card number or phone and your PIN to sign in again.'**
  String get profileSignOutConfirmBody;

  /// No description provided for @profileSignOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get profileSignOutConfirmTitle;

  /// No description provided for @profileTheme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get profileTheme;

  /// No description provided for @profileThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get profileThemeDark;

  /// No description provided for @profileThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get profileThemeLight;

  /// No description provided for @profileThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get profileThemeSystem;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get profileVersion;

  /// No description provided for @qrCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get qrCheckAgain;

  /// No description provided for @qrExpired.
  ///
  /// In en, this message translates to:
  /// **'Code expired'**
  String get qrExpired;

  /// No description provided for @qrHeadline.
  ///
  /// In en, this message translates to:
  /// **'Show this at the door'**
  String get qrHeadline;

  /// No description provided for @qrLoading.
  ///
  /// In en, this message translates to:
  /// **'Getting your code…'**
  String get qrLoading;

  /// Member code line under the member's name on the check-in ticket.
  ///
  /// In en, this message translates to:
  /// **'Member {code}'**
  String qrMemberCode(String code);

  /// No description provided for @qrNotEligibleBody.
  ///
  /// In en, this message translates to:
  /// **'The door will turn this code away until the front desk has sorted this out. Please see the front desk and we\'ll get you in.'**
  String get qrNotEligibleBody;

  /// No description provided for @qrNotEligibleTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-in isn\'t available right now'**
  String get qrNotEligibleTitle;

  /// No description provided for @qrReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get qrReconnecting;

  /// No description provided for @qrReconnectingHint.
  ///
  /// In en, this message translates to:
  /// **'No problem. We\'ll keep trying and show a fresh code as soon as we\'re back.'**
  String get qrReconnectingHint;

  /// Countdown under the QR until the code is replaced.
  ///
  /// In en, this message translates to:
  /// **'Refreshes in {seconds}s'**
  String qrSecondsLeft(int seconds);

  /// Screen-reader label for the QR image.
  ///
  /// In en, this message translates to:
  /// **'Check-in QR code for {name}'**
  String qrSemanticsLabel(String name);

  /// No description provided for @qrSemanticsLabelNoName.
  ///
  /// In en, this message translates to:
  /// **'Check-in QR code'**
  String get qrSemanticsLabelNoName;

  /// No description provided for @qrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your code refreshes by itself.'**
  String get qrSubtitle;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @snackRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get snackRetry;

  /// No description provided for @tabAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get tabAttendance;

  /// No description provided for @tabCheckin.
  ///
  /// In en, this message translates to:
  /// **'Check-in'**
  String get tabCheckin;

  /// No description provided for @tabClasses.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get tabClasses;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get tabPayments;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check right now. Try again later.'**
  String get updateCheckFailed;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Version {version} of LOG Fitness is ready.'**
  String updateDialogBody(String version);

  /// No description provided for @updateDialogBodyAndroid.
  ///
  /// In en, this message translates to:
  /// **'Version {version} of LOG Fitness is ready. Tap Update to download it, then open the downloaded file to install.'**
  String updateDialogBodyAndroid(String version);

  /// No description provided for @updateIosAutoHint.
  ///
  /// In en, this message translates to:
  /// **'iPhone installs updates itself when Settings > App Store > App Updates is on.'**
  String get updateIosAutoHint;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version'**
  String get updateUpToDate;

  /// No description provided for @updateVersionLine.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String updateVersionLine(String version);

  /// No description provided for @welcomeBestValue.
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get welcomeBestValue;

  /// No description provided for @welcomeBookAlready.
  ///
  /// In en, this message translates to:
  /// **'You\'re already booked for {day}.'**
  String welcomeBookAlready(String day);

  /// No description provided for @welcomeBookDay.
  ///
  /// In en, this message translates to:
  /// **'Which day will you come?'**
  String get welcomeBookDay;

  /// No description provided for @welcomeBookDayGone.
  ///
  /// In en, this message translates to:
  /// **'That day is no longer available. Please pick another.'**
  String get welcomeBookDayGone;

  /// No description provided for @welcomeBookDaysFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the days.'**
  String get welcomeBookDaysFailed;

  /// No description provided for @welcomeBookFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t book your visit. Please try again, or call us.'**
  String get welcomeBookFailed;

  /// No description provided for @welcomeBookInterest.
  ///
  /// In en, this message translates to:
  /// **'Plan you\'re interested in (optional)'**
  String get welcomeBookInterest;

  /// No description provided for @welcomeBookInterestNone.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet'**
  String get welcomeBookInterestNone;

  /// No description provided for @welcomeBookIntro.
  ///
  /// In en, this message translates to:
  /// **'Leave your name and number and pick a day. We\'ll expect you at the front desk.'**
  String get welcomeBookIntro;

  /// No description provided for @welcomeBookInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please check your name, number and day, then try again.'**
  String get welcomeBookInvalid;

  /// No description provided for @welcomeBookMoreDays.
  ///
  /// In en, this message translates to:
  /// **'More days'**
  String get welcomeBookMoreDays;

  /// No description provided for @welcomeBookName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get welcomeBookName;

  /// No description provided for @welcomeBookNoDays.
  ///
  /// In en, this message translates to:
  /// **'No days are open for booking right now. Please call us.'**
  String get welcomeBookNoDays;

  /// No description provided for @welcomeBookNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get welcomeBookNote;

  /// No description provided for @welcomeBookNoteCount.
  ///
  /// In en, this message translates to:
  /// **'{used}/{max}'**
  String welcomeBookNoteCount(String used, String max);

  /// No description provided for @welcomeBookNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Anything we should know, like a good time to come'**
  String get welcomeBookNoteHint;

  /// No description provided for @welcomeBookOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check the network and try again.'**
  String get welcomeBookOffline;

  /// No description provided for @welcomeBookPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get welcomeBookPhone;

  /// No description provided for @welcomeBookPhoneHelp.
  ///
  /// In en, this message translates to:
  /// **'10 digits, starting with 9'**
  String get welcomeBookPhoneHelp;

  /// No description provided for @welcomeBookPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'98XXXXXXXX'**
  String get welcomeBookPhoneHint;

  /// No description provided for @welcomeBookPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number starting with 9.'**
  String get welcomeBookPhoneInvalid;

  /// No description provided for @welcomeBookRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many bookings right now. Please try again later.'**
  String get welcomeBookRateLimited;

  /// No description provided for @welcomeBookRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get welcomeBookRetry;

  /// No description provided for @welcomeBookVisit.
  ///
  /// In en, this message translates to:
  /// **'Book a visit'**
  String get welcomeBookVisit;

  /// No description provided for @welcomeBookedBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re booked for {day}'**
  String welcomeBookedBanner(String day);

  /// No description provided for @welcomeBookedDone.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get welcomeBookedDone;

  /// No description provided for @welcomeBookedOn.
  ///
  /// In en, this message translates to:
  /// **'We\'ll see you on {day}. The front desk may call to confirm.'**
  String welcomeBookedOn(String day);

  /// No description provided for @welcomeBookedQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions? Call or message us.'**
  String get welcomeBookedQuestions;

  /// No description provided for @welcomeBookedSoon.
  ///
  /// In en, this message translates to:
  /// **'We\'ll see you soon. The front desk may call to confirm.'**
  String get welcomeBookedSoon;

  /// No description provided for @welcomeCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get welcomeCall;

  /// No description provided for @welcomeClock.
  ///
  /// In en, this message translates to:
  /// **'{period, select, earlyNight{{time} AM} morning{{time} AM} afternoon{{time} PM} evening{{time} PM} lateNight{{time} PM} other{{time}}}'**
  String welcomeClock(String period, String time);

  /// No description provided for @welcomeClosedNow.
  ///
  /// In en, this message translates to:
  /// **'Closed now'**
  String get welcomeClosedNow;

  /// No description provided for @welcomeClosesAt.
  ///
  /// In en, this message translates to:
  /// **'Closes at {time}'**
  String welcomeClosesAt(String time);

  /// No description provided for @welcomeContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get welcomeContactTitle;

  /// No description provided for @welcomeCurrency.
  ///
  /// In en, this message translates to:
  /// **'Rs'**
  String get welcomeCurrency;

  /// No description provided for @welcomeDirections.
  ///
  /// In en, this message translates to:
  /// **'Get directions'**
  String get welcomeDirections;

  /// No description provided for @welcomeFeesTitle.
  ///
  /// In en, this message translates to:
  /// **'One-time fees'**
  String get welcomeFeesTitle;

  /// No description provided for @welcomeInstagram.
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get welcomeInstagram;

  /// No description provided for @welcomeLandline.
  ///
  /// In en, this message translates to:
  /// **'Landline'**
  String get welcomeLandline;

  /// No description provided for @welcomeLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'EN'**
  String get welcomeLanguageEnglish;

  /// No description provided for @welcomeLanguageNepali.
  ///
  /// In en, this message translates to:
  /// **'ने'**
  String get welcomeLanguageNepali;

  /// No description provided for @welcomeLanguageToEnglish.
  ///
  /// In en, this message translates to:
  /// **'Switch to English'**
  String get welcomeLanguageToEnglish;

  /// No description provided for @welcomeLanguageToNepali.
  ///
  /// In en, this message translates to:
  /// **'Switch to Nepali'**
  String get welcomeLanguageToNepali;

  /// No description provided for @welcomeLogIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get welcomeLogIn;

  /// Short month on a visit-day tile (m1-m12 key).
  ///
  /// In en, this message translates to:
  /// **'{month, select, m1{Jan} m2{Feb} m3{Mar} m4{Apr} m5{May} m6{Jun} m7{Jul} m8{Aug} m9{Sep} m10{Oct} m11{Nov} m12{Dec} other{}}'**
  String welcomeMonthShort(String month);

  /// No description provided for @welcomeMonthsShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{month} other{months}}'**
  String welcomeMonthsShort(int count);

  /// No description provided for @welcomeOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that. Please try again.'**
  String get welcomeOpenFailed;

  /// No description provided for @welcomeOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get welcomeOpenNow;

  /// No description provided for @welcomeOpensAt.
  ///
  /// In en, this message translates to:
  /// **'Opens at {time}'**
  String welcomeOpensAt(String time);

  /// No description provided for @welcomeOpensDayAt.
  ///
  /// In en, this message translates to:
  /// **'Opens {day} at {time}'**
  String welcomeOpensDayAt(String day, String time);

  /// No description provided for @welcomeOpensTomorrowAt.
  ///
  /// In en, this message translates to:
  /// **'Opens tomorrow at {time}'**
  String welcomeOpensTomorrowAt(String time);

  /// No description provided for @welcomePerMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} / month'**
  String welcomePerMonth(String amount);

  /// No description provided for @welcomePlansSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a length to see the price. Longer plans cost less each month.'**
  String get welcomePlansSubtitle;

  /// No description provided for @welcomePlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans & prices'**
  String get welcomePlansTitle;

  /// No description provided for @welcomeProgramsTitle.
  ///
  /// In en, this message translates to:
  /// **'What you can train'**
  String get welcomeProgramsTitle;

  /// No description provided for @welcomeRatingSemantics.
  ///
  /// In en, this message translates to:
  /// **'{rating} out of 5 stars'**
  String welcomeRatingSemantics(String rating);

  /// No description provided for @welcomeReviewsReadAll.
  ///
  /// In en, this message translates to:
  /// **'Read all on Google'**
  String get welcomeReviewsReadAll;

  /// No description provided for @welcomeReviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'What members say'**
  String get welcomeReviewsTitle;

  /// No description provided for @welcomeShopNote.
  ///
  /// In en, this message translates to:
  /// **'Ask at the front desk.'**
  String get welcomeShopNote;

  /// No description provided for @welcomeShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Supplement bar'**
  String get welcomeShopTitle;

  /// No description provided for @welcomeTikTok.
  ///
  /// In en, this message translates to:
  /// **'TikTok'**
  String get welcomeTikTok;

  /// No description provided for @welcomeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get welcomeToday;

  /// No description provided for @welcomeTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get welcomeTomorrow;

  /// No description provided for @welcomeTrainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal training'**
  String get welcomeTrainingTitle;

  /// No description provided for @welcomeVisitBooked.
  ///
  /// In en, this message translates to:
  /// **'Visit booked'**
  String get welcomeVisitBooked;

  /// A visit day: weekday name (already localised), day of month (already in local digits) and month key m1-m12.
  ///
  /// In en, this message translates to:
  /// **'{weekday}, {day} {month, select, m1{January} m2{February} m3{March} m4{April} m5{May} m6{June} m7{July} m8{August} m9{September} m10{October} m11{November} m12{December} other{}}'**
  String welcomeVisitDate(String weekday, String day, String month);

  /// No description provided for @welcomeVisitTitle.
  ///
  /// In en, this message translates to:
  /// **'Visit us'**
  String get welcomeVisitTitle;

  /// No description provided for @welcomeWasPrice.
  ///
  /// In en, this message translates to:
  /// **'Was {amount}'**
  String welcomeWasPrice(String amount);

  /// No description provided for @welcomeWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get welcomeWebsite;

  /// No description provided for @welcomeWeekday.
  ///
  /// In en, this message translates to:
  /// **'{day, select, sun{Sunday} mon{Monday} tue{Tuesday} wed{Wednesday} thu{Thursday} fri{Friday} sat{Saturday} other{}}'**
  String welcomeWeekday(String day);

  /// Short weekday on a visit-day tile (sun-sat key).
  ///
  /// In en, this message translates to:
  /// **'{day, select, sun{Sun} mon{Mon} tue{Tue} wed{Wed} thu{Thu} fri{Fri} sat{Sat} other{}}'**
  String welcomeWeekdayShort(String day);

  /// No description provided for @welcomeWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get welcomeWhatsApp;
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
      <String>['en', 'ne'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ne':
      return AppLocalizationsNe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
