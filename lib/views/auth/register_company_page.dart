import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:anubis_gpt_logo/presentation/viewmodels/empresa_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/models/empresa.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

class RegisterCompanyPage extends StatefulWidget {
  final Usuario usuario;
  final String password;

  const RegisterCompanyPage({
    super.key,
    required this.usuario,
    required this.password,
  });

  @override
  State<RegisterCompanyPage> createState() => _RegisterCompanyPageState();
}

class _RegisterCompanyPageState extends State<RegisterCompanyPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _nombreComercialController = TextEditingController();
  final _razonSocialController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _emailController = TextEditingController();
  final _searchController = TextEditingController();

  bool _isLoading = false;
  String? _error;
  LatLng? _selectedLatLng;
  LatLng? _currentLocation;

  @override
  void initState() {
    super.initState();
    _determineCurrentPosition();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _nombreComercialController.dispose();
    _razonSocialController.dispose();
    _telefonoController.dispose();
    _direccionController.dispose();
    _emailController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Genera un ID legible para la empresa basado en el nombre
  /// Formato: EMP_NOMBRE_EMPRESA (en mayúsculas, sin espacios ni caracteres especiales)
  String _generateCompanyId(String nombre) {
    if (nombre.isEmpty) return 'EMP_NUEVA_EMPRESA';

    // Convertir a mayúsculas y reemplazar espacios por guiones bajos
    String id = nombre.toUpperCase();

    // Remover acentos y caracteres especiales
    id = id
        .replaceAll(RegExp(r'[ÁÀÄÂ]'), 'A')
        .replaceAll(RegExp(r'[ÉÈËÊ]'), 'E')
        .replaceAll(RegExp(r'[ÍÌÏÎ]'), 'I')
        .replaceAll(RegExp(r'[ÓÒÖÔ]'), 'O')
        .replaceAll(RegExp(r'[ÚÙÜÛ]'), 'U')
        .replaceAll(RegExp(r'[Ñ]'), 'N');

    // Mantener solo letras, números y espacios
    id = id.replaceAll(RegExp(r'[^A-Z0-9\s]'), '');

    // Reemplazar espacios múltiples por uno solo
    id = id.replaceAll(RegExp(r'\s+'), ' ');

    // Reemplazar espacios por guiones bajos
    id = id.replaceAll(' ', '_');

    // Agregar prefijo
    return 'EMP_$id';
  }

  Future<void> _determineCurrentPosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
      });
    } catch (e) {
      debugPrint('Error getting location: $e');
    }
  }

  Future<void> _openMapModal() async {
    await _determineCurrentPosition();
    LatLng? modalSelected = _selectedLatLng;
    GoogleMapController? mapController;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateModal) {
            List<geocoding.Location> suggestions = [];

            Future<void> searchAddress() async {
              final query = _searchController.text.trim();
              if (query.isEmpty) {
                setStateModal(() => suggestions = []);
                return;
              }
              try {
                final result = await geocoding.locationFromAddress(query);
                setStateModal(() => suggestions = result);
              } catch (_) {
                setStateModal(() => suggestions = []);
              }
            }

            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.6,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)!.selectLocationTitle,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: AppLocalizations.of(
                                  context,
                                )!.searchAddressHint,
                                prefixIcon: const Icon(Icons.search),
                                border: const OutlineInputBorder(),
                              ),
                              onSubmitted: (_) => searchAddress(),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.search),
                            tooltip: AppLocalizations.of(
                              context,
                            )!.searchTooltip,
                            onPressed: searchAddress,
                          ),
                        ],
                      ),
                    ),
                    if (suggestions.isNotEmpty)
                      Expanded(
                        child: ListView.builder(
                          itemCount: suggestions.length,
                          itemBuilder: (context, index) {
                            final loc = suggestions[index];
                            return ListTile(
                              leading: const Icon(Icons.location_on),
                              title: Text(
                                'Lat: ${loc.latitude.toStringAsFixed(5)}, Lng: ${loc.longitude.toStringAsFixed(5)}',
                              ),
                              onTap: () {
                                final pos = LatLng(loc.latitude, loc.longitude);
                                setStateModal(() {
                                  modalSelected = pos;
                                  suggestions = [];
                                  _searchController.clear();
                                });
                                mapController?.animateCamera(
                                  CameraUpdate.newLatLng(pos),
                                );
                              },
                            );
                          },
                        ),
                      )
                    else
                      Expanded(
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target:
                                modalSelected ??
                                _currentLocation ??
                                const LatLng(14.0, -90.0),
                            zoom: 15,
                          ),
                          onMapCreated: (ctrl) => mapController = ctrl,
                          myLocationEnabled: true,
                          myLocationButtonEnabled: true,
                          zoomControlsEnabled: true,
                          markers: modalSelected != null
                              ? {
                                  Marker(
                                    markerId: const MarkerId(
                                      'selected_location',
                                    ),
                                    position: modalSelected!,
                                  ),
                                }
                              : {},
                          onTap: (pos) {
                            setStateModal(() => modalSelected = pos);
                          },
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setStateModal(() => modalSelected = null);
                              },
                              child: Text(
                                AppLocalizations.of(context)!.clearButton,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() => _selectedLatLng = modalSelected);
                                Navigator.of(context).pop();
                              },
                              child: Text(
                                AppLocalizations.of(context)!.saveButton,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final empresaVM = context.read<EmpresaViewModel>();
    final usuariosVM = context.read<UsuariosViewModel>();

    try {
      // Generar ID legible para la empresa
      final empresaId = _generateCompanyId(_nombreController.text.trim());

      // Crear empresa con ID personalizado
      final nuevaEmpresa = Empresa(
        id: empresaId,
        nombre: _nombreController.text.trim(),
        nombreComercial: _nombreComercialController.text.trim(),
        razonSocial: _razonSocialController.text.trim(),
        telefono: _telefonoController.text.trim(),
        direccion: _direccionController.text.trim(),
        email: _emailController.text.trim(),
        latitud: _selectedLatLng?.latitude,
        longitud: _selectedLatLng?.longitude,
        creadoPor: 'USR_ADMIN',
        actualizadoPor: 'USR_ADMIN',
        activo: true,
        fechaCreacion: DateTime.now(),
        fechaActualizacion: DateTime.now(),
      );

      await empresaVM.agregar(nuevaEmpresa);

      // Actualizar usuario con empresaId
      final usuarioFinal = widget.usuario.copyWith(idEmpresa: empresaId);

      // Crear usuario
      await usuariosVM.agregar(usuarioFinal, widget.password);

      if (!mounted) return;

      context.go('/login');
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.accountCreatedSuccessMessage,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.registerCompanyTitle),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.companyDataTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nombreController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.nameLabel,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => v?.isEmpty == true
                          ? AppLocalizations.of(context)!.requiredError
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nombreComercialController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(
                          context,
                        )!.commercialNameLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _razonSocialController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(
                          context,
                        )!.socialReasonLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _telefonoController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.phoneLabel,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _direccionController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.addressLabel,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(
                          context,
                        )!.companyEmailLabel,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openMapModal,
                      icon: const Icon(Icons.location_on_outlined),
                      label: Text(
                        _selectedLatLng == null
                            ? AppLocalizations.of(context)!.selectLocationTitle
                            : '${AppLocalizations.of(context)!.locationPrefix}${_selectedLatLng!.latitude.toStringAsFixed(5)}, ${_selectedLatLng!.longitude.toStringAsFixed(5)}',
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      child: _isLoading
                          ? const CircularProgressIndicator()
                          : Text(
                              AppLocalizations.of(
                                context,
                              )!.registerAndFinishButton,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
