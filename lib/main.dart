import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'data/demo_repository.dart';
import 'data/app_repository.dart';
import 'data/firebase_repository.dart';
import 'firebase_options.dart';
import 'models/domain_models.dart';
import 'screens/admin_screen.dart';
import 'screens/login_screen.dart';
import 'screens/role_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebaseIfSupported();
  runApp(JuninApp());
}

Future<void> _initializeFirebaseIfSupported() async {
  if (kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

class JuninApp extends StatefulWidget {
  JuninApp({super.key, AppRepository? repository, AuthService? authService})
    : repository = repository ?? FirebaseAppRepository(),
      authService = authService ?? FirebaseAuthService();

  factory JuninApp.demo({Key? key}) {
    final repository = DemoRepository.seeded();
    return JuninApp(
      key: key,
      repository: repository,
      authService: DemoAuthService(repository),
    );
  }

  final AppRepository repository;
  final AuthService authService;

  @override
  State<JuninApp> createState() => _JuninAppState();
}

class _JuninAppState extends State<JuninApp> {
  ResidentUser? currentUser;
  bool loading = true;
  String? startupError;

  AppRepository get repository => widget.repository;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Conjunto Residencial Junin II',
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      home: loading
          ? const _StartupScreen()
          : startupError != null
          ? _StartupErrorScreen(
              message: startupError!,
              onRetry: _restoreSession,
            )
          : currentUser == null
          ? LoginScreen(
              onLogin: _login,
              onResetPassword: widget.authService.sendPasswordReset,
            )
          : _homeFor(currentUser!),
    );
  }

  Widget _homeFor(ResidentUser user) {
    Future<void> logout() async {
      await widget.authService.signOut();
      if (mounted) setState(() => currentUser = null);
    }

    switch (user.role) {
      case UserRole.administrator:
        return AdminScreen(
          repository: repository,
          currentUser: user,
          onChanged: _refresh,
          onLogout: logout,
        );
      case UserRole.boardMember:
        return BoardScreen(
          repository: repository,
          currentUser: user,
          onLogout: logout,
        );
      case UserRole.resident:
        return ResidentScreen(
          repository: repository,
          currentUser: user,
          onLogout: logout,
        );
    }
  }

  void _refresh() {
    setState(() {
      if (currentUser != null) {
        currentUser = repository.userById(currentUser!.id);
      }
    });
  }

  Future<void> _restoreSession() async {
    setState(() {
      loading = true;
      startupError = null;
    });
    try {
      final uid = widget.authService.currentUserId;
      if (uid != null) {
        await repository.load();
        final profile = repository.userById(uid);
        if (profile == null || !profile.active) {
          await widget.authService.signOut();
          currentUser = null;
        } else {
          currentUser = profile;
        }
      }
    } catch (error) {
      startupError = 'No fue posible conectar con Firebase.\n$error';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _login(String email, String password) async {
    final uid = await widget.authService.signIn(email, password);
    try {
      await repository.load();
      final profile = repository.userById(uid);
      if (profile == null) {
        throw const AuthFailure('La cuenta no tiene un perfil habilitado.');
      }
      if (!profile.active) {
        throw const AuthFailure('Esta cuenta está inactiva.');
      }
      await repository.recordLogin();
      if (mounted) setState(() => currentUser = profile);
    } catch (_) {
      await widget.authService.signOut();
      rethrow;
    }
  }

  ThemeData _theme() {
    const primary = Color(0xFF164E57);
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: const Color(0xFFC99A3D),
      surface: const Color(0xFFFFFCF6),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF4F1EA),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF4F1EA),
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Conectando con Firebase…'),
        ],
      ),
    ),
  );
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
            ],
          ),
        ),
      ),
    ),
  );
}
