// lib/presentation/screens/auth/login_screen.dart
// Email/phone + password login (POST /api/auth/login).
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/dev_code.dart';
import '../../../core/format.dart';
import 'device_verify_screen.dart';
import '../../../ui/ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  /// NG or SL — must be picked before logging in.
  String? _country;
  DPCountry get _countryInfo => DPCountry.of(_country);

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;
  String? _error;

  late final AnimationController _fadeController = AnimationController(
    duration: const Duration(milliseconds: 800),
    vsync: this,
  )..forward();
  late final Animation<double> _fadeAnimation =
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);

  bool get _formValid =>
      _country != null &&
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(() => setState(() {}));
    _passwordController.addListener(() => setState(() {}));
    _restoreCountry();
  }

  /// Pre-selects the country used last time on this device.
  Future<void> _restoreCountry() async {
    final sl = await api.readFlag('login_country_sl');
    final ng = await api.readFlag('login_country_ng');
    if (!mounted || (!sl && !ng)) return;
    setState(() => _country ??= sl ? 'SL' : 'NG');
  }

  Future<void> _rememberCountry(String code) async {
    await api.setFlag(code == 'SL' ? 'login_country_sl' : 'login_country_ng', on: true);
    await api.setFlag(code == 'SL' ? 'login_country_ng' : 'login_country_sl', on: false);
  }

  /// Email as typed; a phone number in the chosen country's local form.
  String get _identifier {
    final raw = _emailController.text.trim();
    if (raw.contains('@')) return raw;
    return _countryInfo.localPhone(raw) ?? raw;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await api.post('/api/auth/login', {
        'identifier': _identifier,
        'password': _passwordController.text,
        'country': _country,
      });
      await _rememberCountry(_country!);
      final m = (data as Map).cast<String, dynamic>();
      // New device: confirm with the code emailed to the account first.
      if (m['verification'] == 'device') {
        if (!mounted) return;
        setState(() => _isLoading = false);
        showDevCode(context, m);
        final remember = _rememberMe;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DeviceVerifyScreen(
              challenge: str(m['challenge']),
              email: str(m['email']),
              method: str(m['method'], 'email'),
              phoneE164: str(m['phoneE164']),
              phone: str(m['phone']),
              onVerified: (session) => Session.instance.start(session, remember: remember),
            ),
          ),
        );
        return;
      }
      await Session.instance.start(m, remember: _rememberMe);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
          context, Session.instance.homeRoute, (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: wide ? _wideLayout(canPop) : _phoneLayout(canPop),
      ),
    );
  }

  // ── Layouts ─────────────────────────────────────────────────

  static const _photo = 'assets/images/banner_wow.jpg';
  static const _ink = Color(0xFF0E2766);
  static const _soft = Color(0xFF33456B);

  /// Phone: the photo fills the screen and melts into white; the form
  /// sits on frosted glass at the bottom.
  Widget _phoneLayout(bool canPop) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(_photo, fit: BoxFit.cover, alignment: const Alignment(0, -0.55), errorBuilder: (_, __, ___) => const SizedBox()),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.2, 0.4, 0.6, 1.0],
              colors: [Color(0x8CFFFFFF), Color(0x00FFFFFF), Color(0x26FFFFFF), Color(0xD9FFFFFF), Colors.white],
            ),
          ),
        ),
        SafeArea(
          child: CustomScrollView(
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (canPop) ...[_backButton(), const SizedBox(width: 10)],
                          _logoPill(),
                        ],
                      ),
                      const Spacer(),
                      const SizedBox(height: 120),
                      _heading(fontSize: 30),
                      const SizedBox(height: 16),
                      _glass(child: _form()),
                      const SizedBox(height: 16),
                      Center(child: _signUpLine()),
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

  /// Website: the photo fills the window with a headline; the frosted form
  /// floats on the right where the photo fades to white.
  Widget _wideLayout(bool canPop) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(_photo, fit: BoxFit.cover, alignment: const Alignment(-0.4, -0.4), errorBuilder: (_, __, ___) => const SizedBox()),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [0.0, 0.38, 0.62, 1.0],
              colors: [Color(0x14FFFFFF), Color(0x1FFFFFFF), Color(0xCCFFFFFF), Colors.white],
            ),
          ),
        ),
        // A soft white floor under the headline so it reads on the photo.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.55, 1.0],
              colors: [Color(0x00FFFFFF), Color(0xE6FFFFFF)],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(48, 28, 48, 36),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        if (canPop) ...[_backButton(), const SizedBox(width: 10)],
                        _logoPill(),
                      ]),
                      const Spacer(),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pay bills, add money and send money — fast.',
                              style: TextStyle(color: _ink, fontSize: 44, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -1.2),
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Airtime, data, electricity and TV in Nigeria and Sierra Leone. One account on the web and in the app.',
                              style: TextStyle(color: _soft, fontSize: 16, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 48),
                SizedBox(
                  width: 440,
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _heading(fontSize: 34),
                          const SizedBox(height: 18),
                          _glass(child: _form(), padding: 22),
                          const SizedBox(height: 18),
                          Center(child: _signUpLine()),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Pieces ──────────────────────────────────────────────────

  Widget _backButton() => Material(
        color: Colors.white.withValues(alpha: 0.85),
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: 'Back',
          icon: const Icon(DPIcons.back, color: _ink, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      );

  Widget _logoPill() => DPAppear(
        scaleFrom: 0.9,
        offsetY: 0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [BoxShadow(color: _ink.withValues(alpha: 0.12), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DPLogoMark(size: 28),
              const SizedBox(width: 8),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'Dalaba', style: TextStyle(color: DP.navyInk)),
                  TextSpan(text: 'pay', style: TextStyle(color: DP.green)),
                ]),
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4),
              ),
            ],
          ),
        ),
      );

  Widget _heading({required double fontSize}) => DPAppear(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Welcome back', style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.6, height: 1.1)),
            const SizedBox(height: 5),
            const Text('Log in to your Dalabapay account', style: TextStyle(fontSize: 14, color: _soft)),
          ],
        ),
      );

  /// Light frosted glass.
  Widget _glass({required Widget child, double padding = 16}) => ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [BoxShadow(color: _ink.withValues(alpha: 0.16), blurRadius: 50, offset: const Offset(0, 24))],
            ),
            child: child,
          ),
        ),
      );

  Widget _signUpLine() => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('New to Dalabapay? ', style: TextStyle(fontSize: 14, color: _soft)),
          DPTextLink(
            label: 'Create an account',
            fontSize: 14,
            onTap: () => Navigator.pushReplacementNamed(context, '/register'),
          ),
        ],
      );

  Widget _form() {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DPSelectField(
            value: _country == null ? null : '${_countryInfo.name} · ${_countryInfo.currencyName}',
            hint: 'Select country',
            leading: _country == null ? const Icon(DPIcons.globe, size: 20) : DPFlag(_country!, width: 24),
            onTap: () async {
              final picked = await dpPickFromList<DPCountry>(
                context,
                title: 'Select country',
                items: DPCountry.all,
                selected: _country == null ? null : _countryInfo,
                labelOf: (c) => c.name,
                subtitleOf: (c) => c.currencyName,
                leadingOf: (c) => DPFlag(c.code, width: 28),
              );
              if (picked != null && mounted) {
                setState(() {
                  _country = picked.code;
                  _error = null;
                });
              }
            },
          ),
          const SizedBox(height: 10),
          DPField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            hint: _country == null ? 'Email or Phone Number' : 'Email or phone (e.g. ${_countryInfo.phoneHint})',
            textInputAction: TextInputAction.next,
            prefix: const Icon(DPIcons.user, size: 20),
          ),
          const SizedBox(height: 10),
          DPField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            hint: 'Password',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (_formValid && !_isLoading) _handleLogin();
            },
            prefix: const Icon(DPIcons.lock, size: 20),
            suffix: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              icon: Icon(_obscurePassword ? DPIcons.eyeOff : DPIcons.eye, color: DP.muted, size: 20),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _rememberMe,
                  activeColor: DP.green,
                  side: BorderSide(color: DP.faint),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  onChanged: (v) => setState(() => _rememberMe = v ?? false),
                ),
              ),
              const SizedBox(width: 8),
              // Flexible: large system text sizes must not push
              // "Forgot password?" off the screen.
              Flexible(
                child: GestureDetector(
                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                  child: const Text('Remember me', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: _soft)),
                ),
              ),
              const SizedBox(width: 8),
              const Spacer(),
              DPTextLink(
                label: 'Forgot password?',
                fontSize: 13.5,
                onTap: () => Navigator.pushNamed(context, '/forgot-password'),
              ),
            ],
          ),
          if (_error != null) DPHelper(_error!, color: DP.red, icon: DPIcons.alert),
          const SizedBox(height: 14),
          _loginButton(),
        ],
      ),
    );
  }

  /// Green → blue gradient button (dimmed until the form is filled in).
  Widget _loginButton() {
    final enabled = _formValid && !_isLoading;
    return Opacity(
      opacity: enabled || _isLoading ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF079A68), Color(0xFF15368A)]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled ? [BoxShadow(color: const Color(0xFF15368A).withValues(alpha: 0.28), blurRadius: 26, offset: const Offset(0, 12))] : const [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? _handleLogin : null,
            child: SizedBox(
              height: 54,
              child: Center(
                child: _isLoading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('Log in', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
