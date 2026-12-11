import 'package:flutter/material.dart';

import '../services/app_failure.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hatian_card.dart';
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
  bool _messageIsError = true;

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
      if (mounted) {
        setState(() {
          _message = error.message;
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      setState(() {
        _message = 'Enter your email above and we will send a reset link.';
        _messageIsError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.authService.sendPasswordReset(email);
      if (mounted) {
        setState(() {
          _message = 'Password reset link sent. Check your inbox.';
          _messageIsError = false;
        });
      }
    } on AppFailure catch (error) {
      if (mounted) {
        setState(() {
          _message = error.message;
          _messageIsError = true;
        });
      }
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
          final tall = constraints.maxHeight >= 680;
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
              if (tall)
                const _HeroHeader()
              else
                const _BrandHero(compact: true),
              SizedBox(height: tall ? 22 : 28),
              _buildFormCard(),
            ],
          );

          return ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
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
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: context.hc.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: context.hc.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C173C33),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: AutofillGroup(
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
                style: TextStyle(color: context.hc.muted, height: 1.45),
              ),
              const SizedBox(height: 22),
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
                  decoration: const InputDecoration(
                    hintText: 'e.g. Alex Rivera',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                  ),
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
                onChanged: (_) {
                  if (_isRegistering) setState(() {});
                },
                onFieldSubmitted: _isRegistering ? null : (_) => _submit(),
                decoration: InputDecoration(
                  hintText: _isRegistering
                      ? 'At least 8 characters'
                      : 'Your password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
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
                _PasswordStrength(password: _passwordController.text),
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
                    prefixIcon: Icon(Icons.lock_reset_rounded, size: 20),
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
                    ? SizedBox.square(
                  dimension: 21,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                )
                    : Text(_isRegistering ? 'Create account' : 'Sign in'),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 16,
                    color: context.hc.muted,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Your details stay yours. No bank connection needed.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.hc.muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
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
              color: selected
                  ? (Theme.of(context).brightness == Brightness.dark
                  ? AppColors.nightRaised
                  : Colors.white)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: selected
                  ? const [BoxShadow(color: Color(0x10173C33), blurRadius: 8)]
                  : null,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? context.hc.onMint : context.hc.muted,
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
      style: TextStyle(
        color: context.hc.muted,
        fontSize: 10,
        letterSpacing: 1.15,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _messageBox(String message) {
    final hc = context.hc;
    final color = _messageIsError ? hc.negative : hc.positive;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _messageIsError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Strength bar shown under the password field while creating an account.
class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final hc = context.hc;
    if (password.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Use 8 or more characters.',
          style: TextStyle(color: hc.muted, fontSize: 12),
        ),
      );
    }

    final hasMixedCase =
        RegExp(r'[a-z]').hasMatch(password) &&
            RegExp(r'[A-Z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);

    final int level;
    final String label;
    final Color color;
    if (password.length < 8) {
      level = 1;
      label = 'Too short';
      color = hc.negative;
    } else {
      level = 2 + (hasMixedCase ? 1 : 0) + (hasDigit ? 1 : 0);
      label = level == 2
          ? 'Okay. Add capitals and numbers to strengthen it.'
          : level == 3
          ? 'Good'
          : 'Strong';
      color = level == 2 ? hatianPendingColor(context) : hc.positive;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: i == 3 ? 0 : 4),
                    decoration: BoxDecoration(
                      color: i < level ? color : hc.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner shown above the form on tall phone screens.
class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    final hc = context.hc;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: hc.hero,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -52,
            child: Container(
              width: 150,
              height: 150,
              decoration: const BoxDecoration(
                color: Color(0x14FFFFFF),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  HatianMark(size: 42),
                  SizedBox(width: 12),
                  Text(
                    'hatian',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Split bills. Settle up.\nStay friends.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.6,
                ),
              ),
              const SizedBox(height: 16),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FeaturePill(
                    icon: Icons.groups_rounded,
                    label: 'Group expenses',
                  ),
                  _FeaturePill(
                    icon: Icons.swap_horiz_rounded,
                    label: 'Who owes whom',
                  ),
                  _FeaturePill(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'GCash & cash',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.lime),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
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
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Text(
                'A little more in sync.',
                style: TextStyle(color: context.hc.muted),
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
                color: Theme.of(context).colorScheme.primary,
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
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Keep the moments. Split the costs. Stay close.',
          style: TextStyle(fontSize: 16, height: 1.5, color: context.hc.muted),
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
        color: context.hc.mint,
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
                  color: context.hc.card,
                  borderRadius: BorderRadius.circular(19),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x182A5646),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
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
                    const SizedBox(height: 15),
                    const Text(
                      '₱ 480.00',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'shared by 4 friends',
                      style: TextStyle(color: context.hc.muted, fontSize: 11),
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
          Positioned(
            left: 27,
            top: 31,
            child: Text(
              'made for your people',
              style: TextStyle(
                color: context.hc.onMint,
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