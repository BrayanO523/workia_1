import '../../repositories/empresa_repository.dart';
import '../../../models/empresa.dart';

/// Caso de uso para obtener la información de la empresa.
class ObtenerEmpresa {
  final EmpresaRepository _repository;
  ObtenerEmpresa(this._repository);

  Future<Empresa?> call() {
    return _repository.obtenerEmpresa();
  }
}