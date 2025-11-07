import '../../repositories/mensaje_ia_repository.dart';

/// Caso de uso para aprobar un mensaje generado por IA.
class AprobarMensajeIA {
  final MensajeIARepository _repository;
  AprobarMensajeIA(this._repository);

  Future<void> call(String id, String aprobadoPor) {
    return _repository.aprobarMensaje(id, aprobadoPor);
  }
}