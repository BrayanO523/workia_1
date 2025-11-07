import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/models/empresa.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/empresa_viewmodel.dart';

/// Settings page allowing an administrator to configure company
/// information.  Fields are static in this example and not bound to
/// persistent storage.
class ConfigPage extends StatefulWidget {
  const ConfigPage({
    super.key,
    required this.userName,
    required this.role,
  });
  final String userName;
  final String role;

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  late TextEditingController _companyNameController;
  late TextEditingController _legalNameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _emailController;
  late TextEditingController _logoUrlController;
  // Temporarily holds the last saved company information for display.
  Empresa? _savedCompany;

  /// Compute the initials of the current user's name.
  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _legalNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _logoUrlController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Obtener la empresa actual desde el view model.  Esto se realiza
    // después del primer frame para acceder al contexto.  Primero
    // inicializamos los controladores y luego cargamos la empresa
    // actual del view model.
    _companyNameController = TextEditingController();
    _legalNameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _emailController = TextEditingController();
    _logoUrlController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // cargar la empresa desde el repositorio a través del view model
      final empresaViewModel = context.read<EmpresaViewModel>();
      if (empresaViewModel.empresa == null) {
        await empresaViewModel.cargarEmpresa();
      }
      final empresa = empresaViewModel.empresa;
      _companyNameController.text = empresa?.nombreComercial ?? '';
      _legalNameController.text = empresa?.razonSocial ?? '';
      _phoneController.text = empresa?.telefono ?? '';
      _addressController.text = empresa?.direccion ?? '';
      _emailController.text = empresa?.email ?? '';
      _logoUrlController.text = empresa?.logoUrl ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Display a more descriptive title for company details
        title: const Text('Datos de la Empresa'),
        actions: [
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Datos de la Empresa',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _companyNameController,
              label: 'Nombre Comercial',
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _legalNameController,
              label: 'Razón Social',
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _phoneController,
              label: 'Teléfono',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _addressController,
              label: 'Dirección',
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _emailController,
              label: 'Correo Electrónico',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _logoUrlController,
              label: 'URL del Logo',
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
            child: ElevatedButton(
                onPressed: () async {
                  // Capturar Navigator/ScaffoldMessenger y ViewModel al inicio para no usar context después de await
                  final empresaVM = context.read<EmpresaViewModel>();
                  final scaffoldMessenger = ScaffoldMessenger.of(context);
                  // Recopilar valores y actualizar la empresa a través del view model.
                  final Empresa nuevaEmpresa = Empresa(
                    id: empresaVM.empresa?.id ?? '',
                    nombreComercial: _companyNameController.text.trim(),
                    razonSocial: _legalNameController.text.trim(),
                    telefono: _phoneController.text.trim(),
                    direccion: _addressController.text.trim(),
                    email: _emailController.text.trim(),
                    logoUrl: _logoUrlController.text.trim(),
                  );
                  // Guardar usando el view model y esperar a que finalice
                  await empresaVM.guardar(nuevaEmpresa);
                  if (!mounted) return;
                  // Actualizar estado local y mostrar mensaje
                  setState(() {
                    _savedCompany = nuevaEmpresa;
                  });
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(content: Text('Datos guardados')),
                  );
                },
                child: const Text('Guardar Cambios'),
              ),
            ),
            if (_savedCompany != null) ...[
              const SizedBox(height: 24),
              const Text(
                'Datos Guardados',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nombre Comercial: ${_savedCompany!.nombreComercial}'),
                      const SizedBox(height: 4),
                      Text('Razón Social: ${_savedCompany!.razonSocial}'),
                      const SizedBox(height: 4),
                      Text('Teléfono: ${_savedCompany!.telefono}'),
                      const SizedBox(height: 4),
                      Text('Dirección: ${_savedCompany!.direccion}'),
                      const SizedBox(height: 4),
                      Text('Correo: ${_savedCompany!.email}'),
                      if (_savedCompany!.logoUrl.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('Logo URL: ${_savedCompany!.logoUrl}'),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}