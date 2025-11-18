import '../../repositories/actividad_repository.dart';
import '../../../models/actividad.dart';

/// Caso de uso para agregar una nueva actividad.  Encapsula la
/// lógica de persistencia y permite inyectar fácilmente el
/// repositorio en la capa de presentación.
class AgregarActividad {
  final ActividadRepository _repo;
  AgregarActividad(this._repo);

  /// Agrega la actividad proporcionada a la base de datos.  No
  /// devuelve valores; los errores se propagan al llamador.
  Future<void> call(Actividad actividad) {
    return _repo.agregarActividad(actividad);
  }
}