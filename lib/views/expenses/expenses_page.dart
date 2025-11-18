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

/// Model representing an expense record.  Each expense has a
/// description [name], a [date] and an [amount].  The
/// [dateFormatted] getter returns a human‑readable string.
class Expense {
  final String name;
  final DateTime date;
  final double amount;
  Expense({
    required this.name,
    required this.date,
    required this.amount,
  });
  String get dateFormatted =>
      '${date.day}/${date.month}/${date.year}';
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
  });
  final String userName;
  final String role;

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
      context.read<GastosViewModel>().cargarTipos();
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
        return AlertDialog(
          title: const Text('Asignar monto al gasto'),
          content: TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Monto',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = double.tryParse(amountController.text.trim());
                if (value != null) {
                  // Completar el gasto pendiente en el repositorio
                  ExpensesRepository.completeExpense(index, value);
                  // Registrar el gasto en el view model; se utiliza
                  // 'TG001' como tipo de Materiales para los gastos de
                  // materiales pendientes.
                  context.read<GastosViewModel>().agregar(
                    Gasto(
                      fechaGasto: DateTime.now(),
                      monto: value,
                      empresaId: '',
                      idTipoGasto: 'TG001',
                      urlComprobante: '',
                      // Establecemos creador y último actualizador
                      // usando el nombre de usuario.  Esto reemplaza el
                      // campo obsoleto `responsable`.
                      creadoPor: widget.userName,
                      actualizadoPor: widget.userName,
                    ),
                  );
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Monto asignado correctamente.')),
                  );
                }
              },
              child: const Text('Asignar'),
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
          return StatefulBuilder(
            builder: (context, setStateModal) {
              final problems = problemasVM.problemas;
              return AlertDialog(
                title: const Text('Problemas Reportados'),
                content: SizedBox(
                  width: double.maxFinite,
                  child: problems.isEmpty
                      ? const Text('No hay problemas pendientes.')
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
                                  if (p.address != null && p.address!.isNotEmpty)
                                    Text('Dirección: ${p.address!}',
                                        style: const TextStyle(color: Colors.black54)),
                                  // Acciones de ignorar y resolver eliminadas para
                                  // mostrar los problemas únicamente.
                                ],
                              ),
                            );
                          },
                        ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                ],
              );
            },
          );
        },
      );
    } else {
      final List<Problem> myProblems = problemasVM.problemas
          .where((p) => p.reporterName == widget.userName)
          .toList();
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) {
          final titleController = TextEditingController();
          final detailsController = TextEditingController();
          final addressController = TextEditingController();
          final imageController = TextEditingController();
          return StatefulBuilder(
            builder: (context, setStateDialog) {
              return AlertDialog(
                title: const Text('Mis Problemas'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (myProblems.isEmpty)
                        const Text('No hay problemas reportados.')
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
                                    if (p.address != null && p.address!.isNotEmpty)
                                      Text('Dirección: ${p.address!}',
                                          style: const TextStyle(color: Colors.black54)),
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
                          'Reportar nuevo problema',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Título',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: detailsController,
                        decoration: const InputDecoration(
                          labelText: 'Detalles del problema',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: addressController,
                        decoration: const InputDecoration(
                          labelText: 'Dirección (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: imageController,
                        decoration: const InputDecoration(
                          labelText: 'Ruta de imagen (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      final title = titleController.text.trim();
                      final details = detailsController.text.trim();
                      final addr = addressController.text.trim();
                      final img = imageController.text.trim();
                      if (title.isNotEmpty && details.isNotEmpty) {
                        final nuevo = Problem(
                          titulo: title,
                          detalles: details,
                          nombreReportante: widget.userName,
                          rolReportante: widget.role,
                          direccion: addr.isEmpty ? null : addr,
                          rutaImagen: img.isEmpty ? null : img,
                        );
                        problemasVM.agregar(nuevo);
                        Navigator.of(context).pop();
                        // Se omite mostrar SnackBar.  El usuario puede ver el
                        // nuevo problema al volver a abrir la lista.
                      }
                    },
                    child: const Text('Enviar'),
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
              : TipoGasto(id: g.idTipoGasto, codigo: g.idTipoGasto, nombre: g.idTipoGasto, descripcion: ''),
        );
        return Expense(
          name: tipo.nombre,
          date: g.fechaGasto,
          amount: g.monto,
        );
      }),
      ...ExpensesRepository.completed
          .where((m) => m.amount != null)
          .map((m) => Expense(
                name: '${m.type}: ${m.description}',
                date: DateTime.now(),
                amount: m.amount!,
              )),
    ];
    final List<MaterialExpense> pending = ExpensesRepository.pending;
    final bool showPending =
        widget.role == 'PERF_FIN' || widget.role == 'PERF_ADMIN';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gastos'),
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
              'Gastos pendientes',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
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
            'Gastos registrados',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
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
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: const Text('Nuevo Gasto'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Selector del tipo de gasto.  La lista proviene del view model.
                    DropdownButtonFormField<String>(
                      initialValue:
                          selectedTypeId.isNotEmpty ? selectedTypeId : null,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de gasto',
                        border: OutlineInputBorder(),
                      ),
                      items: gastosViewModel.tipos
                          .map((t) => DropdownMenuItem(
                                value: t.id,
                                child: Text(t.nombre),
                              ))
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
                      decoration: const InputDecoration(
                        labelText: 'Descripción (opcional)',
                        border: OutlineInputBorder(),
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
                          decoration: const InputDecoration(
                            labelText: 'Fecha',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today),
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
                          decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Monto',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final amountText = amountController.text.trim();
                    final amount = double.tryParse(amountText);
                    // Se requiere fecha y monto para un gasto válido.
                    if (date != null && amount != null && selectedTypeId.isNotEmpty) {
                      // Registrar el gasto a través del view model
                      context.read<GastosViewModel>().agregar(
                        Gasto(
                          fechaGasto: date!,
                          monto: amount,
                          empresaId: '',
                          idTipoGasto: selectedTypeId,
                          urlComprobante: '',
                          creadoPor: widget.userName,
                          actualizadoPor: widget.userName,
                        ),
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Gasto agregado correctamente.')),
                      );
                    }
                  },
                  child: const Text('Agregar'),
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
        title: Text(name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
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
  const _PendingExpenseItem({
    required this.expense,
    required this.onAssign,
  });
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
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: onAssign,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Asignar monto'),
          ),
        ],
      ),
    );
  }
}