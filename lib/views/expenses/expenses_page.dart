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
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

/// Model representing an expense record.  Each expense has a
/// description [name], a [date] and an [amount].  The
/// [dateFormatted] getter returns a human‑readable string.
class Expense {
  final String name;
  final DateTime date;
  final double amount;
  Expense({required this.name, required this.date, required this.amount});
  String get dateFormatted => '${date.day}/${date.month}/${date.year}';
}

/// Page for viewing and recording expenses.  This simple
/// implementation uses a list of static expenses and provides a
/// floating action button to illustrate how a new expense might be
/// added.  In a full application this data would come from a
/// persistent source and adding an expense would open a form.
/// Page for viewing and recording expenses.  Users can add
/// expenses which are stored in memory for this session.  Each
/// expense includes a name, date and amount.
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
    // Asegurarse de que los tipos de gasto estén cargados.  Esto se
    // realiza después del primer frame para acceder al contexto.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GastosViewModel>().cargarGastos(widget.empresaId);
      context.read<GastosViewModel>().cargarTipos();
      // También cargar las asignaciones de trabajos para poder
      // seleccionar una asignación al agregar un nuevo gasto.  Aunque
      // estas asignaciones se cargan en el provider al inicio de la
      // aplicación, forzamos una recarga aquí por si el usuario
      // accede a la pantalla antes de que finalice esa carga.
      context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados(
        widget.empresaId,
      );
      // Cargar la lista de clientes para poder seleccionar un cliente
      // al registrar un gasto.  Al llamar a cargarClientes después del
      // primer frame nos aseguramos de que el contexto está disponible
      // y que cualquier provider ya se ha inicializado.
      context.read<ClientesViewModel>().cargarClientes(widget.empresaId);
    });
  }

  /// Shows a dialog to assign an amount to a pending material expense.
  /// Once confirmed, the expense is marked complete in the
  /// repository and added to the expenses controller as a recorded
  /// expense.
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
                  // Complete the pending expense in the repository
                  ExpensesRepository.completeExpense(index, value);
                  // Register the expense in the view model; use 'TG001' as the type for pending material expenses.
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

  /// Computes the initials of the logged in user.
  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Abre un diálogo de problemas desde el icono de notificaciones.
  /// Administradores ven todos los problemas pendientes con
  /// opciones de resolución; otros roles ven sólo sus problemas y
  /// pueden reportar nuevos.  Utiliza [ProblemasViewModel] para
  /// obtener y actualizar la lista.
  // Este método quedó sin uso después de centralizar la navegación a la
  // página de problemas. Se conserva para referencia pero se ignora la
  // advertencia de elemento no utilizado.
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
                                  // Ignore and resolve actions removed; we only display problems.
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
                        // Do not show a SnackBar.  The user can see the new problem when reopening the list.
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
    // Construir listas: los gastos registrados provienen del view model
    // junto con los completados en el repositorio.  Los pendientes se
    // extraen directamente del repositorio de materiales.  Usuarios
    // con rol de finanzas o administrador pueden asignar montos.
    final gastosViewModel = context.watch<GastosViewModel>();
    final List<Expense> completed = [
      ...gastosViewModel.gastos.map((g) {
        // Buscar el nombre del tipo; si no existe usar el id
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
        return Expense(name: tipo.nombre, date: g.fechaGasto, amount: g.monto);
      }),
      ...ExpensesRepository.completed
          .where((m) => m.amount != null)
          .map(
            (m) => Expense(
              name: '${m.type}: ${m.description}',
              date: DateTime.now(),
              amount: m.amount!,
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
          // Icono de notificaciones para ver y reportar problemas.
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              // Navegar a la página de problemas.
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
            _ExpenseItem(
              name: exp.name,
              date: exp.dateFormatted,
              amount: exp.amount,
            ),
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
    // Default to the first available type when the dialog opens.
    final gastosViewModel = context.read<GastosViewModel>();
    String selectedTypeId = gastosViewModel.tipos.isNotEmpty
        ? gastosViewModel.tipos.first.id
        : '';

    // Obtener las asignaciones activas de trabajos mediante el
    // viewmodel.  Estas asignaciones corresponden a trabajos
    // específicos para clientes y técnicos.  Se utilizarán para
    // vincular el gasto a una ejecución concreta del servicio.
    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();
    final List<TrabajoAsignado> asignaciones = trabajosAsignadosVM.trabajos
        .where((a) => a.activo)
        .toList();
    // Obtener los clientes activos para poder filtrar las asignaciones por cliente.
    final clientesVM = context.read<ClientesViewModel>();
    final List<Cliente> clientes = clientesVM.clientes
        .where((c) => c.activo)
        .toList();
    // Inicializar el cliente seleccionado y la lista de asignaciones por cliente.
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
                    // Selección de cliente y asignación dependiente.
                    // Primero se selecciona el cliente y, si hay asignaciones
                    // para ese cliente, se muestra el selector de asignaciones.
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
                    // Selector del tipo de gasto.  La lista proviene del view model.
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
                    // For a valid expense a date, an amount and a type must be selected.
                    if (date != null &&
                        amount != null &&
                        selectedTypeId.isNotEmpty) {
                      // Determine the selected assignment, if any.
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
                      // Determine the selected client, if any, to fill in company and client ids.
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
                      // Register the expense through the view model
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
  const _ExpenseItem({
    required this.name,
    required this.date,
    required this.amount,
  });
  final String name;
  final String date;
  final double amount;
  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(date),
        trailing: Text(
          '\$${amount.toStringAsFixed(2)}',
          style: const TextStyle(color: Colors.green),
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
