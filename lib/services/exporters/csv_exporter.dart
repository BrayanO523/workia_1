import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';
import '../../l10n/app_localizations.dart';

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
  /// [locale] es el locale actual para localizar el contenido
  String generar(
    Map<String, dynamic> datos,
    String nombreRango,
    Locale locale,
  ) {
    final l10n = lookupAppLocalizations(locale);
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
    buffer.writeln(l10n.exportBalanceReport);
    if (fechaInicio != null && fechaFin != null) {
      buffer.writeln(
        '${l10n.exportPeriod},$nombreRango (${formatoFecha.format(fechaInicio)} - ${formatoFecha.format(fechaFin)})',
      );
    } else {
      buffer.writeln('${l10n.exportPeriod},$nombreRango');
    }
    buffer.writeln(
      'Fecha de generación,${formatoFecha.format(DateTime.now())}',
    );
    buffer.writeln();

    // Resumen
    buffer.writeln(l10n.exportSummarySheet.toUpperCase());
    buffer.writeln('${l10n.exportConcept},${l10n.exportAmount}');
    buffer.writeln(
      '${l10n.exportTotalIncome},${formatoMoneda.format(resumen['ingresos'])}',
    );
    buffer.writeln(
      '${l10n.exportTotalExpenses},${formatoMoneda.format(resumen['gastos'])}',
    );
    buffer.writeln(
      '${l10n.exportNetBalance},${formatoMoneda.format(resumen['balance'])}',
    );
    buffer.writeln();

    // Detalle de Ingresos
    buffer.writeln('${l10n.exportIncomeSheet.toUpperCase()}');
    buffer.writeln(
      '${l10n.exportStartDate},${l10n.exportEndDate},${l10n.exportClient},${l10n.exportJob},${l10n.exportAmount}',
    );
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
      buffer.writeln(l10n.exportNoIncomeMessage);
    }
    buffer.writeln();

    // Detalle de Gastos
    buffer.writeln('${l10n.exportExpensesSheet.toUpperCase()}');
    buffer.writeln(
      '${l10n.exportDate},${l10n.exportDescription},${l10n.exportAmount}',
    );
    for (final gasto in gastos) {
      buffer.writeln(
        '${formatoFecha.format(gasto.fechaGasto)},'
        '"${_escapeCsv(gasto.descripcion.isEmpty ? 'N/A' : gasto.descripcion)}",'
        '${formatoMoneda.format(gasto.monto)}',
      );
    }
    if (gastos.isEmpty) {
      buffer.writeln(l10n.exportNoExpensesMessage);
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
