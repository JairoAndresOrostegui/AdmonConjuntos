import 'package:flutter/material.dart';

import '../data/app_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onLogin,
    required this.onResetPassword,
  });

  final Future<void> Function(String email, String password) onLogin;
  final Future<void> Function(String email) onResetPassword;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool obscurePassword = true;
  bool submitting = false;
  String? error;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF113E46), Color(0xFF28717B), Color(0xFFF2E7D0)],
            stops: [0, .5, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Expanded(child: _WelcomePanel()),
                          const SizedBox(width: 40),
                          SizedBox(width: 430, child: _loginCard()),
                        ],
                      )
                    : Column(
                        children: [
                          const _WelcomePanel(compact: true),
                          const SizedBox(height: 24),
                          _loginCard(),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Iniciar sesión',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Ingresa con una de las cuentas habilitadas para el demo.',
              ),
              const SizedBox(height: 24),
              TextFormField(
                key: const Key('login-email'),
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
                validator: _emailValidator,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('login-password'),
                controller: passwordController,
                obscureText: obscurePassword,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: obscurePassword
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    onPressed: () =>
                        setState(() => obscurePassword = !obscurePassword),
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Escribe la contraseña'
                    : null,
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('login-submit'),
                onPressed: submitting ? null : _submit,
                icon: const Icon(Icons.login_rounded),
                label: Text(submitting ? 'Validando…' : 'Ingresar'),
              ),
              const SizedBox(height: 18),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Accesos rápidos de prueba'),
                subtitle: const Text(
                  'Selecciona una cuenta para completar el formulario.',
                ),
                children: _demoCredentials
                    .map(
                      (account) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          child: Text(account.label.substring(0, 1)),
                        ),
                        title: Text(account.label),
                        subtitle: Text(account.email),
                        onTap: () {
                          emailController.text = account.email;
                          passwordController.text = account.password;
                          setState(() => error = null);
                        },
                      ),
                    )
                    .toList(),
              ),
              TextButton(
                onPressed: submitting ? null : _resetPassword,
                child: const Text('Olvidé mi contraseña'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _emailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Escribe el correo';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Escribe un correo válido';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      submitting = true;
      error = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    try {
      await widget.onLogin(
        emailController.text.trim(),
        passwordController.text,
      );
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No fue posible conectar con el servicio.');
      }
    }
    if (mounted) setState(() => submitting = false);
  }

  Future<void> _resetPassword() async {
    if (_emailValidator(emailController.text) != null) {
      setState(() => error = 'Escribe primero un correo válido.');
      return;
    }
    try {
      await widget.onResetPassword(emailController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Se envió el enlace para restablecer la contraseña.'),
          ),
        );
      }
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => error = failure.message);
    }
  }
}

class _DemoCredential {
  const _DemoCredential(this.label, this.email, this.password);

  final String label;
  final String email;
  final String password;
}

const _demoCredentials = [
  _DemoCredential('Administrador', 'admin@juninii.demo', 'Admin123*'),
  _DemoCredential('Miembro de junta 1', 'junta1@juninii.demo', 'Junta123*'),
  _DemoCredential('Miembro de junta 2', 'junta2@juninii.demo', 'Junta123*'),
  _DemoCredential(
    'Residente casa 1',
    'residente1@juninii.demo',
    'Residente123*',
  ),
  _DemoCredential(
    'Residente casa 2',
    'residente2@juninii.demo',
    'Residente123*',
  ),
];

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: Color(0xFFD9B65D),
            child: Icon(
              Icons.holiday_village_rounded,
              size: 34,
              color: Color(0xFF113E46),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Conjunto Residencial\nJunin II',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.05,
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 18),
            Text(
              'Administración de residentes, propiedades y estructura de la copropiedad en un solo lugar.',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white.withValues(alpha: .9),
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(99),
            ),
            child: const Text(
              'ENTORNO DE PRUEBAS · FIREBASE',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
