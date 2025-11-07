import '../../domain/repositories/problema_repository.dart';
import '../../models/problem.dart';

/// Implementación en memoria del repositorio de problemas.
///
/// Los problemas se mantienen en una lista interna.  La capa de
/// presentación puede agregar nuevos problemas y marcar los
/// existentes como ignorados o resueltos mediante los índices.
class ProblemaRepositoryImpl implements ProblemaRepository {
  final List<Problema> _problemas = [];

  /// Devuelve una lista inmutable de problemas que aún no han sido
  /// ignorados ni resueltos.  Esto permite mostrar únicamente los
  /// pendientes en la interfaz de administrador.
  @override
  Future<List<Problema>> obtenerProblemasPendientes() async {
    return List.unmodifiable(
      _problemas.where((p) => !p.ignorado && !p.resuelto),
    );
  }

  /// Agrega un nuevo problema a la lista.  La posición en la lista
  /// se utiliza como índice para posteriores operaciones de
  /// ignorar o resolver.  Este método no comprueba duplicados.
  @override
  Future<void> agregarProblema(Problema problema) async {
    _problemas.add(problema);
  }

  /// Marca el problema en la posición [indice] como ignorado.  Si
  /// el índice no es válido no se realiza ninguna acción.  La
  /// indicación de ignorado no elimina el problema; simplemente
  /// cambia su estado para que no aparezca en la lista de
  /// pendientes.
  @override
  Future<void> ignorarProblema(int indice) async {
    if (indice >= 0 && indice < _problemas.length) {
      _problemas[indice].ignorado = true;
    }
  }

  /// Marca el problema en la posición [indice] como resuelto.  Un
  /// problema resuelto tampoco aparecerá en la lista de pendientes.
  @override
  Future<void> resolverProblema(int indice) async {
    if (indice >= 0 && indice < _problemas.length) {
      _problemas[indice].resuelto = true;
    }
  }
}