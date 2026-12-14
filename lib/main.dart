import 'package:flutter/material.dart';
import 'features/vault_auth/vault_auth_controller.dart';
import 'features/vault_auth/vault_home_screen.dart';
import 'features/calculator/calculator_screen.dart';
import 'features/onboarding/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RubixApp());
}

class RubixApp extends StatefulWidget {
  const RubixApp({Key? key}) : super(key: key);

  @override
  State<RubixApp> createState() => _RubixAppState();
}

class _RubixAppState extends State<RubixApp> with WidgetsBindingObserver {
  final VaultAuthController _authController = VaultAuthController();
  bool _hasPin = false;
  bool _isCheckingPin = true;
  bool _inVault = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkInitialPin();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused || state == AppLifecycleState.inactive) && !VaultAuthController.isExternalIntentActive) {
      // Auto-lock on background or pause, unless picking a file externally
      _authController.lockVault();
      if (_inVault) {
        setState(() => _inVault = false);
      }
    }
  }

  Future<void> _checkInitialPin() async {
    final hasPin = await _authController.hasPinConfigured();
    setState(() {
      _hasPin = hasPin;
      _isCheckingPin = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingPin) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Center(child: CircularProgressIndicator(color: Color(0xFFE53935))),
        ),
      );
    }

    return MaterialApp(
      title: 'Rubix',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.red,
        scaffoldBackgroundColor: Colors.black,
      ),
      home: !_hasPin
          ? OnboardingScreen(
              authController: _authController,
              onOnboardingComplete: () => setState(() => _hasPin = true),
            )
          : _inVault && _authController.isVaultOpen
              ? VaultHomeScreen(
                  authController: _authController,
                  onLock: () => setState(() => _inVault = false),
                )
              : CalculatorScreen(
                  authController: _authController,
                  onOpenVault: () => setState(() => _inVault = true),
                ),
    );
  }
}
