import '../../models/problem.dart';

/// Contrato para gestionar problemas reportados.
abstract class ProblemaRepository {
  /// Devuelve la lista de problemas que no han sido ni ignorados ni
  /// resueltos.  Se utiliza para mostrar únicamente los pendientes.
  Future<List<Problema>> obtenerProblemasPendientes();

  /// Agrega un nuevo problema al repositorio.
  Future<void> agregarProblema(Problema problema);
  /// Marca el problema en el índice [indice] como ignorado.  Si el
  /// índice no es válido no se realiza ninguna acción.
  Future<void> ignorarProblema(int indice);
  /// Marca el problema en el índice [indice] como resuelto.  Si el
  /// índice no es válido no se realiza ninguna acción.
  Future<void> resolverProblema(int indice);
}