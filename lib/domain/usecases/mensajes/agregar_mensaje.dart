import '../../repositories/mensaje_ia_repository.dart';
import '../../../models/mensaje.dart';

/// Caso de uso para agregar un nuevo mensaje generado por IA.
class AgregarMensajeIA {
  final MensajeIARepository _repository;
  AgregarMensajeIA(this._repository);

  Future<void> call(MensajeIA mensaje) {
    return _repository.agregarMensaje(mensaje);
  }
}