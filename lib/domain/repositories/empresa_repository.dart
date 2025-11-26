import '../../models/empresa.dart';

/// Contrato para gestionar la información de la empresa.
abstract class EmpresaRepository {
  Future<Empresa?> obtenerEmpresa();
  Future<List<Empresa>> obtenerEmpresas();
  Future<String> agregarEmpresa(Empresa empresa);
  Future<void> actualizarEmpresa(Empresa empresa);
}
