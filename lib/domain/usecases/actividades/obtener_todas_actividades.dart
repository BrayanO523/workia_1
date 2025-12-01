import '../../repositories/actividad_repository.dart';
import '../../../models/actividad.dart';

/// Caso de uso para obtener todas las actividades de una empresa.
/// Permite calcular métricas globales (como horas registradas) sin
/// necesidad de iterar por cada trabajo asignado individualmente.
class ObtenerTodasActividades {
  final ActividadRepository _repo;
  ObtenerTodasActividades(this._repo);

  /// Recupera todas las actividades registradas para la empresa
  /// proporcionada.
  Future<List<Actividad>> call(String empresaId) {
    return _repo.obtenerTodasActividades(empresaId);
  }
}
