import 'package:flutter/material.dart';

import 'package:workia/views/settings/user_settings_page.dart';
import 'package:provider/provider.dart';
import 'package:workia/presentation/viewmodels/reportes_viewmodel.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:workia/services/export_service.dart';
import 'package:workia/widgets/export_format_dialog.dart';
import 'package:workia/l10n/app_localizations.dart';
import 'package:workia/widgets/currency_text.dart';
import 'package:workia/presentation/viewmodels/empresa_viewmodel.dart';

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
  Set<String> _selectedChart = {'summary'};
  int _pieTouchedIndex = -1;

  @override
  void initState() {
    super.initState();
    // Ejecutar el cálculo inicial después del primer frame para
    // asegurar que el contexto esté disponible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Inicializar los rangos con las traducciones
      final t = AppLocalizations.of(context)!;
      _ranges = [
        t.thisMonthOption,
        t.lastMonthOption,
        t.lastYearOption,
        t.allLabel,
      ];

      // Si estamos en los primeros 7 días del mes, mostrar por defecto el mes pasado
      // para asegurar que el usuario vea datos relevantes.
      if (DateTime.now().day <= 7) {
        _selectedRange = t.lastMonthOption;
      } else {
        _selectedRange = t.thisMonthOption;
      }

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
      fin = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
    } else if (_selectedRange == t.lastMonthOption) {
      final lastMonth = DateTime(now.year, now.month - 1, 1);
      inicio = DateTime(lastMonth.year, lastMonth.month, 1);
      fin = DateTime(lastMonth.year, lastMonth.month + 1, 0, 23, 59, 59, 999);
    } else if (_selectedRange == t.lastYearOption) {
      // Este Año (YTD) - Aunque la etiqueta diga "Last Year" (según traducción),
      // la lógica actual es YTD.
      inicio = DateTime(now.year, 1, 1);
      fin = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    } else {
      // Opción 'Todos': Rango amplio para cubrir todo el historial
      inicio = DateTime(2000, 1, 1);
      fin = DateTime(2100, 12, 31, 23, 59, 59, 999);
    }
    // Solicitar el cálculo al view model
    final vm = context.read<ReportesViewModel>();
    vm.calcular(inicio, fin, widget.empresaId);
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

    final t = AppLocalizations.of(context)!;

    try {
      // Obtener datos del view model
      final reportes = context.read<ReportesViewModel>();
      final datos = reportes.obtenerDatosParaExportar();

      // Obtener el locale actual
      final locale = Localizations.localeOf(context);

      // Exportar
      final rutaArchivo = await _exportService.exportar(
        formato,
        datos,
        _selectedRange,
        locale, // Pasar el locale
      );

      if (!mounted) return;

      setState(() {
        _exportando = false;
      });

      // Mostrar mensaje de éxito con opción de compartir
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.fileSavedSuccess),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: t.shareAction,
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
          content: Text(t.exportError(e.toString())),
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
    final margin = reportes.margen;
    final t = AppLocalizations.of(context)!;

    // Currency Logic
    final empresaVM = context.watch<EmpresaViewModel>();
    final tasa = empresaVM.empresa?.tasaCambio;
    final locale = Localizations.localeOf(context);
    final isSpanish = locale.languageCode == 'es';
    final currencySymbol = (isSpanish && tasa != null && tasa > 0) ? 'L' : '\$';
    final exchangeRate = (isSpanish && tasa != null && tasa > 0) ? tasa : 1.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.balanceTitle),
        actions: [
          // Botón de exportación
          IconButton(
            icon: _exportando
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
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
                backgroundColor: Theme.of(context).primaryColor,
                child: Text(
                  _initials(),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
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
            GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 2.0,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _SummaryCard(
                  label: AppLocalizations.of(context)!.incomesLabel,
                  value: CurrencyText(
                    incomes,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  color: Theme.of(context).colorScheme.tertiary,
                  icon: Icons.arrow_upward,
                ),
                _SummaryCard(
                  label: AppLocalizations.of(context)!.expensesLabel,
                  value: CurrencyText(
                    expenses,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  color: Theme.of(context).colorScheme.error,
                  icon: Icons.arrow_downward,
                ),
                _SummaryCard(
                  label: AppLocalizations.of(context)!.netBalanceLabel,
                  value: CurrencyText(
                    balance,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  color: Theme.of(context).colorScheme.primary,
                  icon: Icons.account_balance_wallet,
                ),
                _SummaryCard(
                  label: t.marginLabel,
                  value: Text(
                    '${margin.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.secondary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  color: Theme.of(context).colorScheme.secondary,
                  icon: Icons.percent,
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (incomes > 0 || expenses > 0) ...[
              const Divider(),
              const SizedBox(height: 16),
              Text(
                t.financialEvolutionTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Center(
                child: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'summary',
                      label: Text(t.chartSummaryLabel),
                      icon: Icon(Icons.pie_chart),
                    ),
                    ButtonSegment(
                      value: 'daily',
                      label: Text(t.chartDailyLabel),
                      icon: Icon(Icons.bar_chart),
                    ),
                    ButtonSegment(
                      value: 'cumulative',
                      label: Text(t.chartCumulativeLabel),
                      icon: Icon(Icons.show_chart),
                    ),
                  ],
                  selected: _selectedChart,
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      _selectedChart = newSelection;
                    });
                  },
                ),
              ),
              const SizedBox(height: 24),
              if (_selectedChart.contains('summary'))
                SizedBox(
                  height: 300,
                  child: PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (FlTouchEvent event, pieTouchResponse) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                pieTouchResponse == null ||
                                pieTouchResponse.touchedSection == null) {
                              _pieTouchedIndex = -1;
                              return;
                            }
                            _pieTouchedIndex = pieTouchResponse
                                .touchedSection!
                                .touchedSectionIndex;
                          });
                        },
                      ),
                      sections: [
                        PieChartSectionData(
                          color: Colors.green,
                          value: incomes,
                          title: incomes > 0
                              ? '${((incomes / (incomes + expenses)) * 100).toStringAsFixed(0)}%'
                              : '',
                          radius: _pieTouchedIndex == 0 ? 110 : 100,
                          titleStyle: TextStyle(
                            fontSize: _pieTouchedIndex == 0 ? 18 : 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: const [
                              Shadow(color: Colors.black26, blurRadius: 2),
                            ],
                          ),
                          badgeWidget: _pieTouchedIndex == 0
                              ? Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(4),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black26,
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    '${AppLocalizations.of(context)!.incomesLabel}\n$currencySymbol${(incomes * exchangeRate).toStringAsFixed(2)}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                              : null,
                          badgePositionPercentageOffset: 1.3,
                        ),
                        PieChartSectionData(
                          color: Colors.red,
                          value: expenses,
                          title: expenses > 0
                              ? '${((expenses / (incomes + expenses)) * 100).toStringAsFixed(0)}%'
                              : '',
                          radius: _pieTouchedIndex == 1 ? 110 : 100,
                          titleStyle: TextStyle(
                            fontSize: _pieTouchedIndex == 1 ? 18 : 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: const [
                              Shadow(color: Colors.black26, blurRadius: 2),
                            ],
                          ),
                          badgeWidget: _pieTouchedIndex == 1
                              ? Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(4),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black26,
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    '${AppLocalizations.of(context)!.expensesLabel}\n$currencySymbol${(expenses * exchangeRate).toStringAsFixed(2)}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                              : null,
                          badgePositionPercentageOffset: 1.3,
                        ),
                      ],
                      sectionsSpace: 4,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
              if (_selectedChart.contains('daily'))
                _BalanceCharts(
                  ingresosPorFecha: reportes.ingresosPorFecha,
                  gastosPorFecha: reportes.gastosPorFecha,
                  showBarChart: true,
                  showLineChart: false,
                  currencySymbol: currencySymbol,
                  exchangeRate: exchangeRate,
                ),
              if (_selectedChart.contains('cumulative'))
                _BalanceCharts(
                  ingresosPorFecha: reportes.ingresosPorFecha,
                  gastosPorFecha: reportes.gastosPorFecha,
                  showBarChart: false,
                  showLineChart: true,
                  currencySymbol: currencySymbol,
                  exchangeRate: exchangeRate,
                ),
            ] else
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
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label;
  final Widget value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, color: color.withOpacity(0.7), size: 20),
              ],
            ),
            const SizedBox(height: 8),
            DefaultTextStyle(
              style:
                  Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ) ??
                  const TextStyle(),
              child: value,
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceCharts extends StatefulWidget {
  const _BalanceCharts({
    required this.ingresosPorFecha,
    required this.gastosPorFecha,
    this.showBarChart = true,
    this.showLineChart = true,
    this.currencySymbol = '\$',
    this.exchangeRate = 1.0,
  });

  final Map<DateTime, double> ingresosPorFecha;
  final Map<DateTime, double> gastosPorFecha;
  final bool showBarChart;
  final bool showLineChart;
  final String currencySymbol;
  final double exchangeRate;

  @override
  State<_BalanceCharts> createState() => _BalanceChartsState();
}

