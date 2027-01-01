// lib/presentation/screens/auth/register_screen.dart
// Two steps: details (POST /api/auth/register emails a code) → code
// (POST /api/auth/register/verify creates the account and logs in).
import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/dev_code.dart';
import '../../../core/firebase_setup.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with WidgetsBindingObserver {
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _referralCodeController = TextEditingController();
  final _otpController = TextEditingController();

  /// NG or SL — decides the account's services, dashboard and currency.
  /// Set when the server verifies sign-ups by SMS (Firebase) instead of
  /// an email code.
  bool _sms = false;

  /// SMS code sent by our server (Twilio) — the usual way for both countries.
  bool _serverSms = false;

  /// "Verify by email instead" (Firebase link) is available.
  bool _emailBackup = false;

  /// The server lets the person pick SMS or email.
  bool _choose = false;
  bool _canChoose = false;

  /// "Email me a code": our own 6-digit email code (otherwise the Firebase
  /// email link, for servers without email set up).
  bool _emailCodeOption = false;
  bool _emailCode = false;

  /// Any phone-code screen (server or Firebase SMS).
  bool get _phoneCode => _sms || _serverSms;

  /// Sierra Leone: Firebase emails a verification link instead of a code.
  bool _emailLink = false;
  bool _sendingLink = false;
  final _linkVerifier = EmailLinkVerification();
  String _phoneE164 = '';
  bool _sendingSms = false;
  final _smsVerifier = SmsVerification();

  /// Null until the person picks one (they must choose).
  String? _country;
  DPCountry get _countryInfo => DPCountry.of(_country);
  bool get _sl => _country == 'SL';

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = false;
  bool _showVerifyStep = false;
  bool _isLoading = false;
  String? _error;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  bool get _hasMinLength => _passwordController.text.length >= 8;
  bool get _hasUppercase => _passwordController.text.contains(RegExp(r'[A-Z]'));
  bool get _hasLowercase => _passwordController.text.contains(RegExp(r'[a-z]'));
  bool get _hasNumber => _passwordController.text.contains(RegExp(r'[0-9]'));

  bool get _detailsValid =>
      _country != null &&
      _fullNameController.text.trim().isNotEmpty &&
      _emailController.text.trim().isNotEmpty &&
      _phoneController.text.trim().isNotEmpty &&
      _hasMinLength &&
      _hasUppercase &&
      _hasLowercase &&
      _hasNumber &&
      _passwordController.text == _confirmPasswordController.text &&
      _agreedToTerms;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final c in [
      _fullNameController,
      _emailController,
      _phoneController,
      _passwordController,
      _confirmPasswordController,
      _otpController,
    ]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resendTimer?.cancel();
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _notifyEmail.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _referralCodeController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 59);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _resendSeconds--);
      if (_resendSeconds <= 0) t.cancel();
    });
  }

  Future<void> _continueToVerification() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final r = await api.post('/api/auth/register', {
        'fullName': _fullNameController.text.trim(),
        'email': _emailController.text.trim().toLowerCase(),
        'phone': _countryInfo.localPhone(_phoneController.text) ??
            _phoneController.text.trim(),
        'country': _country,
        'password': _passwordController.text,
        'referralCode': _referralCodeController.text.trim(),
      });
      if (!mounted) return;
      final data = asMap(r);
      setState(() {
        _isLoading = false;
        _showVerifyStep = true;
        _choose = data['verification'] == 'choose';
        _canChoose = _choose;
        _emailCodeOption = asList(data['options']).contains('email');
        _emailCode = false;
        _sms = data['verification'] == 'sms';
        _serverSms = data['verification'] == 'sms_code';
        _emailLink = data['verification'] == 'email_link';
        _emailBackup = data['emailBackup'] == true;
        _phoneE164 = str(data['phoneE164']);
        // The SMS couldn't be sent: say why (email backup is offered).
        _error = data['smsError']?.toString();
      });
      if (_serverSms) {
        _startResendTimer();
        if (data['smsError'] == null) dpSnack(context, 'Code sent to $_phoneE164', success: true);
      } else if (_sms) {
        await _sendSms();
      } else if (_emailLink) {
        await _sendEmailLink();
      } else {
        _startResendTimer();
        showDevCode(context, r);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMessage(e);
      });
    }
  }

  void _backToDetails() {
    _otpController.clear();
    setState(() {
      _showVerifyStep = false;
      _error = null;
    });
  }

  /// Back in the app after tapping the link in the email: check at once.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _emailLink && _showVerifyStep && !_isLoading) {
      _checkEmailLink(quiet: true);
    }
  }

  Future<void> _sendEmailLink() async {
    setState(() {
      _sendingLink = true;
      _error = null;
    });
    try {
      await _linkVerifier.start(
        _emailController.text.trim().toLowerCase(),
        _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _sendingLink = false);
      _startResendTimer();
      dpSnack(context, 'Verification link sent to ${_emailController.text.trim()}', success: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sendingLink = false;
        _error = errorMessage(e);
      });
    }
  }

  Future<void> _resendEmailLink() async {
    try {
      await _linkVerifier.resend();
      _startResendTimer();
      if (mounted) dpSnack(context, 'A new link is on its way.', success: true);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    }
  }

  /// Creates the account once Firebase says the email is verified.
  /// [quiet]: don't complain if the link hasn't been tapped yet.
  Future<void> _checkEmailLink({bool quiet = false}) async {
    setState(() {
      _isLoading = true;
      if (!quiet) _error = null;
    });
    try {
      final token = await _linkVerifier.verifiedToken();
      if (token == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          if (!quiet) {
            _error = 'Not verified yet. Open the email, tap the link, then come back and try again.';
          }
        });
        return;
      }
      final data = await api.post('/api/auth/register/verify-email-link', {
        'email': _emailController.text.trim().toLowerCase(),
        'idToken': token,
      });
      await Session.instance.start((data as Map).cast<String, dynamic>());
      await EmailLinkVerification.finish();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/pin-setup', (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMessage(e);
      });
    }
  }

  /// Step 2 for Sierra Leone — tap the link in the email.
  Widget _buildEmailLinkBlock() {
    final email = _emailController.text.trim();
    return Column(
      children: [
        DPTopBar(title: 'Verify your email', onBack: _backToDetails),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DPIconBadge(DPIcons.mail, size: 64, iconSize: 30),
                const SizedBox(height: 28),
                Text('Check your email.', style: DP.display),
                const SizedBox(height: 10),
                Text(
                  _sendingLink
                      ? 'Sending a verification link to $email…'
                      : 'We sent a verification link to $email. Open the email, tap the link, then come back here.',
                  style: DP.body.copyWith(color: DP.muted),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  DPHelper(_error!, color: DP.red, icon: DPIcons.alert),
                ],
                const SizedBox(height: 24),
                DPButton(
                  label: _isLoading ? 'Checking…' : 'I\'ve verified my email',
                  loading: _isLoading,
                  onPressed: _isLoading || _sendingLink ? null : () => _checkEmailLink(),
                ),
                const SizedBox(height: 16),
                Center(
                  child: _resendSeconds > 0
                      ? Text(
                          'Resend link in 00:${_resendSeconds.toString().padLeft(2, '0')}',
                          style: DP.caption,
                        )
                      : DPTextLink(label: 'Resend link', onTap: _resend),
                ),
                const SizedBox(height: 10),
                Center(
                  child: DPTextLink(
                    label: 'Change email address',
                    onTap: _isLoading ? null : _backToDetails,
                  ),
                ),
                if (_canChoose) ...[
                  const SizedBox(height: 6),
                  Center(
                    child: DPTextLink(
                      label: 'Verify by SMS code instead',
                      onTap: _isLoading ? null : () => _pick('sms'),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const DPBanner(
                  'The email comes from Dalabapay (noreply@dalabapay-sms.firebaseapp.com). Can\'t find it? Check your spam or promotions folder.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Asks Firebase to text the code (also used for "Resend code").
  Future<void> _sendSms() async {
    setState(() {
      _sendingSms = true;
      _error = null;
    });
    try {
      await _smsVerifier.send(
        _phoneE164,
        onCodeSent: () {
          if (!mounted) return;
          setState(() => _sendingSms = false);
          _startResendTimer();
          dpSnack(context, 'Code sent to $_phoneE164', success: true);
        },
        // Android can read the SMS itself: finish without typing.
        onAutoVerified: (idToken) {
          if (mounted && !_isLoading) _finishWithFirebase(idToken);
        },
        onError: (message) {
          if (!mounted) return;
          setState(() {
            _sendingSms = false;
            _error = message;
          });
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sendingSms = false;
        _error = errorMessage(e);
      });
    }
  }

  /// Firebase confirmed the phone: the server checks the token and creates
  /// the account.
  Future<void> _finishWithFirebase(String idToken) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await api.post('/api/auth/register/verify-phone', {
        'email': _emailController.text.trim().toLowerCase(),
        'idToken': idToken,
      });
      await Session.instance.start((data as Map).cast<String, dynamic>());
      await SmsVerification.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/pin-setup', (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMessage(e);
      });
    }
  }

  Future<void> _resend() async {
    if (_sms) return _sendSms();
    if (_emailLink) return _resendEmailLink();
    try {
      final r = await api.post('/api/auth/register/resend', {
        'email': _emailController.text.trim().toLowerCase(),
        if (_emailCode) 'method': 'email',
      });
      _startResendTimer();
      if (!mounted) return;
      dpSnack(context, 'A new code is on its way.', success: true);
      showDevCode(context, r);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    }
  }

  /// The person picked how to verify (or switched to the other way).
  Future<void> _pick(String option) async {
    if (option == 'email') return _useEmailCode();
    _resendTimer?.cancel();
    _otpController.clear();
    setState(() {
      _choose = false;
      _emailCode = false;
      _sms = option == 'sms';
      _emailLink = option == 'email_link';
      _resendSeconds = 0;
      _error = null;
    });
    if (_sms) {
      await _sendSms();
    } else {
      await _sendEmailLink();
    }
  }

  /// "Email me a code": the server emails a 6-digit code; it's entered in
  /// the same code boxes and checked with /register/verify.
  Future<void> _useEmailCode() async {
    _resendTimer?.cancel();
    _otpController.clear();
    setState(() {
      _choose = false;
      _sms = false;
      _serverSms = false;
      _emailLink = false;
      _emailCode = true;
      _resendSeconds = 0;
      _error = null;
      _isLoading = true;
    });
    try {
      final r = await api.post('/api/auth/register/use-email-code', {
        'email': _emailController.text.trim().toLowerCase(),
      });
      if (!mounted) return;
      setState(() => _isLoading = false);
      _startResendTimer();
      dpSnack(context, 'Code sent to ${_emailController.text.trim()}', success: true);
      showDevCode(context, r);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMessage(e);
      });
    }
  }

  /// Step 2 when both ways are offered.
  Widget _buildChooseBlock() {
    final email = _emailController.text.trim();
    Widget option({
      required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DPCard(
            onTap: onTap,
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
            child: Row(
              children: [
                DPIconBadge(icon, size: 48, iconSize: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: DP.bodyStrong),
                      const SizedBox(height: 2),
                      Text(subtitle, style: DP.caption),
                    ],
                  ),
                ),
                Icon(DPIcons.chevronRight, color: DP.muted),
              ],
            ),
          ),
        );
    return Column(
      children: [
        DPTopBar(title: 'Verify your account', onBack: _backToDetails),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DPIconBadge(DPIcons.shieldCheck, size: 64, iconSize: 30),
                const SizedBox(height: 28),
                Text('How should we verify you?', style: DP.display),
                const SizedBox(height: 10),
                Text(
                  'Pick one. You can switch to the other if it doesn\'t arrive.',
                  style: DP.body.copyWith(color: DP.muted),
                ),
                const SizedBox(height: 24),
                option(
                  icon: DPIcons.sms,
                  title: 'Text me a code',
                  subtitle: '6-digit SMS to $_phoneE164',
                  onTap: () => _pick('sms'),
                ),
                option(
                  icon: DPIcons.mail,
                  title: _emailCodeOption ? 'Email me a code' : 'Email me a link',
                  subtitle: _emailCodeOption ? '6-digit code to $email' : 'Verification link to $email',
                  onTap: () => _pick(_emailCodeOption ? 'email' : 'email_link'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The SMS didn't arrive: switch this sign-up to the Firebase email link.
  Future<void> _switchToEmail() async {
    if (_emailCodeOption) return _useEmailCode();
    setState(() => _error = null);
    try {
      await api.post('/api/auth/register/use-email', {
        'email': _emailController.text.trim().toLowerCase(),
      });
      if (!mounted) return;
      _resendTimer?.cancel();
      _otpController.clear();
      setState(() {
        _sms = false;
        _serverSms = false;
        _emailLink = true;
        _resendSeconds = 0;
      });
      await _sendEmailLink();
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    }
  }

  Future<void> _verifyAndCreate() async {
    FocusScope.of(context).unfocus();
    if (_serverSms) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      try {
        final data = await api.post('/api/auth/register/verify-sms', {
          'email': _emailController.text.trim().toLowerCase(),
          'code': _otpController.text.trim(),
        });
        await Session.instance.start((data as Map).cast<String, dynamic>());
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/pin-setup', (_) => false);
      } catch (e) {
        if (!mounted) return;
        _otpController.clear();
        setState(() {
          _isLoading = false;
          _error = errorMessage(e);
        });
      }
      return;
    }
    if (_sms) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      try {
        final token = await _smsVerifier.confirm(_otpController.text.trim());
        if (!mounted) return;
        await _finishWithFirebase(token);
      } catch (e) {
        if (!mounted) return;
        _otpController.clear();
        setState(() {
          _isLoading = false;
          _error = errorMessage(e);
        });
      }
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await api.post('/api/auth/register/verify', {
        'email': _emailController.text.trim().toLowerCase(),
        'code': _otpController.text.trim(),
      });
      await Session.instance.start((data as Map).cast<String, dynamic>());
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/pin-setup', (_) => false);
    } catch (e) {
      if (!mounted) return;
      _otpController.clear();
      setState(() {
        _isLoading = false;
        _error = errorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_showVerifyStep && _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_showVerifyStep) {
          _backToDetails();
        } else if (_step > 0) {
          _goTo(_step - 1);
        }
      },
      child: Scaffold(
        backgroundColor: _showVerifyStep ? DP.surface : _navy,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _showVerifyStep
              ? DPWaveBackground(
                  key: const ValueKey('verify'),
                  child: SafeArea(
                    child: _choose
                        ? _buildChooseBlock()
                        : _emailLink
                            ? _buildEmailLinkBlock()
                            : _buildEmailVerificationBlock(),
                  ),
                )
              : KeyedSubtree(key: const ValueKey('details'), child: _buildDetails()),
        ),
      ),
    );
  }

  // ── Sign-up in three steps (country → details → password) ──────────

  /// 0 = country, 1 = name/email/phone, 2 = password/referral/terms.
  int _step = 0;
  bool _forward = true;

  static const _photo = 'assets/images/banner_call.jpg';
  static const _navy = Color(0xFF0E2766);
  static const _blue = Color(0xFF2563EB);
  static const _mint = Color(0xFF6EE7B7);

  bool get _step1Valid =>
      _fullNameController.text.trim().length >= 2 &&
      _emailController.text.contains('@') &&
      _phoneController.text.trim().isNotEmpty;

  void _goTo(int step) {
    if (step == _step || step < 0 || step > 2) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _forward = step > _step;
      _step = step;
      _error = null;
    });
  }

  void _next() {
    if (_step == 0 && _country == null) {
      dpSnack(context, 'Choose your country', error: true);
      return;
    }
    if (_step == 1 && !_step1Valid) {
      dpSnack(context, 'Enter your full name, email and phone number', error: true);
      return;
    }
    if (_step == 2) {
      if (_detailsValid && !_isLoading) _continueToVerification();
      return;
    }
    _goTo(_step + 1);
  }

  void _back() {
    if (_step > 0) {
      _goTo(_step - 1);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Widget _buildDetails() {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          _photo,
          fit: BoxFit.cover,
          alignment: wide ? const Alignment(-0.3, -0.35) : const Alignment(0, -0.85),
          errorBuilder: (_, __, ___) => const SizedBox(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: wide
                ? const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    stops: [0.0, 0.45, 0.7, 1.0],
                    colors: [Color(0x590E2766), Color(0x660E2766), Color(0xE60A1C50), Color(0xF7081440)],
                  )
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.22, 0.5, 1.0],
                    colors: [Color(0x8C0E2766), Color(0x1A0E2766), Color(0xD10A1C50), Color(0xF7081440)],
                  ),
          ),
        ),
        SafeArea(
          child: wide
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(48, 28, 48, 28),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _logoPill(),
                            const Spacer(),
                            const Text(
                              'Join Dalabapay',
                              style: TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w900, letterSpacing: -1.2, height: 1.05),
                            ),
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Text(
                                'Airtime, data, electricity, TV and money transfers — all in one app. Set up in under a minute.',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 16, height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 48),
                      SizedBox(
                        width: 460,
                        child: Center(child: SingleChildScrollView(child: _wizardPanel())),
                      ),
                    ],
                  ),
                )
              : CustomScrollView(
                  physics: const ClampingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                      sliver: SliverFillRemaining(
                        hasScrollBody: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(alignment: Alignment.centerLeft, child: _logoPill()),
                            const Spacer(),
                            const SizedBox(height: 90),
                            _wizardPanel(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _logoPill() => Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DPLogoMark(size: 26),
            const SizedBox(width: 8),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: 'Dalaba', style: TextStyle(color: DP.navyInk)),
                TextSpan(text: 'pay', style: TextStyle(color: DP.green)),
              ]),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.4),
            ),
          ],
        ),
      );

  static const _titles = [
    ('Where do you live?', 'Choose your country. You\'ll pay in its currency.'),
    ('Tell us about you', 'Your name, email and phone number.'),
    ('Secure your account', 'Create a password. Add a referral code if you have one.'),
  ];

  /// Moves a step in from the side it's coming from, with a little bounce.
  Widget _slide(Widget child, Animation<double> anim, ValueKey<int> current) {
    final incoming = child.key == current;
    final dir = (_forward ? 1.0 : -1.0) * (incoming ? 1.0 : -1.0);
    final move = anim.drive(CurveTween(curve: incoming ? Curves.easeOutBack : Curves.easeInCubic));
    return FadeTransition(
      opacity: anim.drive(CurveTween(curve: const Interval(0, 0.7, curve: Curves.easeOut))),
      child: SlideTransition(
        position: move.drive(Tween(begin: Offset(0.32 * dir, 0), end: Offset.zero)),
        child: child,
      ),
    );
  }

  Widget _wizardPanel() {
    final key = ValueKey(_step);
    final title = _titles[_step];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Back · Step n of 3 · progress
        Row(
          children: [
            Material(
              color: Colors.white.withValues(alpha: 0.14),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: _step > 0 ? 'Previous step' : 'Back',
                icon: const Icon(DPIcons.back, color: Colors.white, size: 20),
                onPressed: _back,
              ),
            ),
            const SizedBox(width: 12),
            Text('Step ${_step + 1} of 3', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutBack,
                        height: i == _step ? 6 : 4,
                        decoration: BoxDecoration(
                          color: i <= _step ? _mint : Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 460),
          transitionBuilder: (c, a) => _slide(c, a, key),
          layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topLeft, children: [...prev, if (cur != null) cur]),
          child: Column(
            key: key,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title.$1, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.1)),
              const SizedBox(height: 5),
              Text(title.$2, style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 14)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Swipe left for next, right for back.
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -300) {
              _next();
            } else if (v > 300 && _step > 0) {
              _goTo(_step - 1);
            }
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.26)),
                ),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 520),
                    transitionBuilder: (c, a) => _slide(c, a, key),
                    layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, if (cur != null) cur]),
                    child: KeyedSubtree(
                      key: key,
                      child: [_stepCountry, _stepDetails, _stepPassword][_step](),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Already have an account? ', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14)),
              GestureDetector(
                onTap: () => Navigator.pushReplacementNamed(context, '/login'),
                child: const Text('Log in', style: TextStyle(color: _mint, fontSize: 14, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
      );

  Widget _primary(String label, {bool enabled = true, bool loading = false, IconData icon = DPIcons.forward}) {
    return Opacity(
      opacity: enabled || loading ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_blue, Color(0xFF1D4ED8)]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled ? [BoxShadow(color: _blue.withValues(alpha: 0.45), blurRadius: 26, offset: const Offset(0, 12))] : const [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: ValueKey('signup-next-$_step'),
            borderRadius: BorderRadius.circular(16),
            onTap: loading ? null : _next,
            child: SizedBox(
              height: 54,
              child: Center(
                child: loading
                    ? const SizedBox(width: 28, height: 28, child: DPLogoLoader(size: 28, ring: false, disc: true))
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(width: 8),
                          Icon(icon, color: Colors.white, size: 18),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Step 1: "Choose your country" opens the list of African countries.
  /// A supported country moves on; any other shows that Dalabapay isn't
  /// available there yet (with an optional "Notify me").
  AfricanCountry? _unsupported;
  final _notifyEmail = TextEditingController();
  bool _notifying = false;
  bool _notified = false;

  Future<void> _chooseCountry() async {
    final c = await pickAfricanCountry(context, selected: _unsupported?.code ?? _country);
    if (c == null || !mounted) return;
    if (isSupportedCountry(c.code)) {
      setState(() {
        if (c.code != _country) _phoneController.clear();
        _country = c.code;
        _unsupported = null;
      });
      Future.delayed(const Duration(milliseconds: 420), () {
        if (mounted && _step == 0) _goTo(1);
      });
    } else {
      setState(() {
        _country = null;
        _unsupported = c;
        _notified = false;
      });
    }
  }

  Future<void> _notifyMe() async {
    final email = _notifyEmail.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      dpSnack(context, 'Enter a valid email', error: true);
      return;
    }
    setState(() => _notifying = true);
    try {
      await api.post('/api/waitlist', {'country': _unsupported!.code, 'email': email});
      if (mounted) setState(() => _notified = true);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _notifying = false);
    }
  }

  Widget _stepCountry() {
    final picked = _unsupported ?? africanCountry(_country);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('signup-country'),
            borderRadius: BorderRadius.circular(18),
            onTap: _chooseCountry,
            child: Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: picked == null ? 0.08 : 0.16),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: picked == null ? Colors.white.withValues(alpha: 0.24) : Colors.white, width: picked == null ? 1 : 2),
              ),
              child: Row(children: [
                if (picked == null)
                  Icon(Icons.public_rounded, color: Colors.white.withValues(alpha: 0.85))
                else
                  Text(picked.flag, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    picked?.name ?? 'Choose your country',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: picked == null ? 0.75 : 1),
                      fontSize: 16.5,
                      fontWeight: picked == null ? FontWeight.w500 : FontWeight.w800,
                    ),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_unsupported != null)
          _notAvailable(_unsupported!)
        else
          Text(
            _country == null
                ? 'This decides your services and currency. It can\'t be changed later.'
                : 'You\'ll pay in ${_countryInfo.currencyName}. This can\'t be changed later.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5, height: 1.4),
          ),
        const SizedBox(height: 14),
        if (_unsupported != null)
          TextButton(
            onPressed: _chooseCountry,
            child: const Text('Choose another country', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          )
        else
          _primary('Continue', enabled: _country != null),
      ],
    );
  }

  Widget _notAvailable(AfricanCountry c) {
    const ink = Color(0xFF7A3A0C);
    return Container(
      key: const ValueKey('country-not-available'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7EB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF8D3A0)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: Color(0xFFFDE7C6), shape: BoxShape.circle),
            child: const Icon(Icons.public_rounded, color: Color(0xFFB4561A), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Dalabapay isn\'t available in ${c.name} yet', style: const TextStyle(color: ink, fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                _notified
                    ? 'Thank you! We\'ll email you as soon as we launch in ${c.name}.'
                    : 'We\'re growing across Africa. Leave your email and we\'ll let you know when we launch in ${c.name}.',
                style: const TextStyle(color: Color(0xFF8A5A30), fontSize: 13, height: 1.45),
              ),
            ]),
          ),
        ]),
        if (!_notified) ...[
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('notify-email'),
            controller: _notifyEmail,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Color(0xFF1B2440)),
            decoration: InputDecoration(
              hintText: 'Your email',
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFF3D6AE))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFF3D6AE))),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _notifying ? null : _notifyMe,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE8833A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: Text(_notifying ? 'Saving…' : 'Notify me', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ]),
    );
  }

  /// Step 2: full name, email, phone.
  Widget _stepDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Full name'),
        DPField(
          controller: _fullNameController,
          hint: _sl ? 'Fatmata Kamara' : 'Adaeze Okafor',
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          suffix: const Icon(DPIcons.user, size: 21),
        ),
        const SizedBox(height: 12),
        _label('Email address'),
        DPField(
          controller: _emailController,
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          suffix: const Icon(DPIcons.mail, size: 21),
        ),
        const SizedBox(height: 12),
        _label('Phone number'),
        DPField(
          key: ValueKey('phone_$_country'),
          controller: _phoneController,
          hint: _countryInfo.phoneHint,
          keyboardType: TextInputType.phone,
          maxLength: _countryInfo.phoneLength,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _next(),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          prefix: _country == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(left: 14, right: 6),
                  child: DPFlag(_country!, width: 24),
                ),
          suffix: const Icon(DPIcons.phone, size: 21),
        ),
        const SizedBox(height: 10),
        _primary('Next', enabled: _step1Valid),
      ],
    );
  }

  /// Step 3: password, referral code, terms.
  Widget _stepPassword() {
    Widget req(String text, bool ok) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ok ? DPIcons.checkCircle : Icons.radio_button_unchecked_rounded, size: 15, color: ok ? _mint : Colors.white54),
            const SizedBox(width: 5),
            Text(text, style: TextStyle(fontSize: 12.5, color: ok ? _mint : Colors.white70)),
          ],
        );
    final mismatch = _confirmPasswordController.text.isNotEmpty && _confirmPasswordController.text != _passwordController.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Create password'),
        DPField(
          controller: _passwordController,
          hint: '••••••••••',
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          suffix: IconButton(
            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
            icon: Icon(_obscurePassword ? DPIcons.eyeOff : DPIcons.eye, size: 21),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            req('8+ characters', _hasMinLength),
            req('Upper & lower case', _hasUppercase && _hasLowercase),
            req('A number', _hasNumber),
          ],
        ),
        const SizedBox(height: 12),
        _label('Confirm password'),
        DPField(
          controller: _confirmPasswordController,
          hint: '••••••••••',
          obscureText: _obscureConfirmPassword,
          textInputAction: TextInputAction.next,
          suffix: IconButton(
            tooltip: _obscureConfirmPassword ? 'Show password' : 'Hide password',
            icon: Icon(_obscureConfirmPassword ? DPIcons.eyeOff : DPIcons.eye, size: 21),
            onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
          ),
        ),
        if (mismatch)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 2),
            child: Text('Passwords don\'t match', style: TextStyle(color: Color(0xFFFCA5A5), fontSize: 12.5)),
          ),
        const SizedBox(height: 12),
        _label('Referral code (optional)'),
        DPField(
          controller: _referralCodeController,
          hint: 'Enter a referral code',
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => setState(() => _agreedToTerms = !_agreedToTerms),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _agreedToTerms,
                  activeColor: _mint,
                  checkColor: _navy,
                  side: const BorderSide(color: Colors.white70, width: 1.5),
                  onChanged: (v) => setState(() => _agreedToTerms = v ?? false),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                    children: [
                      const TextSpan(text: 'I agree to Dalabapay\'s '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/terms'),
                          child: const Text('Terms & Conditions',
                              style: TextStyle(color: _mint, fontSize: 13, fontWeight: FontWeight.w700, decoration: TextDecoration.underline, decorationColor: _mint)),
                        ),
                      ),
                      const TextSpan(text: ' and '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/privacy'),
                          child: const Text('Privacy Policy',
                              style: TextStyle(color: _mint, fontSize: 13, fontWeight: FontWeight.w700, decoration: TextDecoration.underline, decorationColor: _mint)),
                        ),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!, style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 14),
        _primary('Create account', enabled: _detailsValid, loading: _isLoading, icon: Icons.check_rounded),
      ],
    );
  }

  /// Step 2 — "One quick check." email code.
  Widget _buildEmailVerificationBlock() {
    final email = _emailController.text.trim();
    return Column(
      children: [
        DPTopBar(title: _phoneCode ? 'Verify your phone' : 'Verify your email', onBack: _backToDetails),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DPIconBadge(_phoneCode ? DPIcons.sms : DPIcons.mail, size: 64, iconSize: 30),
                const SizedBox(height: 28),
                Text('One quick check.', style: DP.display),
                const SizedBox(height: 10),
                Text(
                  _phoneCode
                      ? (_sendingSms && _sms
                          ? 'Sending a 6-digit code by SMS to $_phoneE164…'
                          : 'Enter the 6-digit code we texted to $_phoneE164.')
                      : 'Enter the 6-digit code we sent to $email.',
                  style: DP.body.copyWith(color: DP.muted),
                ),
                const SizedBox(height: 26),
                DPCodeInput(
                  controller: _otpController,
                  length: 6,
                  obscure: false,
                  autofocus: true,
                  onCompleted: (_) {
                    if (!_isLoading) _verifyAndCreate();
                  },
                ),
                if (_error != null)
                  DPHelper(_error!, color: DP.red, icon: DPIcons.alert),
                const SizedBox(height: 16),
                Center(
                  child: _resendSeconds > 0
                      ? Text(
                          'Resend code in 00:${_resendSeconds.toString().padLeft(2, '0')}',
                          style: DP.caption,
                        )
                      : DPTextLink(
                          label: 'Resend code',
                          onTap: _resend,
                        ),
                ),
                const SizedBox(height: 22),
                DPButton(
                  label: _isLoading
                      ? 'Creating your account…'
                      : (_phoneCode ? 'Verify phone' : 'Verify email'),
                  loading: _isLoading,
                  onPressed: _otpController.text.trim().length == 6 && !_isLoading
                      ? _verifyAndCreate
                      : null,
                ),
                const SizedBox(height: 10),
                Center(
                  child: DPTextLink(
                    label: _phoneCode ? 'Change phone number' : 'Change email address',
                    onTap: _isLoading ? null : _backToDetails,
                  ),
                ),
                if (_emailCode && _canChoose) ...[
                  const SizedBox(height: 6),
                  Center(
                    child: DPTextLink(
                      label: 'Didn\'t get the email? Text me a code instead',
                      onTap: _isLoading ? null : () => _pick('sms'),
                    ),
                  ),
                ],
                if (_phoneCode && (_emailBackup || _canChoose)) ...[
                  const SizedBox(height: 6),
                  Center(
                    child: DPTextLink(
                      label: 'Didn\'t get the SMS? Verify by email instead',
                      onTap: _isLoading
                          ? null
                          : (_canChoose ? () => _pick(_emailCodeOption ? 'email' : 'email_link') : _switchToEmail),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                DPBanner(
                  _phoneCode
                      ? 'The SMS can take up to a minute. Make sure the number is right and your phone has signal.'
                      : 'Can\'t find your code? Check your inbox and spam folder. Codes expire after 10 minutes.',
                ),
                const SizedBox(height: 36),
                Center(
                  child: Column(
                    children: [
                      Text('Still having trouble?', style: DP.caption),
                      const SizedBox(height: 4),
                      DPTextLink(
                        label: 'Get help from our team',
                        onTap: () => Navigator.pushNamed(context, '/help'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
