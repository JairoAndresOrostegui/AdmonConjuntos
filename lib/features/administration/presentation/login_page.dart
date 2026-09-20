import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 920;
          return Row(
            children: [
              if (desktop) const Expanded(flex: 11, child: _BrandPanel()),
              Expanded(
                flex: desktop ? 9 : 1,
                child: Container(
                  color: AppTheme.white,
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: desktop ? 64 : 24,
                          vertical: 32,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: _LoginForm(
                            formKey: _formKey,
                            email: _email,
                            password: _password,
                            busy: _busy,
                            obscure: _obscure,
                            error: _error,
                            onTogglePassword: () =>
                                setState(() => _obscure = !_obscure),
                            onSubmit: _signIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(
        () => _error = switch (error.code) {
          'invalid-credential' => 'Correo o contraseña incorrectos.',
          'user-disabled' =>
            'Esta cuenta está deshabilitada. Contacta al administrador.',
          'network-request-failed' =>
            'No hay conexión. Revisa tu red e inténtalo nuevamente.',
          'too-many-requests' =>
            'Demasiados intentos. Inténtalo nuevamente más tarde.',
          _ => 'No fue posible iniciar sesión (${error.code}).',
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryDark, AppTheme.primary, Color(0xFF1C5968)],
          stops: [0, .58, 1],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(top: -100, right: -80, child: _Glow(size: 330)),
          const Positioned(bottom: -150, left: -80, child: _Glow(size: 400)),
          Padding(
            padding: const EdgeInsets.all(64),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _BrandMark(light: true),
                const Spacer(),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 570),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tu comunidad, organizada en un solo lugar.',
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Administración clara, información segura y una mejor experiencia para residentes y equipos de trabajo.',
                        style: TextStyle(
                          color: AppTheme.whiteMuted,
                          fontSize: 17,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 36),
                      const Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _Benefit(
                            icon: Icons.shield_outlined,
                            label: 'Acceso seguro',
                          ),
                          _Benefit(
                            icon: Icons.apartment_rounded,
                            label: 'Multi-conjunto',
                          ),
                          _Benefit(
                            icon: Icons.insights_outlined,
                            label: 'Gestión centralizada',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Text(
                  'Administración residencial · Plataforma segura',
                  style: TextStyle(color: AppTheme.whiteMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.whiteFaint, width: 52),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.whiteFaint,
        border: Border.all(color: AppTheme.whiteLine),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppTheme.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.light = false});
  final bool light;

  @override
  Widget build(BuildContext context) {
    final foreground = light ? AppTheme.white : AppTheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: light ? AppTheme.whiteFaint : AppTheme.primarySoft,
            borderRadius: BorderRadius.circular(12),
            border: light ? Border.all(color: AppTheme.whiteLine) : null,
          ),
          child: Icon(Icons.domain_rounded, color: foreground, size: 24),
        ),
        const SizedBox(width: 12),
        Text(
          'AdmonConjuntos',
          style: TextStyle(
            color: foreground,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -.2,
          ),
        ),
      ],
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.formKey,
    required this.email,
    required this.password,
    required this.busy,
    required this.obscure,
    required this.error,
    required this.onTogglePassword,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController email;
  final TextEditingController password;
  final bool busy;
  final bool obscure;
  final String? error;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(alignment: Alignment.centerLeft, child: _BrandMark()),
            const SizedBox(height: 54),
            Text(
              'Bienvenido',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Ingresa con las credenciales asignadas por tu conjunto.',
            ),
            const SizedBox(height: 32),
            Text(
              'Correo electrónico',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'nombre@correo.com',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (value) => value == null || !value.contains('@')
                  ? 'Ingresa un correo válido'
                  : null,
            ),
            const SizedBox(height: 18),
            Text('Contraseña', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextFormField(
              controller: password,
              obscureText: obscure,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                hintText: 'Tu contraseña',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: obscure
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  onPressed: onTogglePassword,
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Ingresa tu contraseña'
                  : null,
              onFieldSubmitted: (_) => onSubmit(),
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFCCC7)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 20,
                      color: AppTheme.danger,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        error!,
                        style: const TextStyle(color: AppTheme.danger),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 26),
            FilledButton(
              onPressed: busy ? null : onSubmit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.white,
                        ),
                      )
                    : const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Ingresar a la plataforma'),
                            SizedBox(width: 10),
                            Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_rounded, size: 14, color: AppTheme.textMuted),
                SizedBox(width: 6),
                Text(
                  'Conexión protegida',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
