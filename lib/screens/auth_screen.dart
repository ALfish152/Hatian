import 'package:flutter/material.dart';

import '../services/app_failure.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hatian_mark.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.authService, super.key});

  final AuthService authService;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isRegistering = false;
  bool _obscurePassword = true;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _switchMode(bool registering) {
    if (_isRegistering == registering) return;
    setState(() {
      _isRegistering = registering;
      _message = null;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_isRegistering) {
        await widget.authService.register(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await widget.authService.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
    } on AppFailure catch (error) {
      if (mounted) setState(() => _message = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      setState(
        () =>
            _message = 'Enter your email above and we will send a reset link.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.authService.sendPasswordReset(email);
      if (mounted) {
        setState(
          () => _message = 'Password reset link sent. Check your inbox.',
        );
      }
    } on AppFailure catch (error) {
      if (mounted) setState(() => _message = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _isValidEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 860;
          final content = wide
              ? Row(
                  children: [
                    const Expanded(child: _BrandHero()),
                    const SizedBox(width: 56),
                    SizedBox(width: 440, child: _buildFormCard()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BrandHero(compact: true),
                    const SizedBox(height: 28),
                    _buildFormCard(),
                  ],
                );

          return ColoredBox(
            color: AppColors.paper,
            child: SafeArea(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 44 : 24,
                        vertical: wide ? 32 : 20,
                      ),
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C173C33),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isRegistering ? 'Make room for everyone.' : 'Welcome back.',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.6),
            ),
            const SizedBox(height: 7),
            Text(
              _isRegistering
                  ? 'Create your account and keep shared costs in the clear.'
                  : 'Your shared expenses are right where you left them.',
              style: const TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 24),
            _modeSwitch(),
            const SizedBox(height: 22),
            if (_isRegistering) ...[
              _fieldLabel('FULL NAME'),
              TextFormField(
                key: const Key('auth.name'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(hintText: 'e.g. Alex Rivera'),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.length < 2) return 'Enter your full name.';
                  if (name.length > 80) {
                    return 'Name must be 80 characters or less.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
            ],
            _fieldLabel('EMAIL ADDRESS'),
            TextFormField(
              key: const Key('auth.email'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'you@example.com',
                prefixIcon: Icon(Icons.alternate_email_rounded, size: 20),
              ),
              validator: (value) {
                if (!_isValidEmail(value?.trim() ?? '')) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _fieldLabel('PASSWORD'),
            TextFormField(
              key: const Key('auth.password'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: _isRegistering
                  ? TextInputAction.next
                  : TextInputAction.done,
              autofillHints: [
                _isRegistering
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              onFieldSubmitted: _isRegistering ? null : (_) => _submit(),
              decoration: InputDecoration(
                hintText: _isRegistering
                    ? 'At least 8 characters'
                    : 'Your password',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
              ),
              validator: (value) {
                final password = value ?? '';
                if (_isRegistering && password.length < 8) {
                  return 'Use at least 8 characters.';
                }
                if (password.isEmpty) return 'Enter your password.';
                return null;
              },
            ),
            if (_isRegistering) ...[
              const SizedBox(height: 16),
              _fieldLabel('CONFIRM PASSWORD'),
              TextFormField(
                key: const Key('auth.confirmPassword'),
                controller: _confirmController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  hintText: 'Type it one more time',
                ),
                validator: (value) {
                  if ((value ?? '').isEmpty) return 'Confirm your password.';
                  if (value != _passwordController.text) {
                    return 'Passwords do not match.';
                  }
                  return null;
                },
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 14),
              _messageBox(_message!),
            ],
            if (!_isRegistering) ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _resetPassword,
                  child: const Text('Forgot password?'),
                ),
              ),
            ] else
              const SizedBox(height: 18),
            const SizedBox(height: 6),
            ElevatedButton(
              key: const Key('auth.submit'),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 21,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isRegistering ? 'Create account' : 'Sign in'),
            ),
            const SizedBox(height: 18),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined, size: 16, color: AppColors.muted),
                SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'Your details stay yours. No bank connection needed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _modeButton('Sign in', registering: false),
          _modeButton('Create account', registering: true),
        ],
      ),
    );
  }

  Widget _modeButton(String label, {required bool registering}) {
    final selected = _isRegistering == registering;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: _busy ? null : () => _switchMode(registering),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: selected
                  ? const [BoxShadow(color: Color(0x10173C33), blurRadius: 8)]
                  : null,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? AppColors.forest : AppColors.muted,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.muted,
        fontSize: 10,
        letterSpacing: 1.15,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _messageBox(String message) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.mint,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      style: const TextStyle(color: AppColors.deepForest, height: 1.35),
    ),
  );
}

class _BrandHero extends StatelessWidget {
  const _BrandHero({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        children: [
          const HatianMark(size: 48),
          const SizedBox(width: 13),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'hatian',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                  color: AppColors.forest,
                ),
              ),
              const Text(
                'A little more in sync.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const HatianMark(size: 48),
            const SizedBox(width: 14),
            Text(
              'hatian',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -1.5,
                color: AppColors.forest,
              ),
            ),
          ],
        ),
        const SizedBox(height: 54),
        Text(
          'Good things are\nbetter when shared.',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.06,
            letterSpacing: -1.5,
            color: AppColors.deepForest,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Keep the moments. Split the costs. Stay close.',
          style: TextStyle(fontSize: 16, height: 1.5, color: AppColors.muted),
        ),
        const SizedBox(height: 38),
        const _ShareIllustration(),
      ],
    );
  }
}

class _ShareIllustration extends StatelessWidget {
  const _ShareIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -64,
            child: Container(
              width: 190,
              height: 190,
              decoration: const BoxDecoration(
                color: Color(0x3DFFFFFF),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 38,
            top: 28,
            child: Transform.rotate(
              angle: -.07,
              child: Container(
                width: 174,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(19),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x182A5646),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_cafe_rounded,
                          color: AppColors.coral,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Coffee run',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    SizedBox(height: 15),
                    Text(
                      '₱ 480.00',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'shared by 4 friends',
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 28,
            bottom: 26,
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: AppColors.coral,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
          ),
          Positioned(
            left: 236,
            top: 32,
            child: Container(
              width: 11,
              height: 11,
              decoration: const BoxDecoration(
                color: AppColors.coral,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const Positioned(
            left: 27,
            top: 31,
            child: Text(
              'made for your people',
              style: TextStyle(
                color: AppColors.forest,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
