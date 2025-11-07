import '../../repositories/problema_repository.dart';
import '../../../models/problem.dart';

/// Caso de uso para obtener la lista de problemas pendientes.
class ObtenerProblemasPendientes {
  final ProblemaRepository _repository;
  ObtenerProblemasPendientes(this._repository);

  Future<List<Problema>> call() {
    return _repository.obtenerProblemasPendientes();
  }
}