import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/models/expenses_repository.dart';
import 'package:anubis_gpt_logo/models/material_expense.dart';
import 'package:anubis_gpt_logo/models/gasto.dart';
import 'package:anubis_gpt_logo/models/tipo_gasto.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
// Importar viewmodel y modelo de problemas para la notificación
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';

// Importar viewmodel de trabajos asignados para seleccionar una asignación al registrar gastos.
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
// Importar modelo de trabajo asignado para acceder a sus propiedades.
import 'package:anubis_gpt_logo/models/trabajo_asignado.dart';
// Importar viewmodel y modelo de clientes para seleccionar el cliente al registrar gastos.
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/models/cliente.dart';
// Importar dropdown_search para búsqueda en los desplegables
import 'package:dropdown_search/dropdown_search.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

/// Model representing an expense record for display.
class Expense {
  final String id;
  final String name;
  final DateTime date;
  final double amount;
  final String description;
  final String createdBy;
  final String type;

  Expense({
    required this.id,
    required this.name,
    required this.date,
    required this.amount,
    this.description = '',
    this.createdBy = '',
    this.type = '',
  });

  String get dateFormatted => '${date.day}/${date.month}/${date.year}';
}

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({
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

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GastosViewModel>().cargarGastos(widget.empresaId);
      context.read<GastosViewModel>().cargarTipos();
      context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados(
        widget.empresaId,
      );
      context.read<ClientesViewModel>().cargarClientes(widget.empresaId);
      context.read<UsuariosViewModel>().cargarUsuarios(widget.empresaId);
    });
  }

  void _showExpenseDetails(Expense expense) {
    showDialog(
      context: context,
      builder: (context) {
        final t = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text('Detalles del Gasto'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow(
                'Monto:',
                '\$${expense.amount.toStringAsFixed(2)}',
                isBold: true,
                color: Colors.red,
              ),
              const SizedBox(height: 8),
              _detailRow('Fecha:', expense.dateFormatted),
              const SizedBox(height: 8),
              _detailRow('Tipo:', expense.name),
              const SizedBox(height: 8),
              if (expense.description.isNotEmpty) ...[
                _detailRow('Descripción:', expense.description),
                const SizedBox(height: 8),
              ],
              _detailRow('Registrado por:', expense.createdBy),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.closeButton),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
              fontSize: isBold ? 18 : 14,
            ),
          ),
        ),
      ],
    );
  }

  void _showAssignAmountDialog(int index) {
    final amountController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final t = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(t.assignAmountTitle),
          content: TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: t.amountLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(t.cancelButton),
            ),
            ElevatedButton(
              onPressed: () {
                final value = double.tryParse(amountController.text.trim());
                if (value != null) {
                  ExpensesRepository.completeExpense(index, value);
                  final trabajosAsignadosVM = context
                      .read<TrabajosAsignadosViewModel>();
                  final List<TrabajoAsignado> asignaciones =
                      trabajosAsignadosVM.trabajos;
                  TrabajoAsignado? asig;
                  if (asignaciones.isNotEmpty) {
                    asig = asignaciones.first;
                  }
                  context.read<GastosViewModel>().agregar(
                    Gasto(
                      fechaGasto: DateTime.now(),
                      monto: value,
                      empresaId: asig?.empresaId ?? '',
                      trabajoAsignadoId: asig?.id ?? '',
                      trabajoId: asig?.trabajoId ?? '',
                      clienteId: asig?.clienteId ?? '',
                      idTipoGasto: 'TG001',
                      urlComprobante: '',
                      creadoPor: widget.userName,
                      actualizadoPor: widget.userName,
                    ),
                  );
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.assignExpenseSuccessMessage)),
                  );
                }
              },
              child: Text(t.assignButton),
            ),
          ],
        );
      },
    );
  }

  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  // ignore: unused_element
  void _openProblemsDialog() {
    final problemasVM = context.read<ProblemasViewModel>();
    if (widget.role == 'PERF_ADMIN') {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          final t = AppLocalizations.of(context)!;
          return StatefulBuilder(
            builder: (context, setStateModal) {
              final problems = problemasVM.problemas;
              return AlertDialog(
                title: Text(t.reportedProblemsTitle),
                content: SizedBox(
                  width: double.maxFinite,
                  child: problems.isEmpty
                      ? Text(t.noPendingProblemsMessage)
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: problems.length,
                          itemBuilder: (context, index) {
                            final p = problems[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(p.details),
                                  if (p.address != null &&
                                      p.address!.isNotEmpty)
                                    Text(
                                      '${t.addressPrefix}${p.address!}',
                                      style: const TextStyle(
                                        color: Colors.black54,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.closeButton),
                  ),
                ],
              );
            },
          );
        },
      );
    } else {
      final List<Problema> myProblems = problemasVM.problemas
          .where((p) => p.reporterName == widget.userName)
          .toList();
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) {
          final t = AppLocalizations.of(context)!;
          final titleController = TextEditingController();
          final detailsController = TextEditingController();
          final addressController = TextEditingController();
          final imageController = TextEditingController();
          return StatefulBuilder(
            builder: (context, setStateDialog) {
              return AlertDialog(
                title: Text(t.myProblemsTitle),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (myProblems.isEmpty)
                        Text(t.noReportedProblemsMessage)
                      else
                        SizedBox(
                          height: 200,
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: myProblems.length,
                            itemBuilder: (context, index) {
                              final p = myProblems[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(p.details),
                                    if (p.address != null &&
                                        p.address!.isNotEmpty)
                                      Text(
                                        '${t.addressPrefix}${p.address!}',
                                        style: const TextStyle(
                                          color: Colors.black54,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          t.reportNewProblemTitle,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: t.problemTitleLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: detailsController,
                        decoration: InputDecoration(
                          labelText: t.problemDetailsLabel,
                          border: const OutlineInputBorder(),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: addressController,
                        decoration: InputDecoration(
                          labelText: t.problemAddressLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: imageController,
                        decoration: InputDecoration(
                          labelText: t.problemImageLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.closeButton),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      final title = titleController.text.trim();
                      final details = detailsController.text.trim();
                      final addr = addressController.text.trim();
                      final img = imageController.text.trim();
                      if (title.isNotEmpty && details.isNotEmpty) {
                        final nuevo = Problema(
                          titulo: title,
                          detalles: details,
                          nombreReportante: widget.userName,
                          rolReportante: widget.role,
                          direccion: addr.isEmpty ? null : addr,
                          rutaImagen: img.isEmpty ? null : img,
                        );
                        problemasVM.agregar(nuevo);
                        Navigator.of(context).pop();
                      }
                    },
                    child: Text(t.sendButton),
                  ),
                ],
              );
            },
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gastosViewModel = context.watch<GastosViewModel>();
    final usuariosViewModel = context.watch<UsuariosViewModel>();
    final List<Expense> completed = [
      ...gastosViewModel.gastos.map((g) {
        final tipo = gastosViewModel.tipos.firstWhere(
          (t) => t.id == g.idTipoGasto,
          orElse: () => gastosViewModel.tipos.isNotEmpty
              ? gastosViewModel.tipos.first
              : TipoGasto(
                  id: g.idTipoGasto,
                  codigo: g.idTipoGasto,
                  nombre: g.idTipoGasto,
                  descripcion: '',
                ),
        );
        String createdByName = g.creadoPor;
        try {
          final user = usuariosViewModel.usuarios.firstWhere(
            (u) => u.id == g.creadoPor,
          );
          createdByName = user.nombre;
        } catch (_) {}
        return Expense(
          id: g.id,
          name: tipo.nombre,
          date: g.fechaGasto,
          amount: g.monto,
          description: g.descripcion,
          createdBy: createdByName,
          type: tipo.nombre,
        );
      }),
      ...ExpensesRepository.completed
          .where((m) => m.amount != null)
          .map(
            (m) => Expense(
              id: '',
              name: '${m.type}: ${m.description}',
              date: DateTime.now(),
              amount: m.amount!,
              description: m.description,
              createdBy: 'Sistema',
              type: m.type,
            ),
          ),
    ];
    final List<MaterialExpense> pending = ExpensesRepository.pending;
    final bool showPending =
        widget.role == 'PERF_FIN' || widget.role == 'PERF_ADMIN';
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.expensesTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProblemsPage(
                    userName: widget.userName,
                    role: widget.role,
                  ),
                ),
              );
            },
          ),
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (showPending && pending.isNotEmpty) ...[
            Text(
              t.pendingExpensesTitle,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < pending.length; i++) ...[
              _PendingExpenseItem(
                expense: pending[i],
                onAssign: () => _showAssignAmountDialog(i),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 16),
          ],
          Text(
            t.registeredExpensesTitle,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final exp in completed) ...[
            _ExpenseItem(expense: exp, onTap: () => _showExpenseDetails(exp)),
            const SizedBox(height: 6),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddExpenseDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddExpenseDialog() {
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    DateTime? date;
    final gastosViewModel = context.read<GastosViewModel>();
    String selectedTypeId = gastosViewModel.tipos.isNotEmpty
        ? gastosViewModel.tipos.first.id
        : '';

    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();
    final List<TrabajoAsignado> asignaciones = trabajosAsignadosVM.trabajos
        .where((a) => a.activo)
        .toList();
    final clientesVM = context.read<ClientesViewModel>();
    final List<Cliente> clientes = clientesVM.clientes
        .where((c) => c.activo)
        .toList();
    String? selectedClienteId = clientes.isNotEmpty ? clientes.first.id : null;
    List<TrabajoAsignado> asignacionesCliente = [];
    String? selectedAsignadoId;
    if (selectedClienteId != null) {
      asignacionesCliente = asignaciones
          .where((a) => a.clienteId == selectedClienteId)
          .toList();
      if (asignacionesCliente.isNotEmpty) {
        selectedAsignadoId = asignacionesCliente.first.id;
      }
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final t = AppLocalizations.of(context)!;
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: Text(t.newExpenseTitle),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (clientes.isNotEmpty)
                      DropdownSearch<Cliente>(
                        items: (String? filter, LoadProps? props) => clientes,
                        itemAsString: (Cliente c) => c.nombre,
                        selectedItem: clientes.firstWhere(
                          (c) => c.id == selectedClienteId,
                          orElse: () => clientes.isNotEmpty
                              ? clientes.first
                              : Cliente(
                                  nombre: '',
                                  razonSocial: '',
                                  personaContacto: '',
                                  telefono: '',
                                  correo: '',
                                  direccion: '',
                                ),
                        ),
                        compareFn: (Cliente? a, Cliente? b) =>
                            (a == null || b == null) ? false : a.id == b.id,
                        popupProps: const PopupProps.menu(showSearchBox: true),
                        decoratorProps: DropDownDecoratorProps(
                          decoration: InputDecoration(
                            labelText: t.clientLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        onChanged: (Cliente? selected) {
                          if (selected == null) return;
                          setStateModal(() {
                            selectedClienteId = selected.id;
                            asignacionesCliente = asignaciones
                                .where((a) => a.clienteId == selectedClienteId)
                                .toList();
                            selectedAsignadoId = asignacionesCliente.isNotEmpty
                                ? asignacionesCliente.first.id
                                : null;
                          });
                        },
                      ),
                    if (clientes.isNotEmpty) const SizedBox(height: 12),
                    if (asignacionesCliente.isNotEmpty)
                      DropdownSearch<TrabajoAsignado>(
                        items: (String? filter, LoadProps? props) =>
                            asignacionesCliente,
                        itemAsString: (TrabajoAsignado t) =>
                            t.tituloTrabajo.isNotEmpty
                            ? t.tituloTrabajo
                            : t.trabajoId,
                        selectedItem: asignacionesCliente.firstWhere(
                          (a) => a.id == selectedAsignadoId,
                          orElse: () => asignacionesCliente.first,
                        ),
                        compareFn: (TrabajoAsignado? a, TrabajoAsignado? b) =>
                            (a == null || b == null) ? false : a.id == b.id,
                        popupProps: const PopupProps.menu(showSearchBox: true),
                        decoratorProps: DropDownDecoratorProps(
                          decoration: InputDecoration(
                            labelText: t.assignmentLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        onChanged: (TrabajoAsignado? selected) {
                          setStateModal(() {
                            selectedAsignadoId = selected?.id;
                          });
                        },
                      ),
                    if (asignacionesCliente.isNotEmpty)
                      const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedTypeId.isNotEmpty
                          ? selectedTypeId
                          : null,
                      decoration: InputDecoration(
                        labelText: t.expenseTypeLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: gastosViewModel.tipos
                          .map(
                            (gTipo) => DropdownMenuItem(
                              value: gTipo.id,
                              child: Text(gTipo.nombre),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setStateModal(() => selectedTypeId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      decoration: InputDecoration(
                        labelText: t.descriptionOptionalLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: date ?? DateTime.now(),
                          firstDate: DateTime(DateTime.now().year - 1),
                          lastDate: DateTime(DateTime.now().year + 2),
                        );
                        if (picked != null) {
                          setStateModal(() => date = picked);
                        }
                      },
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: InputDecoration(
                            labelText: t.dateLabel,
                            border: const OutlineInputBorder(),
                            suffixIcon: const Icon(Icons.calendar_today),
                          ),
                          controller: TextEditingController(
                            text: date == null
                                ? ''
                                : '${date!.day}/${date!.month}/${date!.year}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: t.amountLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(t.cancelButton),
                ),
                ElevatedButton(
                  onPressed: () {
                    final amountText = amountController.text.trim();
                    final amount = double.tryParse(amountText);
                    if (date != null &&
                        amount != null &&
                        selectedTypeId.isNotEmpty) {
                      TrabajoAsignado? asig;
                      if (selectedAsignadoId != null) {
                        try {
                          asig = asignaciones.firstWhere(
                            (a) => a.id == selectedAsignadoId,
                          );
                        } catch (_) {
                          asig = null;
                        }
                      }
                      Cliente? cli;
                      if (selectedClienteId != null) {
                        try {
                          cli = clientes.firstWhere(
                            (c) => c.id == selectedClienteId,
                          );
                        } catch (_) {
                          cli = null;
                        }
                      }
                      final nuevoGasto = Gasto(
                        fechaGasto: date!,
                        monto: amount,
                        empresaId: asig?.empresaId ?? cli?.empresaId ?? '',
                        trabajoAsignadoId: asig?.id ?? '',
                        trabajoId: asig?.trabajoId ?? '',
                        clienteId: cli?.id ?? '',
                        idTipoGasto: selectedTypeId,
                        urlComprobante: '',
                        descripcion: descriptionController.text,
                        creadoPor: widget.userName,
                        actualizadoPor: widget.userName,
                      );
                      context.read<GastosViewModel>().agregar(nuevoGasto);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.expenseAddedSuccessMessage)),
                      );
                    }
                  },
                  child: Text(t.addButton),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ExpenseItem extends StatelessWidget {
  const _ExpenseItem({required this.expense, required this.onTap});

  final Expense expense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        title: Text(
          expense.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(expense.dateFormatted),
        trailing: Text(
          '- \$${expense.amount.toStringAsFixed(2)}',
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}

/// List item representing a pending material expense.  Displays the
/// type and description, with a button to assign the amount.  Used
/// by finance/admin roles to complete expenses.
class _PendingExpenseItem extends StatelessWidget {
  const _PendingExpenseItem({required this.expense, required this.onAssign});
  final MaterialExpense expense;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${expense.type}: ${expense.description}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: onAssign,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
            ),
            child: Text(AppLocalizations.of(context)!.assignAmountButtonLabel),
          ),
        ],
      ),
    );
  }
}
