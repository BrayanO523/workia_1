import 'package:flutter/material.dart';
import '../models/cliente.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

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
  // Coordenada seleccionada para la ubicación del cliente.  Se actualiza
  // cuando el usuario toca el mapa.
  LatLng? _selectedLatLng;

  /// Ubicación actual del dispositivo.  Se obtiene al inicializar el
  /// formulario si se conceden permisos de localización.  Sirve para
  /// centrar el mapa en la posición GPS del teléfono cuando no se
  /// ha seleccionado ninguna coordenada manualmente.
  LatLng? _currentLocation;

  /// Determina la ubicación actual solicitando los permisos de
  /// geolocalización al usuario si aún no han sido concedidos.  Si
  /// se obtiene una posición válida se actualiza [_currentLocation].
  Future<void> _determineCurrentPosition() async {
    try {
      // Verificar si el servicio de ubicación está habilitado.
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        // Los permisos están denegados permanentemente.
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
      });
    } catch (_) {
      // Ignorar errores de geolocalización
    }
  }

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
    // Inicializar la posición seleccionada a partir de las coordenadas
    // iniciales del cliente, si existen.
    if (c?.lat != null && c?.lng != null) {
      _selectedLatLng = LatLng(c!.lat!, c.lng!);
    }
    // Obtener la ubicación actual del dispositivo de forma asincrónica.
    _determineCurrentPosition();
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
      // Tomar la latitud/longitud seleccionada desde el mapa si
      // existe; de lo contrario intentar parsear los valores de los
      // controladores en caso de que se hayan inicializado.
      lat: _selectedLatLng?.latitude ??
          (_latController.text.trim().isNotEmpty
              ? double.tryParse(_latController.text.trim())
              : null),
      lng: _selectedLatLng?.longitude ??
          (_lngController.text.trim().isNotEmpty
              ? double.tryParse(_lngController.text.trim())
              : null),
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
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _razonController,
              decoration: const InputDecoration(
                labelText: 'Razón social',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contactController,
              decoration: const InputDecoration(
                labelText: 'Persona de contacto',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Teléfono',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Correo',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Dirección',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            // Mapa interactivo para seleccionar la ubicación del cliente.  Al tocar
            // el mapa se actualiza la posición seleccionada y se muestran las
            // coordenadas debajo.  Si no se ha seleccionado ninguna
            // coordenada se usa una ubicación por defecto.
            SizedBox(
              height: 220,
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _selectedLatLng ??
                      _currentLocation ?? const LatLng(14.0, -90.0),
                  zoom: 12,
                ),
                onTap: (LatLng pos) {
                  setState(() {
                    _selectedLatLng = pos;
                    // Actualizar los controladores ocultos para lat/lng
                    _latController.text = pos.latitude.toString();
                    _lngController.text = pos.longitude.toString();
                  });
                },
                markers: _selectedLatLng != null
                    ? {
                        Marker(
                          markerId: const MarkerId('selected_location'),
                          position: _selectedLatLng!,
                        ),
                      }
                    : {},
                myLocationButtonEnabled: true,
                // Mostrar la ubicación actual del dispositivo con el icono de
                // punto azul.  Esto permite al usuario orientarse en el
                // mapa y seleccionar ubicaciones cercanas.
                myLocationEnabled: true,
                zoomControlsEnabled: true,
              ),
            ),
            const SizedBox(height: 8),
            if (_selectedLatLng != null)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lat: ${_selectedLatLng!.latitude.toStringAsFixed(6)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        'Lng: ${_selectedLatLng!.longitude.toStringAsFixed(6)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  // Botón para quitar la ubicación seleccionada
                  IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: 'Quitar ubicación',
                    onPressed: () {
                      setState(() {
                        _selectedLatLng = null;
                        _latController.text = '';
                        _lngController.text = '';
                      });
                    },
                  ),
                ],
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