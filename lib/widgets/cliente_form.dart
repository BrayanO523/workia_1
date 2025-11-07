import 'package:flutter/material.dart';
import '../models/cliente.dart';

/// Formulario reutilizable para crear o editar clientes.
///
/// Este widget encapsula los campos de entrada y la validación para
/// un cliente.  Se puede utilizar tanto en una página completa
/// como dentro de un diálogo.  Si se proporciona [initial], los
/// campos se inicializan con sus valores; de lo contrario se
/// muestran vacíos para crear un nuevo registro.  Al pulsar
/// "Guardar", se ejecuta [onSave] con la nueva instancia de
/// [Cliente].
class ClienteForm extends StatefulWidget {
  const ClienteForm({
    super.key,
    this.initial,
    required this.onSave,
  });

  final Cliente? initial;
  final void Function(Cliente) onSave;

  @override
  State<ClienteForm> createState() => _ClienteFormState();
}

class _ClienteFormState extends State<ClienteForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _razonController;
  late TextEditingController _contactController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _latController;
  late TextEditingController _lngController;
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    _nameController = TextEditingController(text: c?.nombre ?? '');
    _razonController = TextEditingController(text: c?.razonSocial ?? '');
    _contactController = TextEditingController(text: c?.personaContacto ?? '');
    _phoneController = TextEditingController(text: c?.telefono ?? '');
    _emailController = TextEditingController(text: c?.correo ?? '');
    _addressController = TextEditingController(text: c?.direccion ?? '');
    _isActive = c?.activo ?? true;
    _latController = TextEditingController(
        text: c?.lat != null ? c!.lat.toString() : '');
    _lngController = TextEditingController(
        text: c?.lng != null ? c!.lng.toString() : '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _razonController.dispose();
    _contactController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final newClient = Cliente(
      id: widget.initial?.id ?? '',
      nombre: _nameController.text.trim(),
      razonSocial: _razonController.text.trim(),
      personaContacto: _contactController.text.trim(),
      telefono: _phoneController.text.trim(),
      correo: _emailController.text.trim(),
      direccion: _addressController.text.trim(),
      activo: _isActive,
      lat: _latController.text.trim().isNotEmpty
          ? double.tryParse(_latController.text.trim())
          : null,
      lng: _lngController.text.trim().isNotEmpty
          ? double.tryParse(_lngController.text.trim())
          : null,
    );
    widget.onSave(newClient);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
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
              controller: _razonController,
              decoration: const InputDecoration(
                labelText: 'Razón social',
                prefixIcon: Icon(Icons.business),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contactController,
              decoration: const InputDecoration(
                labelText: 'Persona de contacto',
                prefixIcon: Icon(Icons.person_outline),
              ),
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
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Correo',
                prefixIcon: Icon(Icons.email),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Dirección',
                prefixIcon: Icon(Icons.location_on),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _latController,
              decoration: const InputDecoration(
                labelText: 'Latitud (opcional)',
                prefixIcon: Icon(Icons.my_location),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lngController,
              decoration: const InputDecoration(
                labelText: 'Longitud (opcional)',
                prefixIcon: Icon(Icons.my_location),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _handleSave,
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}