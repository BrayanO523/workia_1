import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/reportes_viewmodel.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:anubis_gpt_logo/services/export_service.dart';
import 'package:anubis_gpt_logo/widgets/export_format_dialog.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

/// Page summarizing financial performance such as income,
/// expenses and net balance over a selected period.  This simple
/// implementation uses static numbers and a dropdown to select
/// time ranges.  A real implementation would include charts and
/// dynamic data retrieval.
class BalancePage extends StatefulWidget {
  const BalancePage({
    super.key,
    required this.userName,
    required this.role,
    required this.userId,
    required this.empresaId,
  });
  final String userName;
  final String role;
  final String userId;
  final String empresaId;

  /// Optional report controller.  If not provided a new
  /// controller will be created using default job and expenses
  /// controllers.
  /// Controlador opcional para calcular los reportes.  Si no se
  /// proporciona, se utilizará la instancia global en español
  /// [ControladoresApp.reportes], de tipo [ControladorReportes].
  // El controlador de reportes se gestiona ahora a través del
  // ReportesViewModel y Provider.  Por compatibilidad se elimina
  // esta propiedad.
  // final ControladorReportes? reportController;

  @override
  State<BalancePage> createState() => _BalancePageState();
}

class _BalancePageState extends State<BalancePage> {
  String _selectedRange = '';
  List<String> _ranges = [];
  final ExportService _exportService = ExportService();
  bool _exportando = false;

  @override
  void initState() {
    super.initState();
    // Ejecutar el cálculo inicial después del primer frame para
    // asegurar que el contexto esté disponible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Inicializar los rangos con las traducciones
      final t = AppLocalizations.of(context)!;
      _ranges = [t.thisMonthOption, t.lastMonthOption, t.lastYearOption];
      _selectedRange = _ranges.first;
      _runCalculo();
    });
  }

  /// Calcula los reportes para el rango seleccionado utilizando
  /// el ReportesViewModel.  Determina el rango de fechas según
  /// [_selectedRange] y solicita el cálculo al view model.
  void _runCalculo() {
    if (_ranges.isEmpty)
      return; // Esperar a que se inicialicen las traducciones
    final t = AppLocalizations.of(context)!;
    final now = DateTime.now();
    DateTime inicio;
    DateTime fin;
    if (_selectedRange == t.thisMonthOption) {
      inicio = DateTime(now.year, now.month, 1);
      fin = DateTime(now.year, now.month + 1, 0);
    } else if (_selectedRange == t.lastMonthOption) {
      final lastMonth = DateTime(now.year, now.month - 1, 1);
      inicio = DateTime(lastMonth.year, lastMonth.month, 1);
      fin = DateTime(lastMonth.year, lastMonth.month + 1, 0);
    } else {
      // Último Año
      inicio = DateTime(now.year - 1, now.month, now.day);
      fin = now;
    }
    // Solicitar el cálculo al view model
    final vm = context.read<ReportesViewModel>();
    vm.calcular(inicio, fin);
  }

  /// Compute the initials of the current user's name.
  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Exporta los datos de balance en el formato seleccionado por el usuario.
  Future<void> _exportarDatos() async {
    // Mostrar diálogo de selección de formato
    final formato = await ExportFormatDialog.show(context);
    if (formato == null || !mounted) {
      return;
    }

    setState(() {
      _exportando = true;
    });

    try {
      // Obtener datos del view model
      final reportes = context.read<ReportesViewModel>();
      final datos = reportes.obtenerDatosParaExportar();

      // Exportar
      final rutaArchivo = await _exportService.exportar(
        formato,
        datos,
        _selectedRange,
      );

      if (!mounted) return;

      setState(() {
        _exportando = false;
      });

      // Mostrar mensaje de éxito con opción de compartir
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✓ Archivo guardado exitosamente'),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: 'Compartir',
            textColor: Colors.white,
            onPressed: () async {
              await _exportService.compartirArchivo(rutaArchivo);
            },
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _exportando = false;
      });

      // Mostrar mensaje de error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al exportar: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Obtenemos los datos calculados del view model.  Los valores
    // cambiarán cuando se ejecuta [_runCalculo], lo que provoca
    // una notificación a través de Provider.
    final reportes = context.watch<ReportesViewModel>();
    final incomes = reportes.ingresos;
    final expenses = reportes.gastos;
    final balance = reportes.balance;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.balanceTitle),
        actions: [
          // Botón de exportación
          IconButton(
            icon: _exportando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download),
            onPressed: _exportando ? null : _exportarDatos,
            tooltip: 'Exportar datos',
          ),
          // Avatar del usuario
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => UserSettingsPage(
                    userName: widget.userName,
                    role: widget.role,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue,
                child: Text(
                  _initials(),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButton<String>(
              value: _selectedRange,
              items: _ranges
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedRange = value;
                  });
                  // Recalcular con el nuevo rango
                  _runCalculo();
                }
              },
            ),
            const SizedBox(height: 16),
            _SummaryCard(
              label: AppLocalizations.of(context)!.incomesLabel,
              amount: incomes,
              color: Colors.green,
            ),
            const SizedBox(height: 12),
            _SummaryCard(
              label: AppLocalizations.of(context)!.expensesLabel,
              amount: expenses,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            _SummaryCard(
              label: AppLocalizations.of(context)!.netBalanceLabel,
              amount: balance,
              color: Colors.blue,
            ),
            const SizedBox(height: 24),
            // Display a pie chart summarizing incomes and expenses.  If
            // both values are zero we show a placeholder instead.
            if (incomes > 0 || expenses > 0)
              SizedBox(
                height: 200,
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(
                        color: Colors.green,
                        value: incomes,
                        title:
                            '${AppLocalizations.of(context)!.incomesLabel}\n\$${incomes.toStringAsFixed(2)}',
                        radius: 60,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      PieChartSectionData(
                        color: Colors.red,
                        value: expenses,
                        title:
                            '${AppLocalizations.of(context)!.expensesLabel}\n\$${expenses.toStringAsFixed(2)}',
                        radius: 60,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                  ),
                ),
              )
            else
              Text(
                AppLocalizations.of(context)!.noDataMessage,
                style: const TextStyle(color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
  });
  final String label;
  final double amount;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          const BoxShadow(
            // Use RGBO for semi‑transparent black shadow
            color: Color.fromRGBO(0, 0, 0, 0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
