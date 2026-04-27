import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebaseIfSupported();
  runApp(const JuninApp());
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

enum UserRole { administrador, junta, usuario }

enum ResidentType { propietario, arrendatario, propietarioArrendatario }

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
        UserRole.administrador => 'Administrador',
        UserRole.junta => 'Junta',
        UserRole.usuario => 'Usuario',
      };
}

extension ResidentTypeLabel on ResidentType {
  String get label => switch (this) {
        ResidentType.propietario => 'Propietario',
        ResidentType.arrendatario => 'Arrendatario',
        ResidentType.propietarioArrendatario => 'Propietario y arrendatario',
      };
}

class PropertyData {
  const PropertyData({
    required this.torre,
    required this.apartamento,
    required this.parqueadero,
  });

  final String torre;
  final String apartamento;
  final String parqueadero;
}

class ResidentUser {
  const ResidentUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.property,
    required this.residentType,
    required this.role,
    required this.password,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final PropertyData property;
  final ResidentType residentType;
  final UserRole role;
  final String password;
}

class AppDatabase {
  AppDatabase()
      : availableRoles = const [
          UserRole.administrador,
          UserRole.junta,
          UserRole.usuario,
        ],
        _users = [
          const ResidentUser(
            id: 'USR-001',
            name: 'Diana Torres',
            email: 'admin@juninii.com',
            phone: '3001234567',
            property: PropertyData(
              torre: 'A',
              apartamento: '101',
              parqueadero: '12',
            ),
            residentType: ResidentType.propietario,
            role: UserRole.administrador,
            password: 'admin123',
          ),
          const ResidentUser(
            id: 'USR-002',
            name: 'Carlos Mantilla',
            email: 'junta@juninii.com',
            phone: '3019876543',
            property: PropertyData(
              torre: 'B',
              apartamento: '302',
              parqueadero: '27',
            ),
            residentType: ResidentType.propietarioArrendatario,
            role: UserRole.junta,
            password: 'junta123',
          ),
          const ResidentUser(
            id: 'USR-003',
            name: 'Laura Rueda',
            email: 'usuario@juninii.com',
            phone: '3204567890',
            property: PropertyData(
              torre: 'C',
              apartamento: '205',
              parqueadero: '08',
            ),
            residentType: ResidentType.arrendatario,
            role: UserRole.usuario,
            password: 'usuario123',
          ),
        ];

  final List<UserRole> availableRoles;
  final List<ResidentUser> _users;

  List<ResidentUser> get users => List.unmodifiable(_users);

  void createUser(ResidentUser user) => _users.add(user);

  void updateUser(ResidentUser user) {
    final index = _users.indexWhere((item) => item.id == user.id);
    if (index != -1) {
      _users[index] = user;
    }
  }

  void deleteUser(String id) => _users.removeWhere((user) => user.id == id);
}

class JuninApp extends StatefulWidget {
  const JuninApp({super.key});

  @override
  State<JuninApp> createState() => _JuninAppState();
}

