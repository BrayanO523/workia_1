import 'package:flutter/foundation.dart';

import '../../domain/usecases/clientes/obtener_clientes.dart';
import '../../domain/usecases/clientes/agregar_cliente.dart';
import '../../domain/usecases/clientes/actualizar_cliente.dart';
import '../../domain/usecases/clientes/inactivar_cliente.dart';
import '../../domain/usecases/clientes/buscar_clientes.dart';
import '../../models/cliente.dart';

/// ViewModel para gestionar el listado y operaciones sobre clientes.
///
/// Esta clase utiliza casos de uso de la capa de dominio para
/// recuperar y modificar clientes.  Expone el estado a la
/// interfaz de usuario a través de propiedades observables y
/// notifica a los escuchadores mediante [notifyListeners] cuando
/// se producen cambios.
class ClientesViewModel extends ChangeNotifier {
  final ObtenerClientes _obtenerClientes;
  final AgregarCliente _agregarCliente;
  final ActualizarCliente _actualizarCliente;
  final InactivarCliente _inactivarCliente;
  final BuscarClientes _buscarClientes;

  ClientesViewModel(
    this._obtenerClientes,
    this._agregarCliente,
    this._actualizarCliente,
    this._inactivarCliente,
    this._buscarClientes,
  );

  /// Lista completa de clientes recuperados.
  List<Cliente> _clientes = [];

  /// Lista filtrada de clientes según una búsqueda.
  List<Cliente> _filtrados = [];

  /// Indica si el modelo se encuentra cargando datos.
  bool _cargando = false;

  List<Cliente> get clientes => _filtrados.isEmpty ? _clientes : _filtrados;
  bool get cargando => _cargando;

  /// Carga la lista de clientes invocando el caso de uso
  /// correspondiente.  Establece [_cargando] para notificar a la
  /// vista cuando se inicia y finaliza la carga.
  Future<void> cargarClientes() async {
    _cargando = true;
    notifyListeners();
    _clientes = await _obtenerClientes();
    _filtrados = [];
    _cargando = false;
    notifyListeners();
  }

  /// Agrega un nuevo cliente y recarga la lista principal.
  Future<void> agregar(Cliente cliente) async {
    await _agregarCliente(cliente);
    await cargarClientes();
  }

  /// Actualiza un cliente existente y recarga la lista principal.
  Future<void> actualizar(Cliente cliente) async {
    await _actualizarCliente(cliente);
    await cargarClientes();
  }

  /// Inactiva lógicamente un cliente por id y recarga la lista.
  Future<void> eliminar(String id) async {
    await _inactivarCliente(id);
    await cargarClientes();
  }

  /// Filtra la lista de clientes en función de la [consulta].
  /// Si la consulta está vacía, se muestra la lista completa.
  Future<void> buscar(String consulta) async {
    if (consulta.trim().isEmpty) {
      _filtrados = [];
    } else {
      _filtrados = await _buscarClientes(consulta);
    }
    notifyListeners();
  }
}