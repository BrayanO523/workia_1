import 'package:intl/intl.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';

/// Genera un archivo CSV con los datos de balance.
///
/// El CSV incluye:
/// - Encabezado con título y período
/// - Sección de resumen (ingresos, gastos, balance)
/// - Detalle de ingresos (trabajos completados)
/// - Detalle de gastos
class CsvExporter {
  /// Genera el contenido CSV a partir de los datos proporcionados.
  ///
  /// [datos] debe contener:
  /// - resumen: Map con ingresos, gastos, balance
  /// - trabajos: List<Trabajo> de trabajos completados
  /// - gastos: List<Gasto>
  /// - periodo: Map con inicio y fin (DateTime)
  ///
  /// [nombreRango] es el nombre del rango seleccionado (ej: "Este Mes")
  String generar(Map<String, dynamic> datos, String nombreRango) {
    final buffer = StringBuffer();
    final formatoFecha = DateFormat('dd/MM/yyyy');
    final formatoMoneda = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    // Extraer datos
    final resumen = datos['resumen'] as Map<String, dynamic>;
    final trabajos = datos['trabajos'] as List<Trabajo>;
    final gastos = datos['gastos'] as List<Gasto>;
    final periodo = datos['periodo'] as Map<String, dynamic>;
    final fechaInicio = periodo['inicio'] as DateTime?;
    final fechaFin = periodo['fin'] as DateTime?;

    // Encabezado
    buffer.writeln('Reporte de Balance');
    if (fechaInicio != null && fechaFin != null) {
      buffer.writeln(
        'Período,$nombreRango (${formatoFecha.format(fechaInicio)} - ${formatoFecha.format(fechaFin)})',
      );
    } else {
      buffer.writeln('Período,$nombreRango');
    }
    buffer.writeln(
      'Fecha de generación,${formatoFecha.format(DateTime.now())}',
    );
    buffer.writeln();

    // Resumen
    buffer.writeln('RESUMEN');
    buffer.writeln('Concepto,Monto');
    buffer.writeln(
      'Ingresos Totales,${formatoMoneda.format(resumen['ingresos'])}',
    );
    buffer.writeln('Gastos Totales,${formatoMoneda.format(resumen['gastos'])}');
    buffer.writeln('Balance Neto,${formatoMoneda.format(resumen['balance'])}');
    buffer.writeln();

    // Detalle de Ingresos
    buffer.writeln('DETALLE DE INGRESOS');
    buffer.writeln('Fecha Inicio,Fecha Fin,Cliente,Trabajo,Monto');
    for (final trabajo in trabajos) {
      buffer.writeln(
        '${formatoFecha.format(trabajo.fechaInicio)},'
        '${formatoFecha.format(trabajo.fechaFin)},'
        '"${_escapeCsv(trabajo.cliente)}",'
        '"${_escapeCsv(trabajo.titulo)}",'
        '${formatoMoneda.format(trabajo.costo)}',
      );
    }
    if (trabajos.isEmpty) {
      buffer.writeln('Sin ingresos en este período');
    }
    buffer.writeln();

    // Detalle de Gastos
    buffer.writeln('DETALLE DE GASTOS');
    buffer.writeln('Fecha,Monto');
    for (final gasto in gastos) {
      buffer.writeln(
        '${formatoFecha.format(gasto.fechaGasto)},'
        '${formatoMoneda.format(gasto.monto)}',
      );
    }
    if (gastos.isEmpty) {
      buffer.writeln('Sin gastos en este período');
    }

    return buffer.toString();
  }

  /// Escapa caracteres especiales para CSV
  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return value.replaceAll('"', '""');
    }
    return value;
  }
}