class _JuninAppState extends State<JuninApp> {
  final AppDatabase _database = AppDatabase();
  ResidentUser? _currentUser;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Conjunto Residencial Junin II',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: _currentUser == null
          ? LoginScreen(
              users: _database.users,
              onLogin: _handleLogin,
            )
          : HomeRouter(
              currentUser: _currentUser!,
              allUsers: _database.users,
              availableRoles: _database.availableRoles,
              onLogout: _handleLogout,
              onCreateUser: _handleCreateUser,
              onUpdateUser: _handleUpdateUser,
              onDeleteUser: _handleDeleteUser,
            ),
    );
  }

  ThemeData _buildTheme() {
    const seed = Color(0xFF0E4A53);
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      primary: seed,
      secondary: const Color(0xFFE1B955),
      surface: const Color(0xFFF5F1E8),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF5F1E8),
      textTheme: Typography.blackCupertino.copyWith(
        headlineLarge: const TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.7,
        ),
        headlineMedium: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: const TextStyle(fontSize: 16, height: 1.4),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
    );
  }

  void _handleLogin(ResidentUser user) => setState(() => _currentUser = user);

  void _handleLogout() => setState(() => _currentUser = null);

  void _handleCreateUser(ResidentUser user) {
    setState(() => _database.createUser(user));
  }

  void _handleUpdateUser(ResidentUser user) {
    setState(() {
      _database.updateUser(user);
      if (_currentUser?.id == user.id) {
        _currentUser = user;
      }
    });
  }

  void _handleDeleteUser(String id) {
    setState(() {
      _database.deleteUser(id);
      if (_currentUser?.id == id) {
        _currentUser = null;
      }
    });
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.users,
    required this.onLogin,
  });

  final List<ResidentUser> users;
  final ValueChanged<ResidentUser> onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0E4A53),
              Color(0xFF296E78),
              Color(0xFFF5F1E8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: isWide
                    ? Row(
                        children: [
                          Expanded(child: _LoginHero(users: widget.users)),
                          const SizedBox(width: 28),
                          SizedBox(
                            width: 430,
                            child: _LoginCard(
                              formKey: _formKey,
                              emailController: _emailController,
                              passwordController: _passwordController,
                              errorMessage: _errorMessage,
                              onSubmit: _submit,
                            ),
                          ),
                        ],
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          _LoginHero(users: widget.users),
                          const SizedBox(height: 20),
                          _LoginCard(
                            formKey: _formKey,
                            emailController: _emailController,
                            passwordController: _passwordController,
                            errorMessage: _errorMessage,
                            onSubmit: _submit,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text.trim();

    ResidentUser? user;
    for (final item in widget.users) {
      if (item.email.toLowerCase() == email && item.password == password) {
        user = item;
        break;
      }
    }

    if (user == null) {
      setState(() {
        _errorMessage = 'Credenciales no validas. Usa una cuenta demo.';
      });
      return;
    }

    setState(() => _errorMessage = null);
    widget.onLogin(user);
  }
}

class _LoginHero extends StatelessWidget {
  const _LoginHero({required this.users});

  final List<ResidentUser> users;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'Portal residencial',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Conjunto Residencial Junin II',
            style: textTheme.headlineLarge?.copyWith(
              color: Colors.white,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Acceso inicial para administracion, junta y residentes. Esta version usa datos locales mientras definimos Firestore y reglas.',
            style: textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 30),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: users
                .map(
                  (user) => Container(
                    width: 220,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.role.label,
                          style: const TextStyle(
                            color: Color(0xFFEACB74),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          user.email,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.password,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.errorMessage,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final String? errorMessage;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Iniciar sesion',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: const Color(0xFF10363D),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Usa una cuenta demo segun el rol que quieras revisar.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: const Color(0xFF4B5F63),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Clave',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
                validator: _requiredValidator,
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 14),
                Text(
                  errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFFB42318),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onSubmit,
                  icon: const Icon(Icons.login_rounded),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Entrar'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Campo obligatorio';
    }
    return null;
  }
}

class HomeRouter extends StatelessWidget {
  const HomeRouter({
    super.key,
    required this.currentUser,
    required this.allUsers,
    required this.availableRoles,
    required this.onLogout,
    required this.onCreateUser,
    required this.onUpdateUser,
    required this.onDeleteUser,
  });

  final ResidentUser currentUser;
  final List<ResidentUser> allUsers;
  final List<UserRole> availableRoles;
  final VoidCallback onLogout;
  final ValueChanged<ResidentUser> onCreateUser;
  final ValueChanged<ResidentUser> onUpdateUser;
  final ValueChanged<String> onDeleteUser;

  @override
  Widget build(BuildContext context) {
    switch (currentUser.role) {
      case UserRole.administrador:
        return AdminShell(
          currentUser: currentUser,
          users: allUsers,
          availableRoles: availableRoles,
          onLogout: onLogout,
          onCreateUser: onCreateUser,
          onUpdateUser: onUpdateUser,
          onDeleteUser: onDeleteUser,
        );
      case UserRole.junta:
        return RolePlaceholderScreen(
          currentUser: currentUser,
          title: 'Panel de junta',
          message:
              'En construccion: pagina de junta para comunicaciones, actas y decisiones del consejo.',
          icon: Icons.groups_2_rounded,
          accentColor: const Color(0xFF8C5A2B),
          onLogout: onLogout,
        );
      case UserRole.usuario:
        return RolePlaceholderScreen(
          currentUser: currentUser,
          title: 'Portal de residente',
          message:
              'En construccion: pagina de usuario para cartera, PQRS, reservas y documentos.',
          icon: Icons.home_work_rounded,
          accentColor: const Color(0xFF36697A),
          onLogout: onLogout,
        );
    }
  }
}

class RolePlaceholderScreen extends StatelessWidget {
  const RolePlaceholderScreen({
    super.key,
    required this.currentUser,
    required this.title,
    required this.message,
    required this.icon,
    required this.accentColor,
    required this.onLogout,
  });

  final ResidentUser currentUser;
  final String title;
  final String message;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conjunto Residencial Junin II'),
        actions: [
          TextButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Salir'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: accentColor.withValues(alpha: 0.14),
                    child: Icon(icon, size: 42, color: accentColor),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Bienvenido, ${currentUser.name}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: accentColor,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.currentUser,
    required this.users,
    required this.availableRoles,
    required this.onLogout,
    required this.onCreateUser,
    required this.onUpdateUser,
    required this.onDeleteUser,
  });

  final ResidentUser currentUser;
  final List<ResidentUser> users;
  final List<UserRole> availableRoles;
  final VoidCallback onLogout;
  final ValueChanged<ResidentUser> onCreateUser;
  final ValueChanged<ResidentUser> onUpdateUser;
  final ValueChanged<String> onDeleteUser;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 980;
    final destinations = const [
      NavigationDestination(
        icon: Icon(Icons.grid_view_rounded),
        label: 'Inicio',
      ),
      NavigationDestination(
        icon: Icon(Icons.badge_rounded),
        label: 'Usuarios',
      ),
    ];

    final content = _selectedIndex == 0
        ? AdminOverview(currentUser: widget.currentUser, users: widget.users)
        : UsersCrudView(
            users: widget.users,
            availableRoles: widget.availableRoles,
            onCreateUser: widget.onCreateUser,
            onUpdateUser: widget.onUpdateUser,
            onDeleteUser: widget.onDeleteUser,
          );

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (isWide)
              Container(
                width: 108,
                margin: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF14363D),
                  borderRadius: BorderRadius.circular(34),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 22),
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0xFFE1B955),
                      child: Icon(
                        Icons.apartment_rounded,
                        color: Color(0xFF14363D),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: NavigationRail(
                        selectedIndex: _selectedIndex,
                        backgroundColor: Colors.transparent,
                        minWidth: 88,
                        labelType: NavigationRailLabelType.all,
                        unselectedIconTheme:
                            const IconThemeData(color: Colors.white70),
                        unselectedLabelTextStyle:
                            const TextStyle(color: Colors.white70),
                        selectedIconTheme:
                            const IconThemeData(color: Color(0xFF14363D)),
                        selectedLabelTextStyle: const TextStyle(
                          color: Color(0xFFEFD8A0),
                          fontWeight: FontWeight.w700,
                        ),
                        useIndicator: true,
                        indicatorColor: const Color(0xFFE1B955),
                        destinations: destinations
                            .map(
                              (item) => NavigationRailDestination(
                                icon: item.icon,
                                selectedIcon: item.icon,
                                label: Text(item.label),
                              ),
                            )
                            .toList(),
                        onDestinationSelected: (index) {
                          setState(() => _selectedIndex = index);
                        },
                      ),
                    ),
                    IconButton(
                      onPressed: widget.onLogout,
                      icon: const Icon(Icons.logout_rounded, color: Colors.white),
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Panel administrativo',
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Gestion inicial para Conjunto Residencial Junin II',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: const Color(0xFF5A6A6F)),
                              ),
                            ],
                          ),
                        ),
                        if (!isWide)
                          IconButton.filledTonal(
                            onPressed: widget.onLogout,
                            icon: const Icon(Icons.logout_rounded),
                          ),
                      ],
                    ),
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              destinations: destinations,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
            ),
    );
  }
}

