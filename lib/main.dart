import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

// Importamos vistas
import 'package:anubis_gpt_logo/views/auth/login_page.dart';
import 'package:anubis_gpt_logo/views/auth/register_page.dart';

// Importamos repositorios
import 'package:anubis_gpt_logo/domain/repositories/cliente_repository.dart';
import 'package:anubis_gpt_logo/domain/repositories/trabajo_repository.dart';
import 'package:anubis_gpt_logo/domain/repositories/gasto_repository.dart';
import 'package:anubis_gpt_logo/domain/repositories/empresa_repository.dart';
import 'package:anubis_gpt_logo/domain/repositories/mensaje_ia_repository.dart';
import 'package:anubis_gpt_logo/domain/repositories/problema_repository.dart';
import 'package:anubis_gpt_logo/domain/repositories/usuario_repository.dart';
// Importar repositorio de trabajos asignados
import 'package:anubis_gpt_logo/domain/repositories/trabajo_asignado_repository.dart';
// Importar repositorio de actividades
import 'package:anubis_gpt_logo/domain/repositories/actividad_repository.dart';

// Importamos implementaciones de repositorios
import 'package:anubis_gpt_logo/data/repositories/cliente_repository_firestore.dart';
import 'package:anubis_gpt_logo/data/repositories/trabajo_repository_firestore.dart';
import 'package:anubis_gpt_logo/data/repositories/gasto_repository_firestore.dart';
import 'package:anubis_gpt_logo/data/repositories/empresa_repository_firestore.dart';
import 'package:anubis_gpt_logo/data/repositories/mensaje_ia_repository_impl.dart';
import 'package:anubis_gpt_logo/data/repositories/problema_repository_firestore.dart';
import 'package:anubis_gpt_logo/data/repositories/usuario_repository_firestore.dart';
import 'package:anubis_gpt_logo/data/repositories/trabajo_asignado_repository_firestore.dart';
import 'package:anubis_gpt_logo/data/repositories/actividad_repository_firestore.dart';

// Importamos casos de uso y view models
import 'package:anubis_gpt_logo/domain/usecases/clientes/agregar_cliente.dart';
import 'package:anubis_gpt_logo/domain/usecases/clientes/actualizar_cliente.dart';
import 'package:anubis_gpt_logo/domain/usecases/clientes/inactivar_cliente.dart';
import 'package:anubis_gpt_logo/domain/usecases/clientes/buscar_clientes.dart';
import 'package:anubis_gpt_logo/domain/usecases/clientes/obtener_clientes.dart';

import 'package:anubis_gpt_logo/domain/usecases/trabajos/agregar_trabajo.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos/actualizar_trabajo.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos/cancelar_trabajo.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos/buscar_trabajos.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos/obtener_trabajos.dart';
// Casos de uso para trabajos asignados
import 'package:anubis_gpt_logo/domain/usecases/trabajos_asignados/obtener_trabajos_asignados.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos_asignados/agregar_trabajo_asignado.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos_asignados/actualizar_trabajo_asignado.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos_asignados/cancelar_trabajo_asignado.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos_asignados/buscar_trabajos_asignados.dart';
// Casos de uso para actividades
import 'package:anubis_gpt_logo/domain/usecases/actividades/obtener_actividades.dart';
import 'package:anubis_gpt_logo/domain/usecases/actividades/agregar_actividad.dart';

import 'package:anubis_gpt_logo/domain/usecases/gastos/agregar_gasto.dart';
import 'package:anubis_gpt_logo/domain/usecases/gastos/actualizar_gasto.dart';
import 'package:anubis_gpt_logo/domain/usecases/gastos/eliminar_gasto.dart';
import 'package:anubis_gpt_logo/domain/usecases/gastos/gastos_por_rango.dart';
import 'package:anubis_gpt_logo/domain/usecases/gastos/gastos_por_tipo.dart';
import 'package:anubis_gpt_logo/domain/usecases/gastos/obtener_gastos.dart';
import 'package:anubis_gpt_logo/domain/usecases/gastos/obtener_tipos_gasto.dart';

