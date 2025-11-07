import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/widgets/cliente_form.dart';

/// Form page for creating a new client or editing an existing one.
/// If [client] is null a new client will be created; otherwise
/// the existing record will be updated.  Upon save the page
/// pops back to the previous screen.
class ClientEditPage extends StatefulWidget {
  const ClientEditPage({
    super.key,
    this.client,
  });
  final Cliente? client;

  @override
  State<ClientEditPage> createState() => _ClientEditPageState();
}

class _ClientEditPageState extends State<ClientEditPage> {
  // Los controladores y el formKey se han movido al widget ClienteForm.

  @override
  void initState() {
    super.initState();
    // No inicializar controladores aquí; son gestionados por ClienteForm.
  }

  @override
  void dispose() {
    // No se eliminan controladores aquí; son gestionados por ClienteForm.
    super.dispose();
  }

  // Eliminado el método _save, ya que ClienteForm gestiona la operación de guardado.

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.client != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar cliente' : 'Nuevo cliente')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ClienteForm(
              initial: widget.client,
              onSave: (cliente) {
                final clientesVM = context.read<ClientesViewModel>();
                if (widget.client == null) {
                  clientesVM.agregar(cliente);
                } else {
                  clientesVM.actualizar(cliente);
                }
                Navigator.of(context).pop();
              },
            ),
          ),
        ),
      ),
    );
  }
}