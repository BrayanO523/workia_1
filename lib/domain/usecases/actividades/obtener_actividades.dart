import '../../repositories/actividad_repository.dart';
import '../../../models/actividad.dart';

/// Caso de uso para obtener actividades asociadas a un trabajo asignado.
/// Permite ejecutar la operación definida en [ActividadRepository]
/// sin exponer directamente la implementación a las capas de
/// presentación.
class ObtenerActividades {
  final ActividadRepository _repo;
  ObtenerActividades(this._repo);

  /// Recupera todas las actividades para el identificador
  /// proporcionado.  Devuelve una lista ordenada de más reciente a
  /// más antigua.
  Future<List<Actividad>> call(
    String trabajoAsignadoId,
    String empresaId,
  ) {
    return _repo.obtenerActividades(trabajoAsignadoId, empresaId);
  }
}
