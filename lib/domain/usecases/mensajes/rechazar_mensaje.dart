import '../../repositories/mensaje_ia_repository.dart';

/// Caso de uso para rechazar un mensaje generado por IA.
class RechazarMensajeIA {
  final MensajeIARepository _repository;
  RechazarMensajeIA(this._repository);

  Future<void> call(String id, String rechazadoPor) {
    return _repository.rechazarMensaje(id, rechazadoPor);
  }
}