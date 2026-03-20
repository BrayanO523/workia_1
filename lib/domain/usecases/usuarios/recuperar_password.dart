import '../../repositories/usuario_repository.dart';

/// Recurre al repositorio para enviar un correo de restablecimiento de contraseña.
class RecuperarPassword {
  final UsuarioRepository _repository;

  RecuperarPassword(this._repository);

  Future<void> call(String email, [String? languageCode]) async {
    final existe = await _repository.emailExistente(email);
    if (!existe) {
      throw 'user-not-found';
    }
    return _repository.recuperarPassword(email, languageCode);
  }
}
