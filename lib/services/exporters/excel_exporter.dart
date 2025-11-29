import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';
import '../../l10n/app_localizations.dart';

/// Genera un archivo Excel (.xlsx) con los datos de balance.
///
/// El Excel incluye múltiples hojas:
/// - Resumen: Totales con formato
/// - Ingresos: Tabla detallada de trabajos completados
/// - Gastos: Tabla detallada de gastos
class ExcelExporter {
  /// Genera el archivo Excel a partir de los datos proporcionados.
  ///
  /// [datos] debe contener:
  /// - resumen: Map con ingresos, gastos, balance
  /// - trabajos: `List<Trabajo>` de trabajos completados
  /// - gastos: `List<Gasto>`
  /// - periodo: Map con inicio y fin (DateTime)
  ///
  /// [nombreRango] es el nombre del rango seleccionado (ej: "Este Mes")
  /// [locale] es el locale actual para localizar el contenido
  ///
  /// Retorna el Excel como Uint8List
  Uint8List generar(
    Map<String, dynamic> datos,
    String nombreRango,
    Locale locale,
  ) {
    // Crear un contexto de localización mock para obtener las traducciones
    // Nota: En un escenario real, pasaríamos AppLocalizations directamente
    final l10n = lookupAppLocalizations(locale);
    final excel = Excel.createExcel();
    final formatoFecha = DateFormat('dd/MM/yyyy');
    final formatoMoneda = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    // Extraer datos
    final resumen = datos['resumen'] as Map<String, dynamic>;
    final trabajos = datos['trabajos'] as List<Trabajo>;
    final gastos = datos['gastos'] as List<Gasto>;
    final periodo = datos['periodo'] as Map<String, dynamic>;
    final fechaInicio = periodo['inicio'] as DateTime?;
    final fechaFin = periodo['fin'] as DateTime?;

    // Eliminar hoja por defecto
    excel.delete('Sheet1');

    // === HOJA DE RESUMEN ===
    final sheetResumen = excel[l10n.exportSummarySheet];

    // Título
    sheetResumen.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      l10n.exportBalanceReport,
    );
    sheetResumen.cell(CellIndex.indexByString('A1')).cellStyle = CellStyle(
      bold: true,
      fontSize: 16,
    );

    // Período
    sheetResumen.cell(CellIndex.indexByString('A2')).value = TextCellValue(
      '${l10n.exportPeriod}: $nombreRango',
    );
    if (fechaInicio != null && fechaFin != null) {
      sheetResumen.cell(CellIndex.indexByString('A3')).value = TextCellValue(
        '${formatoFecha.format(fechaInicio)} - ${formatoFecha.format(fechaFin)}',
      );
    }