class AdminOverview extends StatelessWidget {
  const AdminOverview({
    super.key,
    required this.currentUser,
    required this.users,
  });

  final ResidentUser currentUser;
  final List<ResidentUser> users;

  @override
  Widget build(BuildContext context) {
    final totalResidents = users.length;
    final owners = users
        .where((user) => user.residentType != ResidentType.arrendatario)
        .length;
    final tenants = users
        .where((user) => user.residentType != ResidentType.propietario)
        .length;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Wrap(
              spacing: 18,
              runSpacing: 18,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  width: 320,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E4A53),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sesion activa',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Colors.white70,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        currentUser.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        currentUser.email,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                _MetricCard(
                  title: 'Usuarios registrados',
                  value: '$totalResidents',
                  icon: Icons.groups_rounded,
                ),
                _MetricCard(
                  title: 'Propietarios',
                  value: '$owners',
                  icon: Icons.key_rounded,
                ),
                _MetricCard(
                  title: 'Arrendatarios',
                  value: '$tenants',
                  icon: Icons.assignment_ind_rounded,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Siguiente modulo',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  'El menu por iconos ya queda listo para crecer con cartera, PQRS, comunicaciones, asambleas y reservas. Por ahora iniciamos con el CRUD de usuarios.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF0E7D2),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF76521A)),
          const SizedBox(height: 16),
          Text(value, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(title, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class UsersCrudView extends StatelessWidget {
  const UsersCrudView({
    super.key,
    required this.users,
    required this.availableRoles,
    required this.onCreateUser,
    required this.onUpdateUser,
    required this.onDeleteUser,
  });

  final List<ResidentUser> users;
  final List<UserRole> availableRoles;
  final ValueChanged<ResidentUser> onCreateUser;
  final ValueChanged<ResidentUser> onUpdateUser;
  final ValueChanged<String> onDeleteUser;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CRUD de usuarios',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Base local para propietarios, arrendatarios, junta y administrador. Aun no se conecta a Firestore.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () async {
                    final newUser = await showDialog<ResidentUser>(
                      context: context,
                      builder: (dialogContext) => UserFormDialog(
                        availableRoles: availableRoles,
                      ),
                    );
                    if (newUser != null) {
                      onCreateUser(newUser);
                    }
                  },
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Nuevo usuario'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...users.map(
          (user) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 14,
                  spacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 520,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                user.name,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              _RoleChip(label: user.role.label),
                              _RoleChip(label: user.residentType.label),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${user.email}  |  ${user.phone}',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Propiedad: Torre ${user.property.torre}, apto ${user.property.apartamento}, parqueadero ${user.property.parqueadero}',
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(color: const Color(0xFF5D6A6D)),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final updatedUser = await showDialog<ResidentUser>(
                              context: context,
                              builder: (dialogContext) => UserFormDialog(
                                availableRoles: availableRoles,
                                initialUser: user,
                              ),
                            );
                            if (updatedUser != null) {
                              onUpdateUser(updatedUser);
                            }
                          },
                          icon: const Icon(Icons.edit_rounded),
                          label: const Text('Editar'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onDeleteUser(user.id),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Eliminar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF0E7D2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Color(0xFF694A14),
        ),
      ),
    );
  }
}

