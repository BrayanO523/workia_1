import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';

/// Genera un documento PDF profesional con los datos de balance.
///
/// El PDF incluye:
/// - Encabezado con título y período
/// - Tabla de resumen con totales
/// - Tablas detalladas de ingresos y gastos
/// - Pie de página con fecha de generación
class PdfExporter {
  /// Genera el documento PDF a partir de los datos proporcionados.
  ///
  /// [datos] debe contener:
  /// - resumen: Map con ingresos, gastos, balance
  /// - trabajos: List<Trabajo> de trabajos completados
  /// - gastos: List<Gasto>
  /// - periodo: Map con inicio y fin (DateTime)
  ///
  /// [nombreRango] es el nombre del rango seleccionado (ej: "Este Mes")
  ///
  /// Retorna el PDF como Uint8List
  Future<Uint8List> generar(
    Map<String, dynamic> datos,
    String nombreRango,
  ) async {
    final pdf = pw.Document();
    final formatoFecha = DateFormat('dd/MM/yyyy');
    final formatoMoneda = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    // Extraer datos
    final resumen = datos['resumen'] as Map<String, dynamic>;
    final trabajos = datos['trabajos'] as List<Trabajo>;
    final gastos = datos['gastos'] as List<Gasto>;
    final periodo = datos['periodo'] as Map<String, dynamic>;
    final fechaInicio = periodo['inicio'] as DateTime?;
    final fechaFin = periodo['fin'] as DateTime?;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          // Encabezado
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Reporte de Balance',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Período: $nombreRango',
                  style: const pw.TextStyle(fontSize: 14),
                ),
                if (fechaInicio != null && fechaFin != null)
                  pw.Text(
                    '${formatoFecha.format(fechaInicio)} - ${formatoFecha.format(fechaFin)}',
                    style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                  ),
                pw.SizedBox(height: 20),
              ],
            ),
          ),

          // Tabla de Resumen
          pw.Text(
            'Resumen Financiero',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400),
            children: [
              _buildTableRow('Concepto', 'Monto', isHeader: true),
              _buildTableRow(
                'Ingresos Totales',
                formatoMoneda.format(resumen['ingresos']),
                color: PdfColors.green50,
              ),
              _buildTableRow(
                'Gastos Totales',
                formatoMoneda.format(resumen['gastos']),
                color: PdfColors.red50,
              ),
              _buildTableRow(
                'Balance Neto',
                formatoMoneda.format(resumen['balance']),
                color: PdfColors.blue50,
                isBold: true,
              ),
            ],
          ),
          pw.SizedBox(height: 30),

          // Detalle de Ingresos
          pw.Text(
            'Detalle de Ingresos',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          if (trabajos.isNotEmpty)
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.5),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(2),
                4: const pw.FlexColumnWidth(1.5),
              },
              children: [
                _buildTableRow5(
                  'Fecha Inicio',
                  'Fecha Fin',
                  'Cliente',
                  'Trabajo',
                  'Monto',
                  isHeader: true,
                ),
                ...trabajos.map(
                  (t) => _buildTableRow5(
                    formatoFecha.format(t.fechaInicio),
                    formatoFecha.format(t.fechaFin),
                    t.cliente.isEmpty ? 'N/A' : t.cliente,
                    t.titulo,
                    formatoMoneda.format(t.costo),
                  ),
                ),
              ],
            )
          else
            pw.Text(
              'Sin ingresos en este período',
              style: pw.TextStyle(
                fontSize: 12,
                color: PdfColors.grey600,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
          pw.SizedBox(height: 30),

          // Detalle de Gastos
          pw.Text(
            'Detalle de Gastos',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          if (gastos.isNotEmpty)
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400),
              children: [
                _buildTableRow('Fecha', 'Monto', isHeader: true),
                ...gastos.map(
                  (g) => _buildTableRow(
                    formatoFecha.format(g.fechaGasto),
                    formatoMoneda.format(g.monto),
                  ),
                ),
              ],
            )
          else
            pw.Text(
              'Sin gastos en este período',
              style: pw.TextStyle(
                fontSize: 12,
                color: PdfColors.grey600,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Generado el ${formatoFecha.format(DateTime.now())} - Página ${context.pageNumber}/${context.pagesCount}',
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ),
      ),
    );

    return pdf.save();
  }

  /// Construye una fila de tabla con 2 columnas
  pw.TableRow _buildTableRow(
    String col1,
    String col2, {
    bool isHeader = false,
    bool isBold = false,
    PdfColor? color,
  }) {
    return pw.TableRow(
      decoration: color != null
          ? pw.BoxDecoration(color: color)
          : (isHeader
                ? const pw.BoxDecoration(color: PdfColors.grey300)
                : null),
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            col1,
            style: pw.TextStyle(
              fontWeight: (isHeader || isBold)
                  ? pw.FontWeight.bold
                  : pw.FontWeight.normal,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            col2,
            style: pw.TextStyle(
              fontWeight: (isHeader || isBold)
                  ? pw.FontWeight.bold
                  : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  /// Construye una fila de tabla con 5 columnas
  pw.TableRow _buildTableRow5(
    String col1,
    String col2,
    String col3,
    String col4,
    String col5, {
    bool isHeader = false,
  }) {
    return pw.TableRow(
      decoration: isHeader
          ? const pw.BoxDecoration(color: PdfColors.grey300)
          : null,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            col1,
            style: pw.TextStyle(
              fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: 10,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            col2,
            style: pw.TextStyle(
              fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: 10,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            col3,
            style: pw.TextStyle(
              fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: 10,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            col4,
            style: pw.TextStyle(
              fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: 10,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            col5,
            style: pw.TextStyle(
              fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );
  }
}
