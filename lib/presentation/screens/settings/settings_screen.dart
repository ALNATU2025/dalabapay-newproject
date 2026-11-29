// lib/presentation/screens/settings/settings_screen.dart
// Profile + Security. Details come from the session (GET /api/me); the
// notifications switch saves to PATCH /api/me/preferences.
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/quick_login.dart';
import '../../widgets/pin_sheet.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../ui/ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _securityView = false;
  bool _savingPush = false;

  AppUser? get _user => Session.instance.user;
  bool get _kycVerified => _user?.kycStatus == 'verified';

  @override
  void initState() {
    super.initState();
    Session.instance.addListener(_onSession);
    Session.instance.refreshQuietly();
    _loadBiometric();
  }

  @override
  void dispose() {
    Session.instance.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() {
    if (mounted) setState(() {});
  }

  String get _kycLabel => switch (_user?.kycStatus) {
        'verified' => 'Verified',
        'pending' => 'Pending',
        'rejected' => 'Rejected',
        _ => 'Not started',
      };

  Color get _kycColor => switch (_user?.kycStatus) {
        'verified' => DP.green,
        'rejected' => DP.red,
        _ => DP.amber,
      };

  Future<void> _setPush(bool v) async {
    setState(() => _savingPush = true);
    try {
      final u = await api.patch('/api/me/preferences', {'pushEnabled': v});
      if (u is Map) Session.instance.setUser(u.cast<String, dynamic>());
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _savingPush = false);
    }
  }

  Widget _divider() => Divider(height: 1, color: DP.borderSoft);

  Widget _statusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    String? status,
    Color? statusColor,
    VoidCallback? onTap,
  }) {
    return DPMenuRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status != null) _statusChip(status, statusColor ?? DP.green),
          Icon(DPIcons.chevronRight, color: DP.muted, size: 22),
        ],
      ),
    );
  }

  void _showDoc(String title) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: DP.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            const DPSheetHandle(),
            const SizedBox(height: 8),
            Text(title, style: DP.title),
            const SizedBox(height: 12),
            Text(
              'Placeholder text. Add your real $title here.\n\n'
              '1. Introduction\nDalabapay ("we", "us") provides wallet and bill payment services.\n\n'
              '2. Your information\nWe collect the details you give us to run your account.\n\n'
              '3. Contact\nReach us from Help & Support in the app.',
              style: DP.body.copyWith(color: DP.inkSoft, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  void _showAbout() {
    showModalBottomSheet(
      context: context,
      backgroundColor: DP.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DPSheetHandle(),
              const SizedBox(height: 12),
              const DPLogoMark(size: 48),
              const SizedBox(height: 8),
              Text('Dalabapay', style: DP.title),
              const SizedBox(height: 4),
              Text('Smart Life Fast Pay', style: DP.caption),
              const SizedBox(height: 16),
              DPMenuRow(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () {
                  Navigator.pop(ctx);
                  _showDoc('Privacy Policy');
                },
              ),
              DPMenuRow(
                icon: Icons.description_outlined,
                title: 'Terms & Conditions',
                onTap: () {
                  Navigator.pop(ctx);
                  _showDoc('Terms & Conditions');
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Dalabapay · Version 1.0.0',
                style: DP.caption.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPersonalInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: DP.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DPSheetHandle(),
              const SizedBox(height: 8),
              Text('Personal information', style: DP.title),
              const SizedBox(height: 16),
              DPCard(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  children: [
                    DPSummaryRow('Full name', _user?.fullName ?? ''),
                    DPSummaryRow('Email', _user?.email ?? ''),
                    DPSummaryRow('Phone', _user?.phone ?? ''),
                    DPSummaryRow('Referral code', _user?.referralCode ?? ''),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'To change your name, email or phone number, contact support from Help.',
                style: DP.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _uploadingPhoto = false;
  bool _bioSupported = false;
  bool _bioOn = false;

  Future<void> _loadBiometric() async {
    final supported = await QuickLogin.biometricsSupported;
    final on = await QuickLogin.biometricEnabled;
    if (mounted) setState(() {
      _bioSupported = supported;
      _bioOn = on;
    });
  }

  Future<void> _setBiometric(bool on) async {
    if (!on) {
      await QuickLogin.disableBiometric();
      if (mounted) setState(() => _bioOn = false);
      return;
    }
    final pin = await askPin(context, title: 'Turn on fingerprint sign-in', message: 'Enter your payment PIN to confirm.');
    if (pin == null || !mounted) return;
    try {
      final ok = await QuickLogin.enableBiometric(pin);
      if (!mounted) return;
      setState(() => _bioOn = ok);
      dpSnack(context, ok ? 'Fingerprint sign-in is on' : 'Fingerprint check was cancelled', success: ok, error: !ok);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    }
  }

  /// Take or choose a profile photo (or remove it).
  Future<void> _changePhoto() async {
    final has = _user?.avatar != null;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: DP.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DPSheetHandle(),
              const SizedBox(height: 8),
              Text('Profile photo', style: DP.title),
              const SizedBox(height: 8),
              DPMenuRow(icon: DPIcons.camera, title: 'Take a photo', onTap: () => Navigator.pop(ctx, 'camera')),
              DPMenuRow(icon: DPIcons.download, title: 'Choose from gallery', onTap: () => Navigator.pop(ctx, 'gallery')),
              if (has) DPMenuRow(icon: DPIcons.close, title: 'Remove photo', color: DP.red, onTap: () => Navigator.pop(ctx, 'remove')),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      if (choice == 'remove') {
        await api.delete('/api/me/avatar');
      } else {
        final file = await ImagePicker().pickImage(
          source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 512,
          maxHeight: 512,
          imageQuality: 75,
          preferredCameraDevice: CameraDevice.front,
        );
        if (file == null) return;
        final bytes = await file.readAsBytes();
        if (bytes.length > 290 * 1024) {
          if (mounted) dpSnack(context, 'That photo is too large. Please choose another.', error: true);
          return;
        }
        await api.put('/api/me/avatar', {'image': base64Encode(bytes)});
      }
      final me = await api.get('/api/me');
      if (me is Map) Session.instance.setUser(me.cast<String, dynamic>());
      if (mounted) {
        setState(() {});
        dpSnack(context, choice == 'remove' ? 'Photo removed' : 'Profile photo updated', success: true);
      }
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _confirmLogout() async {
    final ok = await dpDialog(
      context,
      title: 'Log out?',
      message: 'You\'ll need your password or PIN to get back in.',
      confirmLabel: 'Log Out',
      cancelLabel: 'Cancel',
      tone: DPTone.error,
      icon: DPIcons.logout,
      destructive: true,
    );
    if (ok == true && mounted) {
      await Session.instance.logout();
      if (!mounted) return;
      final quick = await QuickLogin.available;
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, quick ? '/quick-login' : '/login', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_securityView,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _securityView) setState(() => _securityView = false);
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              DPTopBar(
                title: _securityView ? 'Security' : 'Profile',
                onBack: _securityView
                    ? () => setState(() => _securityView = false)
                    : null,
                trailing: _securityView
                    ? null
                    : DPIconSquare(
                        icon: DPIcons.settings,
                        size: 40,
                        color: DP.navyInk,
                        background: Colors.transparent,
                        semanticLabel: 'Security settings',
                        onTap: () => setState(() => _securityView = true),
                      ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.05, 0),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  ),
                  child: _securityView
                      ? KeyedSubtree(
                          key: const ValueKey('security'),
                          child: _buildSecurity(),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('profile'),
                          child: _buildProfile(),
                        ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DPBottomNav(
          index: 3,
          items: kDPTabs,
          onCenter: () => Navigator.pushNamed(context, '/send-money'),
          onTap: (i) {
            if (i == 3) {
              if (_securityView) setState(() => _securityView = false);
              return;
            }
            Navigator.of(context).maybePop(
              const ['home', 'transactions', 'services', 'profile'][i],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSecurity() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        DPBrandPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              _tile(
                icon: DPIcons.key,
                title: 'Change Password',
                onTap: () => Navigator.pushNamed(context, '/change-password'),
              ),
              _divider(),
              _tile(
                icon: DPIcons.lock,
                title: 'Change Payment PIN',
                onTap: () => Navigator.pushNamed(context, '/change-pin'),
              ),
              _divider(),
              DPMenuRow(
                icon: DPIcons.bell,
                title: 'Push Notifications',
                subtitle: 'Payment alerts on this phone',
                trailing: Switch(
                  value: _user?.pushEnabled ?? true,
                  onChanged: _savingPush ? null : _setPush,
                ),
              ),
              _divider(),
              if (_bioSupported) ...[
                DPMenuRow(
                  icon: Icons.fingerprint_rounded,
                  title: 'Fingerprint / Face sign-in',
                  subtitle: 'Sign back in without your PIN',
                  trailing: Switch(value: _bioOn, onChanged: _setBiometric),
                ),
                _divider(),
              ],
              _tile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () => _showDoc('Privacy Policy'),
              ),
              _divider(),
              _tile(
                icon: Icons.description_outlined,
                title: 'Terms & Conditions',
                onTap: () => _showDoc('Terms & Conditions'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const DPBanner(
          'Never share your password or payment PIN — Dalabapay staff will never ask for them.',
          tone: DPTone.info,
        ),
      ],
    );
  }

  Widget _buildProfile() {
    final u = _user;
    final tier = (u?.tier ?? 0) == 0 ? 1 : u!.tier;
    String money(double v) => DP.moneyIn(v, u?.currency ?? 'NGN', decimals: false);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        DPAppear(
          scaleFrom: 0.96,
          child: _ProfileHero(
            name: u?.fullName ?? '',
            phone: u?.phone ?? '',
            email: u?.email ?? '',
            photo: u?.avatarBytes,
            uploading: _uploadingPhoto,
            onPhoto: _changePhoto,
            chips: [
              _HeroChip(
                icon: _kycVerified ? Icons.verified_rounded : DPIcons.badge,
                label: _kycVerified ? 'Verified' : (_kycLabel == 'Not started' ? 'Not verified' : _kycLabel),
                color: _kycVerified ? const Color(0xFF6EE7B7) : const Color(0xFFFDE68A),
                onTap: _kycVerified || (u?.isSierraLeone ?? false) ? null : () => Navigator.pushNamed(context, '/kyc'),
              ),
              _HeroChip(
                icon: Icons.stairs_rounded,
                label: tier < 4 ? 'Tier $tier · Upgrade' : 'Tier $tier',
                color: const Color(0xFF93C5FD),
                onTap: () => Navigator.pushNamed(context, '/tiers'),
              ),
              _HeroChip(
                icon: Icons.public_rounded,
                label: (u?.isSierraLeone ?? false) ? 'Sierra Leone' : 'Nigeria',
                color: const Color(0xFFC4B5FD),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Stats.
        DPAppear(
          delay: const Duration(milliseconds: 80),
          child: Row(
            children: [
              Expanded(child: _StatTile(label: 'Wallet', value: money(u?.balance ?? 0), icon: DPIcons.wallet, hue: const Color(0xFF10B981))),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Earnings',
                  value: money(u?.commissionBalance ?? 0),
                  icon: DPIcons.sparkle,
                  hue: const Color(0xFF8B5CF6),
                  onTap: () => Navigator.pushNamed(context, '/commission'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Invite code',
                  value: (u?.referralCode ?? '').isEmpty ? '—' : u!.referralCode,
                  icon: DPIcons.referral,
                  hue: const Color(0xFF3B82F6),
                  onTap: () => Navigator.pushNamed(context, '/referral'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        // Quick actions.
        DPAppear(
          delay: const Duration(milliseconds: 140),
          child: GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.82,
            children: [
              DPServiceTile(icon: DPIcons.user, label: 'Personal info', onTap: _showPersonalInfo),
              DPServiceTile(icon: DPIcons.lock, label: 'Security', onTap: () => setState(() => _securityView = true)),
              DPServiceTile(icon: DPIcons.referral, label: 'Refer & Earn', onTap: () => Navigator.pushNamed(context, '/referral')),
              DPServiceTile(icon: DPIcons.bell, label: 'Alerts', onTap: () => Navigator.pushNamed(context, '/notifications')),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _buildAppearance(),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('ACCOUNT', style: DP.caption.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        ),
        DPBrandPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              _tile(
                icon: DPIcons.shieldCheck,
                title: 'KYC Verification',
                status: _kycLabel,
                statusColor: _kycColor,
                onTap: () => Navigator.pushNamed(context, '/kyc'),
              ),
              _divider(),
              _tile(
                icon: Icons.stairs_rounded,
                title: 'Account Level',
                status: 'Tier $tier',
                statusColor: const Color(0xFF3B82F6),
                onTap: () => Navigator.pushNamed(context, '/tiers'),
              ),
              _divider(),
              _tile(
                icon: DPIcons.sparkle,
                title: 'Earnings',
                onTap: () => Navigator.pushNamed(context, '/commission'),
              ),
              if (_user?.isAdmin ?? false) ...[
                _divider(),
                _tile(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Admin Console',
                  status: (_user?.role ?? 'admin').toUpperCase(),
                  statusColor: DP.navyInk,
                  onTap: () => Navigator.pushNamed(context, '/admin'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('SUPPORT', style: DP.caption.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        ),
        DPBrandPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              _tile(
                icon: DPIcons.help,
                title: 'Help & Support',
                onTap: () => Navigator.pushNamed(context, '/help'),
              ),
              _divider(),
              _tile(
                icon: DPIcons.info,
                title: 'About Dalabapay',
                onTap: _showAbout,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        DPOutlineButton(
          label: 'Log Out',
          color: DP.red,
          icon: DPIcons.logout,
          onPressed: _confirmLogout,
        ),
        const SizedBox(height: 10),
        Center(child: Opacity(opacity: 0.5, child: DPWordmark(height: 18))),
      ],
    );
  }

  /// Theme picker: Normal (light), Dark, or follow the phone (System).
  Widget _buildAppearance() {
    const modes = [ThemeMode.light, ThemeMode.dark, ThemeMode.system];
    final current = ThemeController.instance.value;
    return DPBrandPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DPIconBadge.blue(
                DP.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                size: 36,
                iconSize: 19,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appearance', style: DP.bodyStrong),
                    Text(
                      current == ThemeMode.system
                          ? 'Following your phone (${DP.isDark ? 'dark' : 'normal'})'
                          : '${ThemeController.label(current)} theme',
                      style: DP.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DPSegmented(
            options: [for (final m in modes) ThemeController.label(m)],
            index: modes.indexOf(current),
            onChanged: (i) {
              ThemeController.instance.setMode(modes[i]);
              setState(() {});
            },
          ),
        ],
      ),
    );
  }
}

/// Profile hero: flowing green → blue → violet card with the floating logo,
/// the photo in its spinning ring, name, contacts and status chips.
class _ProfileHero extends StatefulWidget {
  final String name;
  final String phone;
  final String email;
  final Uint8List? photo;
  final bool uploading;
  final VoidCallback onPhoto;
  final List<_HeroChip> chips;
  const _ProfileHero({
    required this.name,
    required this.phone,
    required this.email,
    required this.photo,
    required this.uploading,
    required this.onPhoto,
    required this.chips,
  });

  @override
  State<_ProfileHero> createState() => _ProfileHeroState();
}

class _ProfileHeroState extends State<_ProfileHero> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    if (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) _t.repeat();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final v = DPMotion.reduced(context) ? 0.25 : _t.value;
        final w = math.sin(v * 2 * math.pi);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              begin: Alignment(-1 + w * 0.6, -1),
              end: Alignment(1, 1 - w * 0.6),
              colors: DP.isDark
                  ? const [Color(0xFF0B3B33), Color(0xFF12307A), Color(0xFF3B1C7A)]
                  : const [Color(0xFF079A68), Color(0xFF2563EB), Color(0xFF7C3AED)],
            ),
            boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withValues(alpha: 0.30), blurRadius: 30, offset: const Offset(0, 14))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(
              children: [
                Positioned(
                  right: -30 + w * 10,
                  top: -20,
                  child: Opacity(opacity: 0.12, child: Transform.rotate(angle: -0.2, child: const DPLogoMark(size: 170))),
                ),
                Positioned(
                  left: -40,
                  bottom: -60,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)]),
                    ),
                  ),
                ),
                child!,
              ],
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        child: Column(
          children: [
            GestureDetector(
              onTap: widget.onPhoto,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  DPAuthAvatar(name: widget.name, bytes: widget.photo, size: 84),
                  Positioned(
                    right: 2,
                    bottom: 4,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8)],
                      ),
                      child: widget.uploading
                          ? const Padding(padding: EdgeInsets.all(4), child: DPLogoLoader(size: 22, ring: false))
                          : const Icon(DPIcons.camera, size: 16, color: Color(0xFF2563EB)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.3),
            ),
            const SizedBox(height: 2),
            Text(
              [widget.phone, widget.email].where((x) => x.isNotEmpty).join('  ·  '),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: widget.chips),
          ],
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const _HeroChip({required this.icon, required this.label, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          if (onTap != null) ...[
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, size: 14, color: Colors.white.withValues(alpha: 0.8)),
          ],
        ]),
      ),
    );
  }
}

/// Small glass stat card with a gradient icon dot.
class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color hue;
  final VoidCallback? onTap;
  const _StatTile({required this.label, required this.value, required this.icon, required this.hue, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DPBrandPanel(
        radius: 18,
        markSize: 70,
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [hue, Color.lerp(hue, const Color(0xFF2563EB), 0.5)!]),
              ),
              child: Icon(icon, size: 15, color: Colors.white),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: DP.ink)),
            ),
            Text(label, style: DP.caption),
          ],
        ),
      ),
    );
  }
}
