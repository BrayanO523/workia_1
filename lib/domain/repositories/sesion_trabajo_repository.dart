import 'package:workia/models/sesion_trabajo.dart';

abstract class SesionTrabajoRepository {
  Stream<List<SesionTrabajo>> getSesionesPorAsignacion(
    String trabajoAsignadoId,
  );
  String generateId();
  Future<void> iniciarSesion(
    String trabajoAsignadoId,
    String tecnicoId,
    String trabajoId, {
    String? sesionId,
  });
  Future<void> finalizarSesion(String sesionId, String trabajoAsignadoId);
  Future<SesionTrabajo?> obtenerSesionActiva(
    String trabajoAsignadoId,
    String tecnicoId,
  );
}
