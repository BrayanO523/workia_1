import '../../repositories/actividad_repository.dart';
import '../../../models/actividad.dart';

/// Caso de uso para obtener actividades asociadas a un cliente y trabajo.
/// Permite ejecutar la operación definida en [ActividadRepository]
/// sin exponer directamente la implementación a las capas de
/// presentación.
class ObtenerActividadesPorCliente {
  final ActividadRepository _repo;
  ObtenerActividadesPorCliente(this._repo);

  /// Recupera todas las actividades para el cliente y trabajo
  /// proporcionados. Devuelve una lista ordenada.
  Future<List<Actividad>> call(
    String trabajoId,
    String clienteId,
    String empresaId,
  ) {
    return _repo.obtenerActividadesPorCliente(trabajoId, clienteId, empresaId);
  }
}
