import '../../repositories/actividad_repository.dart';

class EliminarActividad {
  final ActividadRepository _repository;

  EliminarActividad(this._repository);

  Future<void> call(String id, String actualizadoPor) {
    return _repository.eliminarActividad(id, actualizadoPor);
  }
}
