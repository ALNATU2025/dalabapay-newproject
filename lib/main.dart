// lib/main.dart
// Dalabapay app. Talks to the DalabaPay backend (newproject-backend); set
// the server with --dart-define=API_URL=https://api.example.com
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/api/api.dart';
import 'core/api/session.dart';
import 'core/push.dart';
import 'core/app_lock.dart';
import 'core/web_idle.dart';
import 'core/quick_login.dart';
import 'presentation/screens/auth/quick_login_screen.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'ui/ui.dart';
import 'presentation/screens/payout/payout_screen.dart';
import 'presentation/screens/admin/admin_cashwyre_page.dart';
import 'presentation/screens/admin/admin_kyc_page.dart';
import 'core/hawa_voice.dart';
import 'presentation/screens/admin/admin_hawa_page.dart';
import 'presentation/screens/admin/admin_bank_topups_page.dart';
import 'presentation/screens/sierra_leone/sl_tiers_screen.dart';
import 'presentation/screens/cards/cards_screen.dart';
import 'presentation/screens/admin/admin_all_transactions_page.dart';
import 'presentation/screens/admin/admin_control_page.dart';
import 'presentation/screens/admin/admin_dashboard_screen.dart';
import 'presentation/screens/admin/admin_fund_wallet_page.dart';
import 'presentation/screens/admin/admin_notifications_page.dart';
import 'presentation/screens/admin/admin_refund_system_page.dart';
import 'presentation/screens/admin/admin_self_fund_page.dart';
import 'presentation/screens/admin/admin_send_notification_page.dart';
import 'presentation/screens/admin/admin_sl_funding_page.dart';
import 'presentation/screens/admin/admin_ng_tiers_page.dart';
import 'presentation/screens/admin/admin_agents_page.dart';
import 'presentation/screens/admin/admin_scheduled_notifications_page.dart';
import 'presentation/screens/admin/admin_app_version_page.dart';
import 'presentation/screens/admin/admin_offers_page.dart';
import 'presentation/screens/update_required_screen.dart';
import 'core/app_update.dart';
import 'presentation/screens/agent/agent_screen.dart';
import 'presentation/screens/legal/legal_screen.dart';
import 'presentation/screens/admin/admin_service_commission_page.dart';
import 'presentation/screens/admin/admin_transaction_limits_page.dart';
import 'presentation/screens/admin/admin_transaction_status_page.dart';
import 'presentation/screens/admin/admin_users_page.dart';
import 'presentation/screens/admin/admin_verify_payment_page.dart';
import 'presentation/screens/admin/admin_vtpass_portal_page.dart';
import 'presentation/screens/admin/vtpass_settings_dashboard.dart';
import 'presentation/screens/airtime/airtime_screen.dart';
import 'presentation/screens/auth/change_password_screen.dart';
import 'presentation/screens/auth/change_pin_screen.dart';
import 'presentation/screens/auth/forgot_password_screen.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/auth/otp_verification_screen.dart';
import 'presentation/screens/auth/pin_lock_screen.dart';
import 'presentation/screens/auth/pin_setup_screen.dart';
import 'presentation/screens/auth/register_screen.dart';
import 'presentation/screens/auth/reset_password_screen.dart';
import 'presentation/screens/cabletv/cabletv_screen.dart';
import 'presentation/screens/commission/commission_screen.dart';
import 'presentation/screens/dashboard/dashboard_screen.dart';
import 'presentation/screens/disputes/user_disputes_page.dart';
import 'presentation/screens/education/education_screen.dart';
import 'presentation/screens/electricity/electricity_screen.dart';
import 'presentation/screens/help/help_screen.dart';
import 'presentation/screens/help/support_chat_screen.dart';
import 'presentation/screens/insurance/insurance_screen.dart';
import 'presentation/screens/international_airtime/international_airtime_screen.dart';
import 'presentation/screens/internet/internet_screen.dart';
import 'presentation/screens/kyc/kyc_screen.dart';
import 'presentation/screens/notifications/notifications_screen.dart';
import 'presentation/screens/onboarding/onboarding_screen.dart';
import 'presentation/screens/landing/landing_screen.dart';
import 'presentation/screens/referral/referral_screen.dart';
import 'presentation/screens/settings/settings_screen.dart';
import 'presentation/screens/sierra_leone/sl_add_money_screen.dart';
import 'presentation/screens/sierra_leone/sl_withdraw_screen.dart';
import 'presentation/screens/sierra_leone/sl_cable_screen.dart';
import 'presentation/screens/sierra_leone/sl_electricity_screen.dart';
import 'presentation/screens/sierra_leone/sl_topup_screen.dart';
import 'presentation/screens/splash/splash_screen.dart';
import 'presentation/screens/transactions/transactions_screen.dart';
import 'presentation/screens/validation/transaction_validation_page.dart';
import 'presentation/screens/wallet/send_money_screen.dart';
import 'presentation/screens/wallet/wallet_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Dark mode stays on after the app is closed (saved choice).
  await ThemeController.instance.restore();
  // Phones stay upright. Android: declared in AndroidManifest.xml
  // (screenOrientation="portrait"), so the phone knows before the app opens.
  // Asking for it here, after start-up, made Android show the splash in a
  // shrunken frame (about 70% wide, no status bar) until it had rotated.
  // Android 16+ ignores the lock on tablets and foldables, which may rotate
  // (the layout is centred there, see DPResponsiveFrame).
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final phone = views.isEmpty ||
        views.first.physicalSize.shortestSide / views.first.devicePixelRatio <
            DPBreakpoints.medium;
    if (phone) SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  ThemeController.instance.apply();
  // Forced updates: send our version with every request; a "too old"
  // answer from the server opens the Update screen.
  await AppUpdate.init();
  Api.appVersion = AppUpdate.version;
  var updating = false;
  Api.instance.onUpdateRequired = () {
    final nav = DalabapayApp.navigatorKey.currentState;
    if (nav == null || updating) return;
    updating = true;
    nav.pushNamedAndRemoveUntil('/update-required', (_) => false);
  };
  // Saved login rejected by the server (expired, password changed,
  // account deactivated): back to the login screen.
  // Saved login rejected by the server (expired, password changed,
  // account deactivated): sign back in with the PIN / fingerprint when this
  // phone allows it, otherwise the password login.
  Api.instance.onUnauthorized = () async {
    await Session.instance.logout();
    final nav = DalabapayApp.navigatorKey.currentState;
    if (nav == null) return;
    if (await QuickLogin.available) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(
          settings: const RouteSettings(name: '/quick-login'),
          builder: (_) => const QuickLoginScreen(notice: 'Your session has ended — sign in again'),
        ),
        (_) => false,
      );
      return;
    }
    nav.pushNamedAndRemoveUntil('/login', (_) => false);
    final ctx = DalabapayApp.navigatorKey.currentContext;
    if (ctx != null) {
      ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
        const SnackBar(content: Text('Your session has ended. Please log in again.')),
      );
    }
  };
  // Push notifications that arrive while the app is open.
  PushNotifications.onForeground = (title, body) {
    Session.instance.unread.value += 1;
    Session.instance.refreshQuietly();
    final ctx = DalabapayApp.navigatorKey.currentContext;
    if (ctx != null) dpSnack(ctx, title.isEmpty ? body : (body.isEmpty ? title : '$title — $body'));
  };
  // Tapped notifications (e.g. an admin's Confirm / Cancel on a bank
  // top-up) open once the app is unlocked.
  PushNotifications.onOpen = _openFromPush;
  DPRouteWatcher.instance.current.addListener(() {
    final p = PushNotifications.pending;
    if (p == null || !_unlocked) return;
    PushNotifications.pending = null;
    _openFromPush(p);
  });
  // Hawa (admin AI): spoken alerts while the app is open, and the
  // "Talk to Hawa" shortcut on the app icon for admins.
  HawaVoice.instance.load();
  PushNotifications.onAdminAlert = (title, body, severity) {
    final u = Session.instance.user;
    if (u == null || !u.isAdmin || !HawaVoice.instance.spokenAlerts.value) return;
    if (DPRouteWatcher.instance.current.value == '/admin/hawa') return; // her page speaks for itself
    HawaVoice.instance.speak('Hawa here. ${severity == 'critical' ? 'Urgent. ' : ''}$title. $body');
  };
  HawaVoice.instance.initShortcut(
    () => _openFromPush(const PushAction('/admin/hawa', '', null, args: {'voice': true})),
  );
  Session.instance.addListener(() => HawaVoice.instance.updateShortcut(admin: Session.instance.user?.isAdmin ?? false));
  PushNotifications.init();
  runApp(const DalabapayApp());
}