class _BalanceChartsState extends State<_BalanceCharts> {
  int _touchedIndex = -1;

  double convert(double value) {
    return value * widget.exchangeRate;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    // Combinar y ordenar fechas
    final fechas = {
      ...widget.ingresosPorFecha.keys,
      ...widget.gastosPorFecha.keys,
    }.toList()..sort();

    if (fechas.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        if (widget.showBarChart) ...[
          Text(
            t.incomeVsExpensesTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 300,
            child: BarChart(
              BarChartData(
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) =>
                        Theme.of(context).colorScheme.inverseSurface,
                    tooltipHorizontalAlignment: FLHorizontalAlignment.right,
                    tooltipMargin: -10,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final fecha = fechas[group.x.toInt()];
                      final tipo = rodIndex == 0
                          ? t.incomeLabelSingular
                          : t.expenseLabelSingular;
                      return BarTooltipItem(
                        '${fecha.day}/${fecha.month}\n',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        children: <TextSpan>[
                          TextSpan(
                            text:
                                '$tipo: ${widget.currencySymbol}${convert(rod.toY).toStringAsFixed(2)}',
                            style: TextStyle(
                              color: rodIndex == 0
                                  ? Colors.greenAccent
                                  : Colors.redAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  touchCallback: (FlTouchEvent event, barTouchResponse) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          barTouchResponse == null ||
                          barTouchResponse.spot == null) {
                        _touchedIndex = -1;
                        return;
                      }
                      _touchedIndex =
                          barTouchResponse.spot!.touchedBarGroupIndex;
                    });
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= fechas.length) {
                          return const SizedBox.shrink();
                        }
                        // Mostrar solo algunas fechas para evitar saturación
                        if (fechas.length > 7 &&
                            index % (fechas.length ~/ 5) != 0) {
                          return const SizedBox.shrink();
                        }
                        final fecha = fechas[index];
                        return SideTitleWidget(
                          meta: meta,
                          space: 16,
                          child: Text(
                            '${fecha.day}/${fecha.month}',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                      reservedSize: 38,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox.shrink();
                        return Text(
                          '${widget.currencySymbol}${convert(value).toInt()}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(fechas.length, (index) {
                  final fecha = fechas[index];
                  final ingreso = widget.ingresosPorFecha[fecha] ?? 0;
                  final gasto = widget.gastosPorFecha[fecha] ?? 0;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: ingreso,
                        color: Colors.green,
                        width: 12,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                      BarChartRodData(
                        toY: gasto,
                        color: Colors.red,
                        width: 12,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                    ],
                    showingTooltipIndicators: _touchedIndex == index
                        ? [0, 1]
                        : [],
                  );
                }),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(0.2),
                    strokeWidth: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
        if (widget.showLineChart) ...[
          const SizedBox(height: 32),
          Text(
            t.accumulatedBalanceTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 300,
            child: LineChart(
              LineChartData(
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) =>
                        Theme.of(context).colorScheme.inverseSurface,
                    getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                      return touchedBarSpots.map((barSpot) {
                        final flSpot = barSpot;
                        final index = flSpot.x.toInt();
                        if (index < 0 || index >= fechas.length) return null;
                        final fecha = fechas[index];
                        return LineTooltipItem(
                          '${fecha.day}/${fecha.month}\n${widget.currencySymbol}${convert(flSpot.y).toStringAsFixed(2)}',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(0.2),
                    strokeWidth: 1,
                    dashArray: [5, 5],
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= fechas.length) {
                          return const SizedBox.shrink();
                        }
                        if (fechas.length > 7 &&
                            index % (fechas.length ~/ 5) != 0) {
                          return const SizedBox.shrink();
                        }
                        final fecha = fechas[index];
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '${fecha.day}/${fecha.month}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black54,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${widget.currencySymbol}${convert(value).toInt()}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                          ),
                        );
                      },
                      reservedSize: 40,
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(fechas.length, (index) {
                      // Calcular balance acumulado hasta esta fecha
                      double acumulado = 0;
                      for (int i = 0; i <= index; i++) {
                        final f = fechas[i];
                        acumulado +=
                            (widget.ingresosPorFecha[f] ?? 0) -
                            (widget.gastosPorFecha[f] ?? 0);
                      }
                      return FlSpot(index.toDouble(), acumulado);
                    }),
                    isCurved: true,
                    color: Theme.of(context).primaryColor,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: Colors.white,
                          strokeWidth: 2,
                          strokeColor: Theme.of(context).primaryColor,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).primaryColor.withOpacity(0.3),
                          Theme.of(context).primaryColor.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
