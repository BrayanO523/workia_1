import '../../repositories/mensaje_ia_repository.dart';
import '../../../models/mensaje.dart';

/// Caso de uso para obtener todos los mensajes generados por IA.
class ObtenerMensajesIA {
  final MensajeIARepository _repository;
  ObtenerMensajesIA(this._repository);

  Future<List<MensajeIA>> call() {
    return _repository.obtenerMensajes();
  }
}