const _lockedRoutes = {null, '/', '/update-required', '/onboarding', '/landing', '/login', '/register', '/pin-login', '/quick-login', '/pin-setup', '/otp-verification'};

bool get _unlocked =>
    Session.instance.loggedIn && !_lockedRoutes.contains(DPRouteWatcher.instance.current.value);

void _openFromPush(PushAction a) {
  final nav = DalabapayApp.navigatorKey.currentState;
  if (nav == null || !_unlocked) {
    PushNotifications.pending = a;
    return;
  }
  nav.pushNamed(a.route, arguments: {'id': a.id, 'action': a.action, ...a.args});
}

class DalabapayApp extends StatelessWidget {
  const DalabapayApp({super.key});

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Every screen, by route name.
  static final Map<String, WidgetBuilder> routes = {
    '/': (_) => const SplashScreen(),
    // Onboarding is for the app only; the website shows its front page.
    '/onboarding': (_) => kIsWeb ? const LandingScreen() : const OnboardingScreen(),
    '/landing': (_) => const LandingScreen(),
    '/login': (_) => const LoginScreen(),
    '/register': (_) => const RegisterScreen(),
    '/forgot-password': (_) => const ForgotPasswordScreen(),
    '/reset-password': (_) => const ResetPasswordScreen(),
    '/pin-setup': (_) => const PinSetupScreen(),
    // Photo + PIN / fingerprint (also after the session expires)
    '/pin-login': (_) => const QuickLoginScreen(),
    '/quick-login': (_) => const QuickLoginScreen(),
    '/pin-lock': (_) => const PinLockScreen(),
    '/change-pin': (_) => const ChangePinScreen(),
    '/change-password': (_) => const ChangePasswordScreen(),
    '/dashboard': (_) => const DashboardScreen(),
    '/settings': (_) => const SettingsScreen(),
    '/kyc': (_) => const KYCScreen(),
    '/privacy': (_) => const LegalScreen.privacy(),
    '/terms': (_) => const LegalScreen.terms(),
    '/agent': (_) => const AgentScreen(),
    '/admin/agents': (_) => const AdminAgentsPage(),
    '/notifications': (_) => const NotificationsScreen(),
    '/transactions': (_) => const TransactionsScreen(),
    '/user-disputes': (_) => const UserDisputesPage(),
    '/help': (_) => const HelpScreen(),
    '/support-chat': (_) => const SupportChatScreen(),
    '/transaction-validation': (_) => const TransactionValidationPage(),
    '/airtime': (_) => const AirtimeScreen(),
    '/data': (_) => const InternetScreen(),
    '/internet': (_) => const InternetScreen(),
    '/electricity': (_) => const ElectricityScreen(),
    '/cable': (_) => const CableTvScreen(),
    '/cabletv': (_) => const CableTvScreen(),
    '/education': (_) => const EducationScreen(),
    '/international-airtime': (_) => const InternationalAirtimeScreen(),
    '/insurance': (_) => const InsuranceScreen(),
    '/commission': (_) => const CommissionScreen(),
    '/referral': (_) => const ReferralScreen(),
    // Sierra Leone accounts add money by mobile money / bank ("I've paid").
    '/wallet': (_) => Session.instance.isSierraLeone
        ? const SlAddMoneyScreen()
        : const WalletTopUpScreen(),
    // Sierra Leone services (Leones)
    '/sl/airtime': (_) => const SlTopUpScreen(),
    '/sl/data': (_) => const SlTopUpScreen(data: true),
    '/sl/electricity': (_) => const SlElectricityScreen(),
    '/sl/cable': (_) => const SlCableScreen(),
    '/sl/add-money': (_) => const SlAddMoneyScreen(),
    '/sl/tiers': (_) => const SlTiersScreen(),
    '/tiers': (_) => const SlTiersScreen(),
    // Sierra Leone: Send Money is global sending (banks and mobile money).
    '/send-money': (_) => Session.instance.isSierraLeone ? const PayoutScreen() : const SendMoneyScreen(),
    // Bank / mobile money transfers and dollar cards (Cashwyre)
    // Sierra Leone accounts only.
    '/payout': (ctx) {
      if (!Session.instance.isSierraLeone) return const DashboardScreen();
      final a = ModalRoute.of(ctx)?.settings.arguments;
      final m = a is Map ? a : const {};
      return PayoutScreen(initialType: m['type'] as String?, initialBankCode: m['bankCode'] as String?);
    },
    '/sl/withdraw': (_) => Session.instance.isSierraLeone ? const SlWithdrawScreen() : const DashboardScreen(),
    '/cards': (_) => Session.instance.isSierraLeone ? const CardsScreen() : const DashboardScreen(),
    // Admin console (staff roles only; the server checks permissions)
    '/admin': (_) => const AdminDashboardScreen(),
    '/admin/users': (_) => const AdminUsersPage(),
    '/admin/transactions': (_) => const AdminAllTransactionsPage(),
    '/admin/status': (_) => const AdminTransactionStatusPage(),
    '/admin/refunds': (_) => const AdminRefundSystemPage(),
    '/admin/fund-wallet': (_) => const AdminFundWalletPage(),
    '/admin/self-fund': (_) => const AdminSelfFundPage(),
    '/admin/verify': (_) => const AdminVerifyPaymentPage(),
    '/admin/send-notification': (_) => const AdminSendNotificationPage(),
    '/admin/scheduled-notifications': (_) => const AdminScheduledNotificationsPage(),
    '/admin/offers': (_) => const AdminOffersPage(),
    '/update-required': (_) => const UpdateRequiredScreen(),
    '/admin/app-version': (_) => const AdminAppVersionPage(),
    '/admin/alerts': (_) => const AdminNotificationsPage(),
    '/admin/control': (_) => const AdminControlPage(),
    '/admin/vtpass': (_) => const VtpassSettingsDashboard(),
    '/admin/vtpass/portal': (_) => const AdminVtpassPortalPage(),
    '/admin/commission': (_) => const AdminServiceCommissionPage(),
    '/admin/limits': (_) => const AdminTransactionLimitsPage(),
    '/admin/sl-funding': (_) => const AdminSlFundingPage(),
    '/admin/ng-tiers': (_) => const AdminNgTiersPage(),
    '/admin/cashwyre': (_) => const AdminCashwyrePage(),
    '/admin/kyc': (_) => const AdminKycPage(),
    '/admin/hawa': (_) => const AdminHawaPage(),
    '/admin/bank-topups': (ctx) {
      final a = ModalRoute.of(ctx)?.settings.arguments;
      final m = a is Map ? a : const {};
      return AdminBankTopUpsPage(focusId: m['id']?.toString(), action: m['action']?.toString());
    },
  };

