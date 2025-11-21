import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Página de registro que permite a los usuarios crear una cuenta nueva.
/// El formulario recoge el nombre completo, correo electrónico,
/// contraseña y rol.  Los datos se almacenan en el
/// controlador global de usuarios para persistirlos durante la sesión.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String _role = 'PERF_TEC';
  String? _error;
  bool _isLoading = false;

  late UsuariosViewModel _usuariosVM;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    // Capturar Navigator y ScaffoldMessenger antes de cualquier await para evitar
    // usar BuildContext después de un posible desmontaje.
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();
    final confirm = _confirmController.text.trim();
    // Verificar si el correo ya existe mediante el viewmodel.  Capturamos
    // excepciones para evitar que se quede cargando indefinidamente si
    // Firebase produce un error.
    bool exists;
    try {
      exists = await _usuariosVM.emailExistente(email);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message ?? 'Error al verificar el correo';
        _isLoading = false;
      });
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error inesperado al verificar el correo';
        _isLoading = false;
      });
      return;
    }
    if (!mounted) return;
    if (exists) {
      setState(() {
        _error = 'El correo ya está registrado';
        _isLoading = false;
      });
      return;
    }
    if (password != confirm) {
      setState(() {
        _error = 'Las contraseñas no coinciden';
        _isLoading = false;
      });
      return;
    }
    final newUser = Usuario(
      nombre: name,
      email: email,
      idEmpresa: '',
      perfilId: _role,
    );
    try {
      // Intentar registrar el usuario utilizando Firebase Auth y Firestore.
      await _usuariosVM.agregar(newUser, password);
      if (!mounted) return;
      setState(() => _isLoading = false);
      // Regresamos a la pantalla de login y mostramos un mensaje de éxito.
      // Al utilizar GoRouter es preferible usar context.go() en lugar de
      // Navigator.pop() para evitar aserciones relacionadas con el
      // estado bloqueado del Navigator【reply_user_followup】.  Esto garantiza una navegación
      // correcta dentro del sistema de rutas.
      context.go('/login');
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Cuenta creada con éxito')),
      );
    } on FirebaseAuthException catch (e) {
      // Si hay un error con Firebase (p.ej. contraseña débil, correo inválido)
      if (!mounted) return;
      setState(() {
        _error = e.message ?? 'Error al registrar el usuario';
        _isLoading = false;
      });
    } catch (e) {
      // Cualquier otro error se muestra de forma genérica.
      if (!mounted) return;
      setState(() {
        _error = 'Error inesperado: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Obtener el viewmodel desde Provider cuando se construye la vista
    _usuariosVM = context.watch<UsuariosViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            context.go('/login');
          },
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Crear cuenta',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (value) =>
                          value != null && value.isNotEmpty ? null : 'Requerido',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Correo',
                        prefixIcon: Icon(Icons.email),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) =>
                          value != null && value.contains('@') ? null : 'Correo inválido',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: Icon(Icons.lock),
                      ),
                      obscureText: true,
                      validator: (value) =>
                          value != null && value.length >= 3 ? null : 'Mínimo 3 caracteres',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmController,
                      decoration: const InputDecoration(
                        labelText: 'Confirmar Contraseña',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      obscureText: true,
                      validator: (value) =>
                          value != null && value.length >= 3 ? null : 'Mínimo 3 caracteres',
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _role,
                      decoration: const InputDecoration(
                        labelText: 'Perfil de usuario',
                        prefixIcon: Icon(Icons.badge),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'PERF_ADMIN',
                          child: Text('Administrador'),
                        ),
                        DropdownMenuItem(
                          value: 'PERF_FIN',
                          child: Text('Finanzas'),
                        ),
                        DropdownMenuItem(
                          value: 'PERF_TEC',
                          child: Text('Técnico'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _role = val);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_error != null)
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Registrar'),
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
}