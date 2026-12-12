part of '../main.dart';

// ============================================================
// APP ROOT
// ============================================================
class PennyWiseApp extends StatelessWidget {
  const PennyWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'PennyWise',
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: appState.darkMode ? ThemeMode.dark : ThemeMode.light,
          themeAnimationDuration: WidgetsBinding.instance.platformDispatcher
                  .accessibilityFeatures.disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          themeAnimationCurve: Curves.easeInOut,
          home: const SplashScreen(),
        );
      },
    );
  }
}

// ============================================================
// 0. SPLASH SCREEN
// ============================================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600))
    ..forward();
  Timer? _timer;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2000), _go);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldReduceMotion = reduceMotion(context);
    if (shouldReduceMotion && !_reduceMotion) {
      _reduceMotion = true;
      _c.value = 1;
      _timer?.cancel();
      _timer = Timer(Duration.zero, _go);
    } else if (!shouldReduceMotion) {
      _reduceMotion = false;
    }
  }

  void _go() {
    if (!mounted) return;
    // Restore the signed-in route only when "Remember me" was enabled.
    final next = appState.loggedIn ? const MainShell() : const WelcomeScreen();
    Navigator.pushReplacement(context, fadeRoute(next));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
              child: const Hero(tag: 'pw-logo', child: PennyLogo(size: 110)),
            ),
            const SizedBox(height: 24),
            FadeTransition(
              opacity: CurvedAnimation(
                  parent: _c,
                  curve: const Interval(0.45, 1, curve: Curves.easeOut)),
              child: Column(
                children: [
                  Text(
                    'PennyWise',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: accentColor(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Every peso counts.',
                      style: TextStyle(color: mutedColor(context))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 1. LOGIN SCREEN
// ============================================================
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openLogin(BuildContext context, {required bool createAccount}) {
    Navigator.of(context).push(
      fadeRoute(LoginScreen(createAccount: createAccount)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const PennyLogo(size: 96),
                        const SizedBox(height: 20),
                        Text(
                          'PennyWise',
                          style: TextStyle(
                            color: accentColor(context),
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Personal Expenses Tracker',
                          style: TextStyle(color: mutedColor(context)),
                        ),
                        const SizedBox(height: 42),
                        const Text(
                          'Your money, your device.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Track expenses, set spending limits, and know '
                          'where each peso goes.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: mutedColor(context)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _openLogin(context, createAccount: false),
                  child: const Text('Log in'),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => _openLogin(context, createAccount: true),
                child: const Text("Don't have an account? Sign up"),
              ),
              const SizedBox(height: 4),
              Text(
                'Accounts and transactions are stored only on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor(context), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  final bool createAccount;

  const LoginScreen({super.key, this.createAccount = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shake = GlobalKey<ShakeWidgetState>();
  late final TextEditingController _name = TextEditingController(
    text: appState.hasUnassignedTransactions ? appState.userName : '',
  );
  late final TextEditingController _email =
      TextEditingController(text: appState.email);
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _hidden = true;
  late bool _creatingAccount;
  late bool _remember = appState.remember;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _creatingAccount = widget.createAccount;
  }

  void _toggleAccountMode(bool creatingAccount) {
    setState(() {
      _creatingAccount = creatingAccount;
      _password.clear();
      _confirmPassword.clear();
      _formKey.currentState?.reset();
    });
  }

  void _backToWelcome() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(fadeRoute(const WelcomeScreen()));
    }
  }

  Widget _passwordRequirementRow(PasswordRequirement requirement) {
    final color =
        requirement.met ? kGreen : Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            requirement.met ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: color,
            semanticLabel: requirement.met ? 'Requirement met' : 'Not met',
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              requirement.label,
              style: TextStyle(color: color, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      _shake.currentState?.shake();
      return;
    }
    setState(() => _loading = true);
    String? error;
    try {
      if (_creatingAccount) {
        error = await appState.createLocalAccount(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          remember: _remember,
        );
      } else {
        error = await appState.signIn(
          email: _email.text,
          password: _password.text,
          remember: _remember,
        );
      }
    } on DatabaseException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local account storage',
      ));
      error = 'Could not save your local account. Please try again.';
    } on PlatformException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local account storage',
      ));
      error = 'Device storage is unavailable. Please try again.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }

    if (!mounted) return;
    if (error != null) {
      _shake.currentState?.shake();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      fadeRoute(const MainShell()),
      (route) => false,
    );
  }

  Future<void> _showPasswordRecoveryInfo() => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Local account recovery'),
          content: const Text(
            'Accounts are stored only on this device, so there is no email '
            'password reset. If you forget your password, this account cannot '
            'be recovered. Clearing app data or uninstalling the app removes '
            'its local accounts and transactions.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );

  Widget _step(int i, Widget child) =>
      FadeSlideIn(delay: Duration(milliseconds: 35 * i), child: child);

  @override
  Widget build(BuildContext context) {
    final requirements = passwordRequirements(_password.text);
    final hasPassword = _password.text.isNotEmpty;
    final hasConfirmation = _confirmPassword.text.isNotEmpty;
    final passwordsMatch =
        hasConfirmation && _confirmPassword.text == _password.text;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Back to welcome',
          onPressed: _backToWelcome,
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(25, 10, 25, 25),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: ShakeWidget(
                  key: _shake,
                  child: Column(
                    children: [
                      const Hero(tag: 'pw-logo', child: PennyLogo(size: 90)),
                      const SizedBox(height: 16),
                      _step(
                        0,
                        Column(
                          children: [
                            Text(
                              _creatingAccount ? 'Create account' : 'Log in',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: accentColor(context),
                              ),
                            ),
                            Text('PennyWise',
                                style: TextStyle(color: mutedColor(context))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const SizedBox(height: 12),
                      if (_creatingAccount)
                        _step(
                          3,
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Name',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (_creatingAccount &&
                                  (value ?? '').trim().isEmpty) {
                                return 'Please enter your name.';
                              }
                              return null;
                            },
                          ),
                        ),
                      if (_creatingAccount) const SizedBox(height: 15),
                      _step(
                        4,
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final value = (v ?? '').trim();
                            if (value.isEmpty) {
                              return 'Please enter your email.';
                            }
                            final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(value);
                            return ok ? null : 'Enter a valid email address.';
                          },
                        ),
                      ),
                      const SizedBox(height: 15),
                      _step(
                        5,
                        TextFormField(
                          controller: _password,
                          obscureText: _hidden,
                          textInputAction: _creatingAccount
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (!_creatingAccount) _submit();
                          },
                          onChanged: (_) {
                            if (_creatingAccount) setState(() {});
                          },
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip:
                                  _hidden ? 'Show password' : 'Hide password',
                              icon: AnimatedSwitcher(
                                duration: motionDuration(
                                  context,
                                  const Duration(milliseconds: 150),
                                ),
                                transitionBuilder: (c, a) =>
                                    ScaleTransition(scale: a, child: c),
                                child: Icon(
                                  _hidden
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  key: ValueKey(_hidden),
                                ),
                              ),
                              onPressed: () =>
                                  setState(() => _hidden = !_hidden),
                            ),
                          ),
                          validator: (v) {
                            final value = v ?? '';
                            if (value.isEmpty) {
                              return 'Please enter your password.';
                            }
                            if (_creatingAccount &&
                                !isValidAccountPassword(value)) {
                              return 'Meet all password requirements above.';
                            }
                            if (value.length < 8) {
                              return 'Use at least 8 characters.';
                            }
                            return null;
                          },
                        ),
                      ),
                      if (_creatingAccount && hasPassword)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 16,
                            top: 8,
                            bottom: 4,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: requirements
                                .map(_passwordRequirementRow)
                                .toList(),
                          ),
                        ),
                      if (_creatingAccount) const SizedBox(height: 15),
                      if (_creatingAccount)
                        _step(
                          7,
                          TextFormField(
                            controller: _confirmPassword,
                            obscureText: _hidden,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Confirm password',
                              prefixIcon: Icon(Icons.lock_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if ((value ?? '').isEmpty) {
                                return 'Please confirm your password.';
                              }
                              if (value != _password.text) {
                                return 'Passwords do not match.';
                              }
                              return null;
                            },
                          ),
                        ),
                      if (_creatingAccount && hasConfirmation)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 16,
                            top: 8,
                            bottom: 4,
                          ),
                          child: _passwordRequirementRow(
                            PasswordRequirement(
                                'Passwords match', passwordsMatch),
                          ),
                        ),
                      const SizedBox(height: 6),
                      if (!_creatingAccount)
                        _step(
                          7,
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Checkbox(
                                      value: _remember,
                                      onChanged: (value) => setState(
                                        () => _remember = value ?? false,
                                      ),
                                    ),
                                    const Flexible(
                                      child: Text('Remember me'),
                                    ),
                                  ],
                                ),
                                TextButton(
                                  onPressed: _showPasswordRecoveryInfo,
                                  child: const Text('Forgot password?'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_creatingAccount)
                        _step(
                          7,
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _remember,
                            onChanged: (value) =>
                                setState(() => _remember = value ?? false),
                            title: const Text('Remember me'),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                        ),
                      if (_creatingAccount &&
                          appState.hasUnassignedTransactions)
                        _step(
                          8,
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0x1F6C4CF1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Existing transactions on this device will be '
                              'kept and attached to your first local account.',
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      _step(
                        9,
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: kPurple,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _loading ? null : _submit,
                            child: AnimatedSwitcher(
                              duration: motionDuration(
                                context,
                                const Duration(milliseconds: 150),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      key: ValueKey('spin'),
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _creatingAccount
                                          ? 'CREATE ACCOUNT'
                                          : 'LOG IN',
                                      key: ValueKey(_creatingAccount),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _creatingAccount
                                ? 'Already have an account?'
                                : "Don't have an account?",
                          ),
                          TextButton(
                            onPressed: _loading
                                ? null
                                : () => _toggleAccountMode(!_creatingAccount),
                            child: Text(
                              _creatingAccount ? 'Log in' : 'Sign up',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _step(
                        10,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                'Stored only on this device. No cloud sync.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: mutedColor(context),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      _step(
                        11,
                        Column(
                          children: [
                            Text(
                              _creatingAccount
                                  ? 'Use a password you can remember. Local accounts cannot be recovered by email.'
                                  : 'Your local transactions are available after you log in.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: mutedColor(context), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