class UserFormDialog extends StatefulWidget {
  const UserFormDialog({
    super.key,
    required this.availableRoles,
    this.initialUser,
  });

  final List<UserRole> availableRoles;
  final ResidentUser? initialUser;

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _towerController;
  late final TextEditingController _apartmentController;
  late final TextEditingController _parkingController;
  late final TextEditingController _passwordController;
  late UserRole _selectedRole;
  late ResidentType _selectedResidentType;

  @override
  void initState() {
    super.initState();
    final user = widget.initialUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _towerController = TextEditingController(text: user?.property.torre ?? '');
    _apartmentController =
        TextEditingController(text: user?.property.apartamento ?? '');
    _parkingController =
        TextEditingController(text: user?.property.parqueadero ?? '');
    _passwordController = TextEditingController(text: user?.password ?? '');
    _selectedRole = user?.role ?? widget.availableRoles.last;
    _selectedResidentType = user?.residentType ?? ResidentType.propietario;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _towerController.dispose();
    _apartmentController.dispose();
    _parkingController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFF8F4EC),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      content: SizedBox(
        width: 620,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.initialUser == null ? 'Crear usuario' : 'Editar usuario',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Nombre completo'),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Correo'),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(labelText: 'Telefono'),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<UserRole>(
                  initialValue: _selectedRole,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: widget.availableRoles
                      .map(
                        (role) => DropdownMenuItem(
                          value: role,
                          child: Text(role.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedRole = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ResidentType>(
                  initialValue: _selectedResidentType,
                  decoration: const InputDecoration(
                    labelText: 'Condicion residencial',
                  ),
                  items: ResidentType.values
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(type.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedResidentType = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _towerController,
                        decoration: const InputDecoration(labelText: 'Torre'),
                        validator: _requiredValidator,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _apartmentController,
                        decoration:
                            const InputDecoration(labelText: 'Apartamento'),
                        validator: _requiredValidator,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _parkingController,
                        decoration:
                            const InputDecoration(labelText: 'Parqueadero'),
                        validator: _requiredValidator,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _passwordController,
                        decoration: const InputDecoration(labelText: 'Clave'),
                        validator: _requiredValidator,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.initialUser == null ? 'Crear' : 'Guardar'),
        ),
      ],
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Campo obligatorio';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pop(
      ResidentUser(
        id: widget.initialUser?.id ?? _generateId(),
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        property: PropertyData(
          torre: _towerController.text.trim(),
          apartamento: _apartmentController.text.trim(),
          parqueadero: _parkingController.text.trim(),
        ),
        residentType: _selectedResidentType,
        role: _selectedRole,
        password: _passwordController.text.trim(),
      ),
    );
  }

  String _generateId() {
    final milliseconds = DateTime.now().millisecondsSinceEpoch.toString();
    return 'USR-${milliseconds.substring(milliseconds.length - 6)}';
  }
}
