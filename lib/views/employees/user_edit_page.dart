import 'package:flutter/material.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/widgets/usuario_form.dart';

/// A form page for editing or deleting an existing user.  The
/// page receives a [Usuario] and a [UsersController] to apply
/// modifications.  Changing the password is not implemented
/// here but could be added similarly to other fields.
class UserEditPage extends StatefulWidget {
  const UserEditPage({
    super.key,
    required this.user,
  });
  final Usuario user;

  @override
  State<UserEditPage> createState() => _UserEditPageState();
}

class _UserEditPageState extends State<UserEditPage> {
  // El formulario se extrae a UsuarioForm; los controladores se gestionan ahí.

  @override
  void initState() {
    super.initState();
    // No inicializar controladores aquí; serán gestionados por UsuarioForm.
  }

  @override
  void dispose() {
    // Controladores gestionados por UsuarioForm.
    super.dispose();
  }

  // Eliminado el método _save; UsuarioForm maneja la lógica de guardado.

  void _delete() async {
    // Capturar el ViewModel y el Navigator antes de mostrar el diálogo
    final usuariosVM = context.read<UsuariosViewModel>();
    final navigator = Navigator.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar usuario'),
          content: const Text(
              '¿Está seguro de que desea eliminar este usuario?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
    // Verificar que el estado sigue montado antes de continuar
    if (!mounted) return;
    if (confirm ?? false) {
      await usuariosVM.inactivar(widget.user.id);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar usuario')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  UsuarioForm(
                    initial: widget.user,
                    onSave: (usuario) {
                      final usuariosVM = context.read<UsuariosViewModel>();
                      usuariosVM.actualizar(usuario);
                      Navigator.of(context).pop();
                    },
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _delete,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: const Text('Eliminar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}