    // Encabezados de tabla
    sheetResumen.cell(CellIndex.indexByString('A5')).value = TextCellValue(
      l10n.exportConcept,
    );
    sheetResumen.cell(CellIndex.indexByString('B5')).value = TextCellValue(
      l10n.exportAmount,
    );
    sheetResumen.cell(CellIndex.indexByString('A5')).cellStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#E0E0E0'),
    );
    sheetResumen.cell(CellIndex.indexByString('B5')).cellStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#E0E0E0'),
    );

    // Datos de resumen
    sheetResumen.cell(CellIndex.indexByString('A6')).value = TextCellValue(
      l10n.exportTotalIncome,
    );
    sheetResumen.cell(CellIndex.indexByString('B6')).value = TextCellValue(
      formatoMoneda.format(resumen['ingresos']),
    );
    sheetResumen.cell(CellIndex.indexByString('A6')).cellStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#E8F5E9'),
    );

    sheetResumen.cell(CellIndex.indexByString('A7')).value = TextCellValue(
      l10n.exportTotalExpenses,
    );
    sheetResumen.cell(CellIndex.indexByString('B7')).value = TextCellValue(
      formatoMoneda.format(resumen['gastos']),
    );
    sheetResumen.cell(CellIndex.indexByString('A7')).cellStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#FFEBEE'),
    );

    sheetResumen.cell(CellIndex.indexByString('A8')).value = TextCellValue(
      l10n.exportNetBalance,
    );
    sheetResumen.cell(CellIndex.indexByString('B8')).value = TextCellValue(
      formatoMoneda.format(resumen['balance']),
    );
    sheetResumen.cell(CellIndex.indexByString('A8')).cellStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#E3F2FD'),
    );
    sheetResumen.cell(CellIndex.indexByString('B8')).cellStyle = CellStyle(
      bold: true,
    );

    // === HOJA DE INGRESOS ===
    final sheetIngresos = excel[l10n.exportIncomeSheet];

    // Encabezados
    sheetIngresos.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      l10n.exportStartDate,
    );
    sheetIngresos.cell(CellIndex.indexByString('B1')).value = TextCellValue(
      l10n.exportEndDate,
    );
    sheetIngresos.cell(CellIndex.indexByString('C1')).value = TextCellValue(
      l10n.exportClient,
    );
    sheetIngresos.cell(CellIndex.indexByString('D1')).value = TextCellValue(
      l10n.exportJob,
    );
    sheetIngresos.cell(CellIndex.indexByString('E1')).value = TextCellValue(
      l10n.exportAmount,
    );

    for (var col in ['A1', 'B1', 'C1', 'D1', 'E1']) {
      sheetIngresos.cell(CellIndex.indexByString(col)).cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#E0E0E0'),
      );
    }

    // Datos de ingresos
    int rowIngresos = 2;
    for (final trabajo in trabajos) {
      sheetIngresos.cell(CellIndex.indexByString('A$rowIngresos')).value =
          TextCellValue(formatoFecha.format(trabajo.fechaInicio));
      sheetIngresos.cell(CellIndex.indexByString('B$rowIngresos')).value =
          TextCellValue(formatoFecha.format(trabajo.fechaFin));
      sheetIngresos.cell(CellIndex.indexByString('C$rowIngresos')).value =
          TextCellValue(trabajo.cliente.isEmpty ? 'N/A' : trabajo.cliente);
      sheetIngresos.cell(CellIndex.indexByString('D$rowIngresos')).value =
          TextCellValue(trabajo.titulo);
      sheetIngresos.cell(CellIndex.indexByString('E$rowIngresos')).value =
          TextCellValue(formatoMoneda.format(trabajo.costo));
      rowIngresos++;
    }

    if (trabajos.isEmpty) {
      sheetIngresos.cell(CellIndex.indexByString('A2')).value = TextCellValue(
        l10n.exportNoIncomeMessage,
      );
    }

    // === HOJA DE GASTOS ===
    final sheetGastos = excel[l10n.exportExpensesSheet];

    // Encabezados
    sheetGastos.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      l10n.exportDate,
    );
    sheetGastos.cell(CellIndex.indexByString('B1')).value = TextCellValue(
      l10n.exportDescription,
    );
    sheetGastos.cell(CellIndex.indexByString('C1')).value = TextCellValue(
      l10n.exportAmount,
    );

    for (var col in ['A1', 'B1', 'C1']) {
      sheetGastos.cell(CellIndex.indexByString(col)).cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#E0E0E0'),
      );
    }

    // Datos de gastos
    int rowGastos = 2;
    for (final gasto in gastos) {
      sheetGastos.cell(CellIndex.indexByString('A$rowGastos')).value =
          TextCellValue(formatoFecha.format(gasto.fechaGasto));
      sheetGastos.cell(CellIndex.indexByString('B$rowGastos')).value =
          TextCellValue(gasto.descripcion.isEmpty ? 'N/A' : gasto.descripcion);
      sheetGastos.cell(CellIndex.indexByString('C$rowGastos')).value =
          TextCellValue(formatoMoneda.format(gasto.monto));
      rowGastos++;
    }

    if (gastos.isEmpty) {
      sheetGastos.cell(CellIndex.indexByString('A2')).value = TextCellValue(
        l10n.exportNoExpensesMessage,
      );
    }

    // Guardar y retornar
    return Uint8List.fromList(excel.encode()!);
  }
}
