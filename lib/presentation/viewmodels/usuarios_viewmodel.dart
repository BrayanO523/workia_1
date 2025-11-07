import 'package:flutter/foundation.dart';

import '../../domain/usecases/usuarios/obtener_usuarios.dart';
import '../../domain/usecases/usuarios/agregar_usuario.dart';
import '../../domain/usecases/usuarios/actualizar_usuario.dart';
import '../../domain/usecases/usuarios/inactivar_usuario.dart';
import '../../domain/usecases/usuarios/login_usuario.dart';
import '../../domain/usecases/usuarios/email_existente.dart';
import '../../models/usuario.dart';

/// ViewModel para gestionar cuentas de usuarios y autenticación.
class UsuariosViewModel extends ChangeNotifier {
  final ObtenerUsuarios _obtenerUsuarios;
  final AgregarUsuario _agregarUsuario;
  final ActualizarUsuario _actualizarUsuario;
  final InactivarUsuario _inactivarUsuario;
  final LoginUsuario _loginUsuario;
  final EmailExistente _emailExistente;

  UsuariosViewModel(
    this._obtenerUsuarios,
    this._agregarUsuario,
    this._actualizarUsuario,
    this._inactivarUsuario,
    this._loginUsuario,
    this._emailExistente,
  );

  List<Usuario> _usuarios = [];
  bool _cargando = false;

  List<Usuario> get usuarios => _usuarios;
  bool get cargando => _cargando;

  Future<void> cargarUsuarios() async {
    _cargando = true;
    notifyListeners();
    _usuarios = await _obtenerUsuarios();
    _cargando = false;
    notifyListeners();
  }

  Future<void> agregar(Usuario usuario, String password) async {
    await _agregarUsuario(usuario, password);
    await cargarUsuarios();
  }

  Future<void> actualizar(Usuario usuario) async {
    await _actualizarUsuario(usuario);
    await cargarUsuarios();
  }

  Future<void> inactivar(String id) async {
    await _inactivarUsuario(id);
    await cargarUsuarios();
  }

  Future<Usuario?> login(String email, String password) {
    return _loginUsuario(email, password);
  }

  Future<bool> emailExistente(String email) {
    return _emailExistente(email);
  }
}