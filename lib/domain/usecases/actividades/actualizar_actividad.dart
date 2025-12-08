import '../../repositories/actividad_repository.dart';
import '../../../models/actividad.dart';

class ActualizarActividad {
  final ActividadRepository _repository;

  ActualizarActividad(this._repository);

  Future<void> call(Actividad actividad) {
    return _repository.actualizarActividad(actividad);
  }
}