import 'package:anubis_gpt_logo/domain/usecases/empresa/actualizar_empresa.dart';
import 'package:anubis_gpt_logo/domain/usecases/empresa/obtener_empresa.dart';

import 'package:anubis_gpt_logo/domain/usecases/usuarios/agregar_usuario.dart';
import 'package:anubis_gpt_logo/domain/usecases/usuarios/actualizar_usuario.dart';
import 'package:anubis_gpt_logo/domain/usecases/usuarios/inactivar_usuario.dart';
import 'package:anubis_gpt_logo/domain/usecases/usuarios/obtener_usuarios.dart';
import 'package:anubis_gpt_logo/domain/usecases/usuarios/login_usuario.dart';
import 'package:anubis_gpt_logo/domain/usecases/usuarios/email_existente.dart';

import 'package:anubis_gpt_logo/domain/usecases/mensajes/agregar_mensaje.dart';
import 'package:anubis_gpt_logo/domain/usecases/mensajes/aprobar_mensaje.dart';
import 'package:anubis_gpt_logo/domain/usecases/mensajes/rechazar_mensaje.dart';
import 'package:anubis_gpt_logo/domain/usecases/mensajes/obtener_mensajes.dart';

import 'package:anubis_gpt_logo/domain/usecases/problemas/agregar_problema.dart';
import 'package:anubis_gpt_logo/domain/usecases/problemas/ignorar_problema.dart';
import 'package:anubis_gpt_logo/domain/usecases/problemas/resolver_problema.dart';
import 'package:anubis_gpt_logo/domain/usecases/problemas/obtener_problemas.dart';
import 'package:anubis_gpt_logo/domain/usecases/problemas/actualizar_problema.dart';
import 'package:anubis_gpt_logo/domain/usecases/trabajos_asignados/obtener_trabajos_asignados.dart';

import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/actividades_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/reportes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/empresa_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/mensajes_ia_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/providers/user_session_provider.dart';

/// Entry point for the STGF mobile application.
///
/// This app exposes a simple bottom‑navigation structure with
/// four primary sections: the dashboard (home), jobs, agenda and
/// a catch‑all “More” page.  Selecting the items in the bottom
/// navigation swaps out the main content area.  Additional
/// sections (expenses, balance, configuration, users and AI
/// messages) can be reached via the “More” page.
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Inicializamos Firebase para habilitar Firestore y Cloud Functions.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseFunctions.instanceFor(region: 'us-central1');
  runApp(const STGFApp());
}

/// Root widget for the application.

class STGFApp extends StatelessWidget {
  const STGFApp({super.key});

  /// Defines the custom Workia color scheme used throughout the
  /// application.  The primary and secondary colors are pulled from
  /// the Workia branding and used to seed the [ColorScheme].  This
  /// theme also customizes buttons, cards and other widgets to
  /// ensure a cohesive look and feel across the entire app.
  ThemeData _buildWorkiaTheme() {
    const workiaPrimary = Color(0xFF2D6CDF);
    const workiaSecondary = Color(0xFF7B61FF);
    const workiaError = Color(0xFFEF4444);
    const workiaSurface = Color(0xFFF7F9FC);
    final base = ThemeData.light(useMaterial3: true);
    final scheme = ColorScheme.fromSeed(
      seedColor: workiaPrimary,
      primary: workiaPrimary,
      secondary: workiaSecondary,
      error: workiaError,
      surface: workiaSurface,
      brightness: Brightness.light,
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
      // The card theme has been removed here to avoid API
      // incompatibilities between CardTheme and CardThemeData.  Cards
      // throughout the app apply their own styling individually.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: workiaPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: workiaPrimary,
          side: const BorderSide(color: workiaPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: workiaPrimary,
        minLeadingWidth: 24,
        contentPadding: EdgeInsets.symmetric(horizontal: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Configuración de GoRouter.  El enrutador gestiona la
    // navegación entre las pantallas principales (login, registro,
    // aplicación principal).  Al utilizar `extra` se pueden pasar
    // parámetros como el rol o el nombre de usuario a la pantalla
    // principal sin exponerlos en la URL.
    final GoRouter router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterPage(),
        ),
        // Ruta principal tras el login.  Recibe en `extra` un
        // mapa con `role`, `allowedPages` y `userName`.  Si no se
        // proporcionan estos datos se redirige al login.
        GoRoute(
          path: '/home',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            if (extra == null ||
                !extra.containsKey('role') ||
                !extra.containsKey('allowedPages') ||
                !extra.containsKey('userName') ||
                !extra.containsKey('userId') ||
                !extra.containsKey('empresaId')) {
              // Si faltan datos de sesión volver al login
              return const LoginPage();
            }
            return MainApp(
              role: extra['role'] as String,
              allowedPages: List<String>.from(extra['allowedPages'] as List),
              userName: extra['userName'] as String,
              userId: extra['userId'] as String,
              empresaId: extra['empresaId'] as String,
            );
          },
        ),
      ],
    );

