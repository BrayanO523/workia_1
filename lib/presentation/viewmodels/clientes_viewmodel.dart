import 'package:flutter/foundation.dart';

import '../../domain/usecases/clientes/obtener_clientes.dart';
import '../../domain/usecases/clientes/agregar_cliente.dart';
import '../../domain/usecases/clientes/actualizar_cliente.dart';
import '../../domain/usecases/clientes/inactivar_cliente.dart';
import '../../domain/usecases/clientes/buscar_clientes.dart';
import '../../models/cliente.dart';

/// ViewModel para gestionar el listado y operaciones sobre clientes.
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
  bool _buscando = false;

  List<Cliente> get clientes => _buscando ? _filtrados : _clientes;
  bool get cargando => _cargando;

  /// Carga la lista de clientes invocando el caso de uso correspondiente.
  Future<void> cargarClientes(String empresaId) async {
    _cargando = true;
    notifyListeners();
    final todos = await _obtenerClientes(empresaId);
    _clientes = todos.where((c) => c.activo).toList();
    _filtrados = [];
    _buscando = false;
    _cargando = false;
    notifyListeners();
  }

  /// Agrega un nuevo cliente y recarga la lista principal.
  Future<void> agregar(Cliente cliente) async {
    await _agregarCliente(cliente);
    await cargarClientes(cliente.empresaId);
  }

  /// Actualiza un cliente existente y recarga la lista principal.
  Future<void> actualizar(Cliente cliente) async {
    await _actualizarCliente(cliente);
    await cargarClientes(cliente.empresaId);
  }

  /// Inactiva lógicamente un cliente por id y recarga la lista.
  Future<void> eliminar(String id, String empresaId, String userId) async {
    await _inactivarCliente(id, userId);
    await cargarClientes(empresaId);
  }

  /// Filtra la lista de clientes en función de la [consulta].
  Future<void> buscar(String consulta, String empresaId) async {
    if (consulta.trim().isEmpty) {
      _filtrados = [];
      _buscando = false;
    } else {
      _buscando = true;
      _filtrados = await _buscarClientes(consulta, empresaId);
    }
    notifyListeners();
  }

  /// Limpia el estado del ViewModel.
  void limpiar() {
    _clientes = [];
    _filtrados = [];
    _cargando = false;
    _buscando = false;
    notifyListeners();
  }
}
