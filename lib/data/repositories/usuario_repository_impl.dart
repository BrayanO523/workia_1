import '../../domain/repositories/usuario_repository.dart';
import '../../models/usuario.dart';

/// Implementación en memoria del repositorio de usuarios.
///
/// Esta clase mantiene una lista de usuarios junto a sus
/// contraseñas en memoria.  Proporciona operaciones para agregar,
/// actualizar, inactivar y autenticar usuarios.  Un id único se
/// genera automáticamente al agregar un usuario nuevo.
class UsuarioRepositoryImpl implements UsuarioRepository {
  final List<_UsuarioConClave> _usuarios = [];

  /// Devuelve la lista completa de usuarios registrados.  Se
  /// devuelve una copia inmutable para prevenir modificaciones
  /// accidentales desde la capa de presentación.
  @override
  Future<List<Usuario>> obtenerUsuarios() async {
    return List.unmodifiable(_usuarios.map((u) => u.usuario));
  }

  /// Agrega un usuario junto con su contraseña.  Se genera un id
  /// basado en el tiempo para el usuario.  La contraseña se
  /// almacena en texto plano únicamente para fines de
  /// demostración; en un entorno real debería utilizarse un
  /// algoritmo de hashing seguro.
  @override
  Future<void> agregarUsuario(Usuario usuario, String password) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final nuevoUsuario = Usuario(
      id: id,
      nombre: usuario.nombre,
      email: usuario.email,
      activo: usuario.activo,
      idEmpresa: usuario.idEmpresa,
      telefono: usuario.telefono,
      perfilId: usuario.perfilId,
    );
    _usuarios.add(_UsuarioConClave(nuevoUsuario, password));
  }

  /// Actualiza los datos de un usuario existente preservando su
  /// contraseña actual.  Si no se encuentra al usuario no se
  /// realiza ninguna acción.
  @override
  Future<void> actualizarUsuario(Usuario usuario) async {
    final index = _usuarios.indexWhere((u) => u.usuario.id == usuario.id);
    if (index != -1) {
      final claveActual = _usuarios[index].password;
      _usuarios[index] = _UsuarioConClave(usuario, claveActual);
    }
  }

  /// Inactiva lógicamente un usuario estableciendo su propiedad
  /// [activo] a `false`.  La contraseña permanece sin cambios.
  @override
  Future<void> inactivarUsuario(String id) async {
    final index = _usuarios.indexWhere((u) => u.usuario.id == id);
    if (index != -1) {
      final existente = _usuarios[index];
      final usuarioInactivo = Usuario(
        id: existente.usuario.id,
        nombre: existente.usuario.nombre,
        email: existente.usuario.email,
        activo: false,
        idEmpresa: existente.usuario.idEmpresa,
        telefono: existente.usuario.telefono,
        perfilId: existente.usuario.perfilId,
      );
      _usuarios[index] = _UsuarioConClave(usuarioInactivo, existente.password);
    }
  }

  /// Autentica al usuario comparando correo y contraseña.  Si las
  /// credenciales coinciden devuelve el objeto [Usuario]; de lo
  /// contrario devuelve `null`.
  @override
  Future<Usuario?> login(String email, String password) async {
    try {
      final encontrado = _usuarios.firstWhere(
        (u) => u.usuario.email == email && u.password == password,
      );
      return encontrado.usuario;
    } catch (_) {
      return null;
    }
  }

  /// Devuelve `true` si existe un usuario con el correo
  /// proporcionado.  Se utiliza para validar la unicidad del
  /// correo en los formularios de registro.
  @override
  Future<bool> emailExistente(String email) async {
    return _usuarios.any((u) => u.usuario.email == email);
  }
}

/// Clase interna para asociar un [Usuario] con su contraseña.
class _UsuarioConClave {
  final Usuario usuario;
  final String password;
  _UsuarioConClave(this.usuario, this.password);
}