import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';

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
  ///
  /// Retorna el Excel como Uint8List
  Uint8List generar(Map<String, dynamic> datos, String nombreRango) {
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
    final sheetResumen = excel['Resumen'];

    // Título
    sheetResumen.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'Reporte de Balance',
    );
    sheetResumen.cell(CellIndex.indexByString('A1')).cellStyle = CellStyle(
      bold: true,
      fontSize: 16,
    );

    // Período
    sheetResumen.cell(CellIndex.indexByString('A2')).value = TextCellValue(
      'Período: $nombreRango',
    );
    if (fechaInicio != null && fechaFin != null) {
      sheetResumen.cell(CellIndex.indexByString('A3')).value = TextCellValue(
        '${formatoFecha.format(fechaInicio)} - ${formatoFecha.format(fechaFin)}',
      );
    }

    // Encabezados de tabla
    sheetResumen.cell(CellIndex.indexByString('A5')).value = TextCellValue(
      'Concepto',
    );
    sheetResumen.cell(CellIndex.indexByString('B5')).value = TextCellValue(
      'Monto',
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
      'Ingresos Totales',
    );
    sheetResumen.cell(CellIndex.indexByString('B6')).value = TextCellValue(
      formatoMoneda.format(resumen['ingresos']),
    );
    sheetResumen.cell(CellIndex.indexByString('A6')).cellStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#E8F5E9'),
    );

    sheetResumen.cell(CellIndex.indexByString('A7')).value = TextCellValue(
      'Gastos Totales',
    );
    sheetResumen.cell(CellIndex.indexByString('B7')).value = TextCellValue(
      formatoMoneda.format(resumen['gastos']),
    );
    sheetResumen.cell(CellIndex.indexByString('A7')).cellStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#FFEBEE'),
    );

    sheetResumen.cell(CellIndex.indexByString('A8')).value = TextCellValue(
      'Balance Neto',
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
    final sheetIngresos = excel['Ingresos'];

    // Encabezados
    sheetIngresos.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'Fecha Inicio',
    );
    sheetIngresos.cell(CellIndex.indexByString('B1')).value = TextCellValue(
      'Fecha Fin',
    );
    sheetIngresos.cell(CellIndex.indexByString('C1')).value = TextCellValue(
      'Cliente',
    );
    sheetIngresos.cell(CellIndex.indexByString('D1')).value = TextCellValue(
      'Trabajo',
    );
    sheetIngresos.cell(CellIndex.indexByString('E1')).value = TextCellValue(
      'Monto',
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
        'Sin ingresos en este período',
      );
    }

    // === HOJA DE GASTOS ===
    final sheetGastos = excel['Gastos'];

    // Encabezados
    sheetGastos.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'Fecha',
    );
    sheetGastos.cell(CellIndex.indexByString('B1')).value = TextCellValue(
      'Monto',
    );

    for (var col in ['A1', 'B1']) {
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
          TextCellValue(formatoMoneda.format(gasto.monto));
      rowGastos++;
    }

    if (gastos.isEmpty) {
      sheetGastos.cell(CellIndex.indexByString('A2')).value = TextCellValue(
        'Sin gastos en este período',
      );
    }

    // Guardar y retornar
    return Uint8List.fromList(excel.encode()!);
  }
}
