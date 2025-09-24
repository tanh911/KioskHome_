import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('vi'),
  ];

  /// No description provided for @moreOptionsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lựa chọn khác'**
  String get moreOptionsTitle;

  /// No description provided for @logout.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get logout;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận đăng xuất'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmContent.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có chắc muốn đăng xuất khỏi ứng dụng?'**
  String get logoutConfirmContent;

  /// No description provided for @cancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy bỏ'**
  String get cancel;

  /// No description provided for @logoutFailed.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất thất bại'**
  String get logoutFailed;

  /// No description provided for @customerList.
  ///
  /// In vi, this message translates to:
  /// **'Khách hàng'**
  String get customerList;

  /// No description provided for @staffManagement.
  ///
  /// In vi, this message translates to:
  /// **'Nhân viên'**
  String get staffManagement;

  /// No description provided for @calculator.
  ///
  /// In vi, this message translates to:
  /// **'Máy tính'**
  String get calculator;

  /// No description provided for @appSettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get appSettings;

  /// No description provided for @buttonPressed.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã nhấn nút'**
  String get buttonPressed;

  /// No description provided for @vietnamese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Việt'**
  String get vietnamese;

  /// No description provided for @addStore.
  ///
  /// In vi, this message translates to:
  /// **'Thêm cửa hàng'**
  String get addStore;

  /// No description provided for @noAdress.
  ///
  /// In vi, this message translates to:
  /// **'Không có địa chỉ'**
  String get noAdress;

  /// No description provided for @plan.
  ///
  /// In vi, this message translates to:
  /// **'Nâng cấp bản Premium'**
  String get plan;

  /// No description provided for @tryagain.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tạo cửa hàng, vui lòng thử lại'**
  String get tryagain;

  /// No description provided for @english.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Anh'**
  String get english;

  /// No description provided for @stores.
  ///
  /// In vi, this message translates to:
  /// **'Cửa hàng'**
  String get stores;

  /// No description provided for @overview.
  ///
  /// In vi, this message translates to:
  /// **'Tổng quan'**
  String get overview;

  /// No description provided for @invoice.
  ///
  /// In vi, this message translates to:
  /// **'Hóa đơn'**
  String get invoice;

  /// No description provided for @inventory.
  ///
  /// In vi, this message translates to:
  /// **'Hàng hóa'**
  String get inventory;

  /// No description provided for @notification.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo'**
  String get notification;

  /// No description provided for @searchReceipt.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm hóa đơn'**
  String get searchReceipt;

  /// No description provided for @searchProduct.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm hàng hóa'**
  String get searchProduct;

  /// No description provided for @error.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get error;

  /// No description provided for @checkServerAndProviders.
  ///
  /// In vi, this message translates to:
  /// **'Đảm bảo máy chủ đang chạy và bạn đã thêm các Provider.'**
  String get checkServerAndProviders;

  /// No description provided for @noReceipts.
  ///
  /// In vi, this message translates to:
  /// **'Không có hóa đơn nào.'**
  String get noReceipts;

  /// No description provided for @noProducts.
  ///
  /// In vi, this message translates to:
  /// **'Không có sản phẩm nào.'**
  String get noProducts;

  /// No description provided for @retailCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Khách lẻ'**
  String get retailCustomer;

  /// No description provided for @customer.
  ///
  /// In vi, this message translates to:
  /// **'KH'**
  String get customer;

  /// No description provided for @label.
  ///
  /// In vi, this message translates to:
  /// **'Tên sản phẩm'**
  String get label;

  /// No description provided for @stock.
  ///
  /// In vi, this message translates to:
  /// **'Tồn kho'**
  String get stock;

  /// No description provided for @date.
  ///
  /// In vi, this message translates to:
  /// **'Ngày'**
  String get date;

  /// No description provided for @days.
  ///
  /// In vi, this message translates to:
  /// **'Ngày'**
  String get days;

  /// No description provided for @week.
  ///
  /// In vi, this message translates to:
  /// **'Tuần'**
  String get week;

  /// No description provided for @month.
  ///
  /// In vi, this message translates to:
  /// **'Tháng'**
  String get month;

  /// No description provided for @total.
  ///
  /// In vi, this message translates to:
  /// **'Tổng'**
  String get total;

  /// No description provided for @countCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Số lượng khách hàng'**
  String get countCustomer;

  /// No description provided for @statistik.
  ///
  /// In vi, this message translates to:
  /// **'Thống kê khác'**
  String get statistik;

  /// No description provided for @language.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get language;

  /// No description provided for @privacyPolicy.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách bảo mật'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản sử dụng'**
  String get termsOfService;

  /// No description provided for @sendFeedback.
  ///
  /// In vi, this message translates to:
  /// **'Gửi phản hồi / Báo lỗi'**
  String get sendFeedback;

  /// No description provided for @appVersion.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản ứng dụng'**
  String get appVersion;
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
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
