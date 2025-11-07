import '../../repositories/problema_repository.dart';

/// Caso de uso para ignorar un problema existente.
class IgnorarProblema {
  final ProblemaRepository _repository;
  IgnorarProblema(this._repository);

  Future<void> call(int indice) {
    return _repository.ignorarProblema(indice);
  }
}