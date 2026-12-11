import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/app_failure.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hatian_mark.dart';
import '../widgets/theme_mode_picker.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.user,
    required this.authService,
    required this.firestoreService,
    super.key,
  });

  final AppUser user;
  final AuthService authService;
  final ProfileService firestoreService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _streamVersion = 0;
  bool _busy = false;

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out of Hatian?'),
        content: const Text('You can sign back in any time with your email and password.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay here'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.authService.signOut();
      // Profile is opened on top of the groups screen; go back to the root so
      // the signed-out app shows the sign-in screen.
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AppFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createMissingProfile() async {
    final name = widget.user.name.trim();
    if (name.length < 2) {
      _showMessage('Profile name is missing. Sign out and create your account again.');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.firestoreService.createProfile(
        UserProfile(
          uid: widget.user.uid,
          name: name,
          email: widget.user.email,
          paymentNote: '',
        ),
      );
    } on AppFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editPaymentNote(UserProfile profile) async {
    final paymentNote = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PaymentNoteSheet(initialValue: profile.paymentNote),
    );
    if (paymentNote == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.firestoreService.updatePaymentNote(
        profile: profile,
        paymentNote: paymentNote,
      );
      if (mounted) _showMessage('Payment details updated.');
    } on AppFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your profile', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton.icon(
            key: const Key('profile.signOut'),
            onPressed: _busy ? null : _signOut,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: StreamBuilder<UserProfile?>(
              key: ValueKey(_streamVersion),
              stream: widget.firestoreService.watchProfile(widget.user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _ProfileStateCard(
                    icon: Icons.cloud_off_rounded,
                    title: 'Couldn’t load your profile',
                    message: snapshot.error.toString(),
                    actionLabel: 'Try again',
                    onAction: () => setState(() => _streamVersion++),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }
                final profile = snapshot.data;
                if (profile == null) {
                  return _ProfileStateCard(
                    icon: Icons.person_add_alt_1_rounded,
                    title: 'Finishing your profile',
                    message:
                    'Your Hatian account is ready. Save your profile details to continue.',
                    actionLabel: _busy ? 'Saving…' : 'Set up profile',
                    onAction: _busy ? null : _createMissingProfile,
                  );
                }
                return _profileContent(profile);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileContent(UserProfile profile) {
    final initial = profile.name.trim().isEmpty ? '?' : profile.name.trim()[0].toUpperCase();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: context.hc.hero,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -15,
                top: -34,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: const BoxDecoration(
                    color: Color(0x171fffff),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.deepForest,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const HatianMark(size: 42),
                    ],
                  ),
                  const SizedBox(height: 27),
                  Text(
                    profile.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    profile.email,
                    style: const TextStyle(color: Color(0xFFC9DED5), fontSize: 14),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_user_rounded, size: 15, color: AppColors.lime),
                        SizedBox(width: 7),
                        Text(
                          'Email account',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PAYMENT DETAILS',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.hc.muted,
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Make settling up simple.',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              key: const Key('profile.editPaymentNote'),
              onPressed: _busy ? null : () => _editPaymentNote(profile),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Edit'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        InkWell(
          key: const Key('profile.paymentNoteCard'),
          borderRadius: BorderRadius.circular(22),
          onTap: _busy ? null : () => _editPaymentNote(profile),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.hc.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: context.hc.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.hc.mint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.account_balance_wallet_outlined, color: context.hc.onMint),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payment note / handle',
                        style: TextStyle(color: context.hc.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.paymentNote.isEmpty ? 'Add GCash or preferred method' : profile.paymentNote,
                        style: TextStyle(
                          color: profile.paymentNote.isEmpty ? context.hc.muted : Theme.of(context).colorScheme.onSurface,
                          fontWeight: profile.paymentNote.isEmpty ? FontWeight.w500 : FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: context.hc.muted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Appearance',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Choose how Hatian looks on your phone.',
          style: TextStyle(color: context.hc.muted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        const ThemeModePicker(),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.hc.mint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, color: context.hc.onMint, size: 19),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your payment note is stored with your profile. Hatian never connects to your bank.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_busy) ...[
          const SizedBox(height: 18),
          const LinearProgressIndicator(),
        ],
      ],
    );
  }
}

class _ProfileStateCard extends StatelessWidget {
  const _ProfileStateCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: context.hc.card,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: context.hc.line),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 38, color: context.hc.onMint),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentNoteSheet extends StatefulWidget {
  const _PaymentNoteSheet({required this.initialValue});

  final String initialValue;

  @override
  State<_PaymentNoteSheet> createState() => _PaymentNoteSheetState();
}

class _PaymentNoteSheetState extends State<_PaymentNoteSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 13, 24, 28),
        decoration: BoxDecoration(
          color: context.hc.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.hc.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 23),
              Text(
                'Where should friends send your share?',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Add a GCash number or preferred payment method. Leave blank if you prefer.',
                style: TextStyle(color: context.hc.muted, height: 1.4),
              ),
              const SizedBox(height: 18),
              TextField(
                key: const Key('profile.paymentNoteInput'),
                controller: _controller,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. GCash · 09XX XXX XXXX',
                  counterText: 'Visible to you in your profile',
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                key: const Key('profile.savePaymentNote'),
                onPressed: () => Navigator.pop(context, _controller.text.trim()),
                child: const Text('Save payment details'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}