    // Proveedores de dependencias.  Se inyectan repositorios,
    // casos de uso y viewmodels de forma jerárquica.  Cada
    // viewmodel se inicializa con sus casos de uso y carga los
    // datos iniciales inmediatamente.
    return MultiProvider(
      providers: [
        Provider<ClienteRepository>(
          create: (_) => ClienteRepositoryFirestore(),
        ),
        Provider<TrabajoRepository>(
          create: (_) => TrabajoRepositoryFirestore(),
        ),
        // Repositorio para trabajos asignados (órdenes de trabajo)
        Provider<TrabajoAsignadoRepository>(
          create: (_) => TrabajoAsignadoRepositoryFirestore(),
        ),
        Provider<GastoRepository>(create: (_) => GastoRepositoryFirestore()),
        Provider<EmpresaRepository>(
          create: (_) => EmpresaRepositoryFirestore(),
        ),
        Provider<MensajeIARepository>(create: (_) => MensajeIARepositoryImpl()),
        Provider<ProblemaRepository>(
          create: (_) => ProblemaRepositoryFirestore(),
        ),
        Provider<UsuarioRepository>(
          create: (_) => UsuarioRepositoryFirestore(),
        ),
        // Repositorio para actividades registradas.
        Provider<ActividadRepository>(
          create: (_) => ActividadRepositoryFirestore(),
        ),
        // ViewModels
        ChangeNotifierProvider<ClientesViewModel>(
          create: (context) => ClientesViewModel(
            ObtenerClientes(context.read<ClienteRepository>()),
            AgregarCliente(context.read<ClienteRepository>()),
            ActualizarCliente(context.read<ClienteRepository>()),
            InactivarCliente(context.read<ClienteRepository>()),
            BuscarClientes(context.read<ClienteRepository>()),
          )..cargarClientes(),
        ),
        ChangeNotifierProvider<TrabajosViewModel>(
          create: (context) => TrabajosViewModel(
            ObtenerTrabajos(context.read<TrabajoRepository>()),
            AgregarTrabajo(context.read<TrabajoRepository>()),
            ActualizarTrabajo(context.read<TrabajoRepository>()),
            CancelarTrabajo(context.read<TrabajoRepository>()),
            BuscarTrabajos(context.read<TrabajoRepository>()),
          )..cargarTrabajos(),
        ),
        // ViewModel para trabajos asignados.  Se carga la lista de
        // órdenes de trabajo inmediatamente al iniciar la aplicación.
        ChangeNotifierProvider<TrabajosAsignadosViewModel>(
          create: (context) => TrabajosAsignadosViewModel(
            ObtenerTrabajosAsignados(context.read<TrabajoAsignadoRepository>()),
            AgregarTrabajoAsignado(context.read<TrabajoAsignadoRepository>()),
            ActualizarTrabajoAsignado(
              context.read<TrabajoAsignadoRepository>(),
            ),
            CancelarTrabajoAsignado(context.read<TrabajoAsignadoRepository>()),
            BuscarTrabajosAsignados(context.read<TrabajoAsignadoRepository>()),
          )..cargarTrabajosAsignados(),
        ),
        ChangeNotifierProvider<GastosViewModel>(
          create: (context) =>
              GastosViewModel(
                  ObtenerGastos(context.read<GastoRepository>()),
                  AgregarGasto(context.read<GastoRepository>()),
                  ActualizarGasto(context.read<GastoRepository>()),
                  EliminarGasto(context.read<GastoRepository>()),
                  GastosPorTipo(context.read<GastoRepository>()),
                  GastosPorRango(context.read<GastoRepository>()),
                  // El último argumento debe pasarse como parámetro nombrado
                  obtenerTiposGasto: ObtenerTiposGasto(
                    context.read<GastoRepository>(),
                  ),
                )
                ..cargarGastos()
                ..cargarTipos(),
        ),
        ChangeNotifierProvider<EmpresaViewModel>(
          create: (context) => EmpresaViewModel(
            ObtenerEmpresa(context.read<EmpresaRepository>()),
            ActualizarEmpresa(context.read<EmpresaRepository>()),
          )..cargarEmpresa(),
        ),
        ChangeNotifierProvider<UsuariosViewModel>(
          create: (context) => UsuariosViewModel(
            ObtenerUsuarios(context.read<UsuarioRepository>()),
            AgregarUsuario(context.read<UsuarioRepository>()),
            ActualizarUsuario(context.read<UsuarioRepository>()),
            InactivarUsuario(context.read<UsuarioRepository>()),
            LoginUsuario(context.read<UsuarioRepository>()),
            EmailExistente(context.read<UsuarioRepository>()),
          )..cargarUsuarios(),
        ),
        ChangeNotifierProvider<MensajesIAViewModel>(
          create: (context) => MensajesIAViewModel(
            ObtenerMensajesIA(context.read<MensajeIARepository>()),
            AgregarMensajeIA(context.read<MensajeIARepository>()),
            AprobarMensajeIA(context.read<MensajeIARepository>()),
            RechazarMensajeIA(context.read<MensajeIARepository>()),
          )..cargarMensajes(),
        ),
        ChangeNotifierProvider<ProblemasViewModel>(
          create: (context) => ProblemasViewModel(
            ObtenerProblemas(context.read<ProblemaRepository>()),
            AgregarProblema(context.read<ProblemaRepository>()),
            IgnorarProblema(context.read<ProblemaRepository>()),
            ResolverProblema(context.read<ProblemaRepository>()),
            ActualizarProblema(context.read<ProblemaRepository>()),
          ),
        ),
        // ViewModel para actividades.  No se cargan actividades
        // inicialmente; se cargarán bajo demanda en las vistas de
        // actividades.
        ChangeNotifierProvider<ActividadesViewModel>(
          create: (context) => ActividadesViewModel(
            ObtenerActividades(context.read<ActividadRepository>()),
            AgregarActividad(context.read<ActividadRepository>()),
          ),
        ),

        // ViewModel para reportes financieros.  Para los ingresos se
        // utilizan las asignaciones de trabajos (trabajosAsignados), ya
        // que el estado y el precio final se almacenan allí.  Se pasa
        // null en lugar de ObtenerTrabajos para evitar calcular sobre
        // el catálogo de trabajos.  Los gastos se calculan igual.
        ChangeNotifierProvider<ReportesViewModel>(
          create: (context) => ReportesViewModel(
            obtenerTrabajos: null,
            obtenerGastos: ObtenerGastos(context.read<GastoRepository>()),
            obtenerTrabajosAsignados: ObtenerTrabajosAsignados(
              context.read<TrabajoAsignadoRepository>(),
            ),
          ),
        ),
        // Provider para la sesión del usuario (multi-tenancy)
        ChangeNotifierProvider<UserSessionProvider>(
          create: (_) => UserSessionProvider(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Workia',
        theme: _buildWorkiaTheme(),
        routerConfig: router,
      ),
    );
  }
}
