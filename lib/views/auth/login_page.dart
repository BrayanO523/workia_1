import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'package:anubis_gpt_logo/views/agenda/agenda_page.dart';

import 'package:anubis_gpt_logo/views/clients/clients_page.dart';
import 'package:anubis_gpt_logo/views/expenses/expenses_page.dart';
import 'package:anubis_gpt_logo/views/reports/balance_page.dart';
import 'package:anubis_gpt_logo/views/settings/config_page.dart';
import 'package:anubis_gpt_logo/views/employees/users_page.dart';
import 'package:anubis_gpt_logo/views/ai/messages_page.dart';
import 'package:anubis_gpt_logo/views/jobs/mis_trabajos_page.dart';
import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';

import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:anubis_gpt_logo/presentation/providers/user_session_provider.dart';

/// A simple login page that demonstrates role‑based navigation.
///
/// Users enter an email and password.  Based on the text of the
/// email (containing 'admin', 'fin' or 'tec') a role is assigned.
/// After logging in the app navigates to [MainApp] and only shows
/// the pages permitted for that role.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscure = true;
  String? _error;

  // Referencia al ViewModel de usuarios.  Se obtendrá en
  // initState mediante Provider.  No se inicializa aquí porque
  // depende del contexto de Flutter.
  late UsuariosViewModel _usuariosVM;

  @override
  void initState() {
    super.initState();
    // Inicializamos el viewmodel de usuarios una vez que el widget
    // está montado y se pueden acceder a los providers.  Si no
    // existen usuarios, sembramos algunos ejemplos para fines de
    // demostración.  Utilizamos un callback post-frame para
    // asegurar que `context` está disponible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Obtener el viewmodel de usuarios para manejar la autenticación.
      _usuariosVM = context.read<UsuariosViewModel>();
      // Ya no sembramos usuarios de demostración aquí.  Todas las
      // cuentas deben registrarse mediante Firebase Auth a través de
      // la pantalla de registro.  La colección de usuarios en
      // Firestore se puebla cuando los administradores crean
      // usuarios desde el módulo de administración o cuando los
      // usuarios se registran manualmente.
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Maps each role to a list of permitted page keys.
  final Map<String, List<String>> roleScreens = {
    'PERF_ADMIN': [
      'agenda',
      'clientes',
      'mis_trabajos',
      'gastos',
      'balance',
      'usuarios',
      'configuracion',
      'ia', // permitir acceso a mensajes IA para administradores
    ],
    'PERF_FIN': ['gastos', 'balance', 'ia'],
    'PERF_TEC': ['agenda', 'mis_trabajos'],
  };

  void _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Por favor ingrese sus credenciales');
      return;
    }
    // Autenticamos utilizando el viewmodel. Esperamos el resultado y
    // verificamos que el widget siga montado antes de usar el contexto.
    final user = await _usuariosVM.login(email, password);
    if (!mounted) return;
    if (user == null) {
      setState(() => _error = 'Credenciales incorrectas');
      return;
    }
    final role = user.perfilId;
    final allowed = roleScreens[role] ?? [];
    final userName = user.nombre;
    // También incluimos el identificador de usuario y el identificador de
    // empresa asociados al usuario autenticado.  Estos valores se pasan
    // mediante `extra` para que la aplicación principal pueda
    // propagarlos a las páginas y así registrar los datos
    // correctamente en Firestore.
    final userId = user.id;
    final empresaId = user.idEmpresa;
    // Navegamos a la ruta /home usando go_router y pasamos
    // parámetros a través de `extra`.  Esto reemplaza la
    // navegación imperativa con Navigator.pushReplacement.
    context.go(
      '/home',
      extra: {
        'role': role,
        'allowedPages': allowed,
        'userName': userName,
        'userId': userId,
        'empresaId': empresaId,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Display the Workia logo above the login heading.  The
              // image asset is registered in pubspec.yaml under
              // assets/images/workia_logo.png.  Adjust the height
              // as needed to fit the design.
              Image.asset(
                'assets/images/workia_logo.png',
                width: MediaQuery.of(context).size.width * 0.6, // 60% del ancho
                fit: BoxFit.contain,
              ),

              // Image.asset(
              //  'assets/images/workia_logo.png',
              //   height: 10,
              //   fit: BoxFit.contain,
              //   ),
              const SizedBox(height: 24),
              Text(
                'Iniciar Sesión',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() => _obscure = !_obscure);
                    },
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 24),
              ElevatedButton(onPressed: _login, child: const Text('Entrar')),

              const SizedBox(height: 12),
              // Registration link
              TextButton(
                onPressed: () {
                  // Navegar a la página de registro utilizando go_router
                  context.go('/register');
                },
                child: const Text('¿No tienes cuenta? Regístrate'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Main application scaffold with dynamic navigation based on a
/// user’s role.  The [allowedPages] list determines which
/// sections appear in the bottom navigation bar and in the
/// overflow “Más” menu.  The [role] identifier can be used to
/// customize display (e.g. show avatar initials, etc.).
class MainApp extends StatefulWidget {
  const MainApp({
    super.key,
    required this.role,
    required this.allowedPages,
    required this.userName,
    required this.userId,
    required this.empresaId,
  });
  final String role;
  final List<String> allowedPages;
  final String userName;

  /// Identificador único del usuario autenticado.  Se utiliza para
  /// auditar las operaciones de creación y actualización en los
  /// repositorios.
  final String userId;

  /// Identificador de la empresa asociada al usuario.  Se asigna a
  /// los registros creados para filtrar datos por empresa.
  final String empresaId;
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _selectedIndex = 0;

  late List<String> _bottomNavPages;
  late List<String> _overflowPages;

  // Map the page key to its corresponding widget, label and icon.
  late final Map<String, Widget> _pageWidgets;

  final Map<String, IconData> _pageIcons = {
    'agenda': Icons.calendar_today,
    'clientes': Icons.group,
    'mis_trabajos': Icons.work,
    'gastos': Icons.receipt_long,
    'balance': Icons.bar_chart,
    'usuarios': Icons.people,
    'configuracion': Icons.settings,
    'ia': Icons.message,
  };

  final Map<String, String> _pageLabels = {
    'agenda': 'Agenda',
    'clientes': 'Clientes',
    'mis_trabajos': 'Mis trabajos',
    'gastos': 'Gastos',
    'balance': 'Balance',
    'usuarios': 'Usuarios',
    // Renombrar la opción de configuración para reflejar que
    // muestra los datos de la empresa.
    'configuracion': 'Datos Empresa',
    'ia': 'Mensajes IA',
  };

  @override
  void initState() {
    super.initState();

    // Inicializar la sesión del usuario en el Provider global
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserSessionProvider>().setSession(
        empresaId: widget.empresaId,
        userId: widget.userId,
        userName: widget.userName,
        userRole: widget.role,
      );
    });

    // Determine which pages go in the bottom nav and which go in
    // the overflow (Más) menu.  We limit the bottom nav to at
    // most three items; remaining pages go to overflow.
    final allowed = widget.allowedPages;
    if (allowed.length <= 3) {
      _bottomNavPages = List.from(allowed);
      _overflowPages = [];
    } else {
      _bottomNavPages = allowed.take(3).toList();
      _overflowPages = allowed.skip(3).toList();
    }
    // Build the page widgets with the current user's information.
    _pageWidgets = {
      'agenda': AgendaPage(
        userName: widget.userName,
        role: widget.role,
        userId: widget.userId,
        empresaId: widget.empresaId,
      ),
      'clientes': ClientsPage(
        userName: widget.userName,
        role: widget.role,
        userId: widget.userId,
        empresaId: widget.empresaId,
      ),
      'mis_trabajos': MisTrabajosPage(
        userName: widget.userName,
        role: widget.role,
      ),
      'gastos': ExpensesPage(userName: widget.userName, role: widget.role),
      'balance': BalancePage(userName: widget.userName, role: widget.role),
      'usuarios': UsersPage(userName: widget.userName, role: widget.role),
      'configuracion': ConfigPage(userName: widget.userName, role: widget.role),
      'ia': MessagesPage(userName: widget.userName, role: widget.role),
    };
  }

  @override
  Widget build(BuildContext context) {
    // Build list of widgets for bottom nav pages.
    final List<Widget> pageWidgets = _bottomNavPages
        .map((key) => _pageWidgets[key]!)
        .toList();
    // Add a placeholder for overflow if needed.
    if (_overflowPages.isNotEmpty) {
      pageWidgets.add(
        _MoreOverflowPage(
          overflowPages: _overflowPages,
          pageWidgets: _pageWidgets,
          pageIcons: _pageIcons,
          pageLabels: _pageLabels,
          userName: widget.userName,
          role: widget.role,
        ),
      );
    }

    return Scaffold(
      body: pageWidgets[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
        },
        type: BottomNavigationBarType.fixed,
        items: [
          for (final key in _bottomNavPages)
            BottomNavigationBarItem(
              icon: Icon(_pageIcons[key]),
              label: _pageLabels[key],
            ),
          if (_overflowPages.isNotEmpty)
            const BottomNavigationBarItem(
              icon: Icon(Icons.more_horiz),
              label: 'Más',
            ),
        ],
      ),
    );
  }
}

/// A page that lists additional pages not shown in the bottom nav.
class _MoreOverflowPage extends StatelessWidget {
  const _MoreOverflowPage({
    required this.overflowPages,
    required this.pageWidgets,
    required this.pageIcons,
    required this.pageLabels,
    required this.userName,
    required this.role,
  });
  final List<String> overflowPages;
  final Map<String, Widget> pageWidgets;
  final Map<String, IconData> pageIcons;
  final Map<String, String> pageLabels;
  final String userName;
  final String role;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Más'),
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      UserSettingsPage(userName: userName, role: role),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue,
                child: Text(
                  _initials(userName),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          for (final key in overflowPages)
            ListTile(
              leading: Icon(pageIcons[key]),
              title: Text(pageLabels[key] ?? key),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => pageWidgets[key]!));
              },
            ),
          // Se eliminó la opción de "Cerrar sesión" en esta sección
          // porque la funcionalidad de cerrar sesión está disponible
          // desde la página de configuración del usuario (UserSettingsPage).
        ],
      ),
    );
  }

  /// Helper to compute initials from a name.
  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