  @override
  Widget build(BuildContext context) {
    // Rebuilds with the new colours whenever the theme is switched in
    // Profile → Appearance.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) => MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Dalabapay',
      debugShowCheckedModeBanner: false,
      // AppTheme.current already reflects light/dark, so one theme is used.
      theme: AppTheme.current,
      themeMode: ThemeMode.light,
      navigatorObservers: [DPRouteWatcher.instance],
      builder: (context, child) => ThemeRefresher(
        child: WebIdleLogout(
          onTimeout: () {
            final nav = navigatorKey.currentState;
            nav?.pushNamedAndRemoveUntil('/login', (_) => false);
            final ctx = navigatorKey.currentContext;
            if (ctx != null) {
              ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
                const SnackBar(content: Text('You were signed out after 15 minutes without activity.')),
              );
            }
          },
          child: AppLockGuard(
            navigatorKey: navigatorKey,
            openRoutes: _lockedRoutes,
            child: DPResponsiveFrame(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
      initialRoute: '/',
      // Website links straight to the Privacy Policy or Terms open them over
      // the front page; anything else starts normally.
      onGenerateInitialRoutes: (name) {
        MaterialPageRoute<void> page(String n) => MaterialPageRoute(settings: RouteSettings(name: n), builder: routes[n]!);
        if (kIsWeb && (name == '/privacy' || name == '/terms')) return [page('/landing'), page(name)];
        return [page('/')];
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/otp-verification') {
          final email = settings.arguments is String
              ? settings.arguments as String
              : '';
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => OtpVerificationScreen(email: email),
          );
        }
        final builder = routes[settings.name] ?? routes['/dashboard']!;
        return MaterialPageRoute(settings: settings, builder: builder);
      },
      ),
    );
  }
}
