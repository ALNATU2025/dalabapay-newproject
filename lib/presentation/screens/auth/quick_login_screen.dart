// lib/presentation/screens/auth/quick_login_screen.dart
// "Welcome back": the person's photo and name, then the PIN (or
// fingerprint / face) to get back in — used when the session has expired,
// after logging out, and when opening the app.
//   POST /api/auth/quick-login   (device key + PIN, or biometric key)
// Older installs without a device key unlock with the saved session
// (POST /api/auth/pin/verify), or go to the password login.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/quick_login.dart';
import '../../../ui/ui.dart';

class QuickLoginScreen extends StatefulWidget {
  /// Shown above the PIN, e.g. "Your session has ended".
  final String? notice;
  const QuickLoginScreen({super.key, this.notice});

  @override
  State<QuickLoginScreen> createState() => _QuickLoginScreenState();
}

class _QuickLoginScreenState extends State<QuickLoginScreen> {
  QuickProfile? _profile;
  bool _hasDevice = false;
  bool _bioReady = false;
  bool _bioSupported = false;
  String _pin = '';
  String _error = '';
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    SecureScreen.enter();
    _load();
  }

  @override
  void dispose() {
    SecureScreen.exit();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await QuickLogin.profile();
    final bio = await QuickLogin.biometricEnabled;
    final supported = await QuickLogin.biometricsSupported;
    if (!mounted) return;
    // No device key and no saved session: password login.
    if (p == null && !api.hasToken) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      return;
    }
    setState(() {
      _profile = p;
      _hasDevice = p != null;
      _bioReady = bio && supported && p != null;
      _bioSupported = supported;
    });
    // Offer the fingerprint straight away.
    if (_bioReady) _biometric();
  }

  String get _name {
    final p = _profile;
    if (p != null) return p.firstName;
    return Session.instance.user?.firstName ?? 'there';
  }

  String get _fullName => _profile?.fullName ?? Session.instance.user?.fullName ?? '';

  Uint8List? get _photo => _profile?.avatarBytes ?? Session.instance.user?.avatarBytes;

  void _digit(String d) {
    if (_checking || _pin.length >= 6) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = '';
      _pin += d;
    });
    if (_pin.length == 6) _submit();
  }

  void _back() {
    if (_checking || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _done(Map<String, dynamic>? data) async {
    if (data != null) await Session.instance.start(data);
    await Session.instance.refreshQuietly();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, Session.instance.homeRoute, (_) => false);
  }

  Future<void> _submit() async {
    setState(() => _checking = true);
    final pin = _pin;
    try {
      if (_hasDevice) {
        final data = await QuickLogin.signInWithPin(pin);
        if (!mounted) return;
        await _offerBiometric(data, pin);
        await _done(data);
      } else {
        // Saved session from before quick sign-in existed.
        await api.post('/api/auth/pin/verify', {'pin': pin});
        await _done(null);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'DEVICE_REVOKED') {
        await QuickLogin.revoked();
        if (!mounted) return;
        await dpDialog(context,
            title: 'Please log in again', message: 'For your security, log in with your password on this phone.', tone: DPTone.info);
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
        return;
      }
      HapticFeedback.heavyImpact();
      setState(() {
        _checking = false;
        _pin = '';
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _pin = '';
        _error = errorMessage(e);
      });
    }
  }

  /// After a PIN sign-in, offer fingerprint sign-in once.
  Future<void> _offerBiometric(Map<String, dynamic> data, String pin) async {
    if (!_bioSupported || await QuickLogin.biometricEnabled) return;
    if (await api.readFlag('bio_offered')) return;
    await api.setFlag('bio_offered');
    if (!mounted) return;
    final yes = await dpDialog(
      context,
      title: 'Use your fingerprint next time?',
      message: 'Sign in faster with your fingerprint or face. You can turn it off in Profile → Security.',
      confirmLabel: 'Turn on',
      cancelLabel: 'Not now',
      tone: DPTone.info,
    );
    if (yes != true) return;
    // The new session is needed to turn it on.
    final token = data['token']?.toString();
    if (token != null) await api.setToken(token);
    try {
      await QuickLogin.enableBiometric(pin);
    } catch (_) {}
  }

  Future<void> _biometric() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _error = '';
    });
    try {
      final data = await QuickLogin.signInWithBiometric();
      if (!mounted) return;
      if (data == null) {
        setState(() => _checking = false);
        return;
      }
      await _done(data);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'BIOMETRIC_INVALID') await QuickLogin.disableBiometric();
      setState(() {
        _checking = false;
        _bioReady = e.code != 'BIOMETRIC_INVALID';
        _error = e.message;
      });
    }
  }

  Future<void> _usePassword() async {
    final notMe = await dpDialog(
      context,
      title: 'Log in with password?',
      message: 'This removes $_name\'s quick sign-in from this phone.',
      confirmLabel: 'Continue',
      cancelLabel: 'Cancel',
      tone: DPTone.info,
    );
    if (notMe != true) return;
    await QuickLogin.forget();
    await Session.instance.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DPPinLayout(
        name: _fullName,
        photo: _photo,
        title: _name,
        subtitle: _bioReady ? 'Touch the fingerprint or enter your PIN' : 'Enter your 6-digit PIN to continue',
        notice: widget.notice,
        filled: _pin.length,
        error: _error,
        checking: _checking,
        onDigit: _digit,
        onBackspace: _back,
        onBiometric: _bioReady ? _biometric : null,
        footer: [
          DPTextLink(label: 'Forgot PIN?', color: DP.green, onTap: () => Navigator.pushNamed(context, '/forgot-password')),
          const SizedBox(height: 2),
          DPTextLink(label: 'Not $_name? Log in with password', color: DP.muted, onTap: _usePassword),
        ],
      ),
    );
  }
}
