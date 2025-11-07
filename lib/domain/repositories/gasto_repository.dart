import '../../models/gasto.dart';
import '../../models/tipo_gasto.dart';

/// Contrato para gestionar gastos.
abstract class GastoRepository {
  Future<List<Gasto>> obtenerGastos();
  Future<void> agregarGasto(Gasto gasto);
  Future<void> actualizarGasto(Gasto gasto);
  Future<void> eliminarGasto(String id);
  Future<List<Gasto>> gastosPorTipo(String tipoId);
  Future<List<Gasto>> gastosPorRango(DateTime inicio, DateTime fin);

  /// Devuelve la lista de tipos de gasto disponibles.  Los tipos
  /// representan categorías como materiales, combustible, salarios,
  /// etc.  Esta información se utiliza para mostrar nombres
  /// descriptivos de los gastos y permitir al usuario elegir entre
  /// categorías al registrar un nuevo gasto.
  Future<List<TipoGasto>> obtenerTipos();
}