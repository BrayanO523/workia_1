import '../../repositories/problema_repository.dart';

/// Caso de uso para marcar un problema como resuelto.
class ResolverProblema {
  final ProblemaRepository _repository;
  ResolverProblema(this._repository);

  Future<void> call(int indice) {
    return _repository.resolverProblema(indice);
  }
}