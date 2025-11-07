import 'package:flutter/foundation.dart';

import '../../domain/usecases/trabajos/obtener_trabajos.dart';
import '../../domain/usecases/gastos/obtener_gastos.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';

/// ViewModel para calcular reportes financieros (ingresos, gastos y balance).
///
/// Esta clase utiliza los casos de uso [ObtenerTrabajos] y
/// [ObtenerGastos] para recuperar los datos de trabajos y gastos.  A
/// partir de estos datos se calculan los totales de ingresos
/// (basados en los trabajos completados), los gastos y el balance neto
/// para un rango de fechas determinado.  Los resultados se exponen
/// mediante getters reactivos que notifican a los oyentes cuando
/// cambian.
class ReportesViewModel extends ChangeNotifier {
  final ObtenerTrabajos _obtenerTrabajos;
  final ObtenerGastos _obtenerGastos;

  ReportesViewModel(this._obtenerTrabajos, this._obtenerGastos);

  double _ingresos = 0.0;
  double _gastos = 0.0;
  double _balance = 0.0;
  bool _cargando = false;

  double get ingresos => _ingresos;
  double get gastos => _gastos;
  double get balance => _balance;
  bool get cargando => _cargando;

  /// Calcula los ingresos, gastos y balance para el rango
  /// comprendido entre [inicio] y [fin] (incluyendo ambas fechas).  Un
  /// trabajo aporta su campo [Trabajo.costo] a los ingresos si su
  /// estado es 'Completo' y si sus fechas de inicio y fin se solapan
  /// con el rango dado.  Los gastos se suman según su fecha de
  /// registro.  Tras el cálculo se notifican los cambios.
  Future<void> calcular(DateTime inicio, DateTime fin) async {
    _cargando = true;
    notifyListeners();
    final List<Trabajo> trabajos = await _obtenerTrabajos();
    final List<Gasto> gastosList = await _obtenerGastos();
    double totalIngresos = 0.0;
    for (final t in trabajos) {
      final estado = t.estado.toLowerCase();
      final empiezaAntesDelFin = !t.fechaInicio.isAfter(fin);
      final terminaDespuesDelInicio = !t.fechaFin.isBefore(inicio);
      if (estado == 'completo' && empiezaAntesDelFin && terminaDespuesDelInicio) {
        totalIngresos += t.costo;
      }
    }
    double totalGastos = 0.0;
    for (final g in gastosList) {
      final dentro = !g.fechaGasto.isBefore(inicio) && !g.fechaGasto.isAfter(fin);
      if (dentro) {
        totalGastos += g.monto;
      }
    }
    _ingresos = totalIngresos;
    _gastos = totalGastos;
    _balance = totalIngresos - totalGastos;
    _cargando = false;
    notifyListeners();
  }
}