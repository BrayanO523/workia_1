import 'package:flutter/material.dart';
import '../models/usuario.dart';

/// Formulario reutilizable para editar usuarios existentes.
///
/// Presenta campos para nombre, correo, teléfono y selección de
/// perfil.  Al pulsar "Guardar" se llama a [onSave] con la
/// instancia de [Usuario] modificada.  Este formulario no
/// permite modificar la contraseña ni el estado de activación.
class UsuarioForm extends StatefulWidget {
  const UsuarioForm({
    super.key,
    required this.initial,
    required this.onSave,
  });

  final Usuario initial;
  final void Function(Usuario) onSave;

  @override
  State<UsuarioForm> createState() => _UsuarioFormState();
}

class _UsuarioFormState extends State<UsuarioForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late String _role;

  @override
  void initState() {
    super.initState();
    final u = widget.initial;
    _nameController = TextEditingController(text: u.nombre);
    _emailController = TextEditingController(text: u.email);
    _phoneController = TextEditingController(text: u.telefono);
    _role = u.perfilId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final updated = Usuario(
      id: widget.initial.id,
      nombre: _nameController.text.trim(),
      email: _emailController.text.trim(),
      telefono: _phoneController.text.trim(),
      activo: widget.initial.activo,
      idEmpresa: widget.initial.idEmpresa,
      perfilId: _role,
    );
    widget.onSave(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nombre',
              prefixIcon: Icon(Icons.person),
            ),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Requerido' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Correo',
              prefixIcon: Icon(Icons.email),
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (value) =>
                value != null && value.contains('@') ? null : 'Correo inválido',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            decoration: const InputDecoration(
              labelText: 'Teléfono',
              prefixIcon: Icon(Icons.phone),
            ),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _role,
            decoration: const InputDecoration(
              labelText: 'Perfil',
              prefixIcon: Icon(Icons.badge),
            ),
            items: const [
              DropdownMenuItem(
                value: 'PERF_ADMIN',
                child: Text('Administrador'),
              ),
              DropdownMenuItem(
                value: 'PERF_FIN',
                child: Text('Finanzas'),
              ),
              DropdownMenuItem(
                value: 'PERF_TEC',
                child: Text('Técnico'),
              ),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() => _role = val);
              }
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _handleSave,
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}