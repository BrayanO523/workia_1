import 'package:flutter/foundation.dart';

import '../../domain/usecases/trabajos/obtener_trabajos.dart';
import '../../domain/usecases/trabajos/agregar_trabajo.dart';
import '../../domain/usecases/trabajos/actualizar_trabajo.dart';
import '../../domain/usecases/trabajos/cancelar_trabajo.dart';
import '../../domain/usecases/trabajos/buscar_trabajos.dart';
import '../../models/job.dart';
import '../../models/actividad.dart';

/// ViewModel para gestionar operaciones sobre trabajos.
class TrabajosViewModel extends ChangeNotifier {
  final ObtenerTrabajos _obtenerTrabajos;
  final AgregarTrabajo _agregarTrabajo;
  final ActualizarTrabajo _actualizarTrabajo;
  final CancelarTrabajo _cancelarTrabajo;
  final BuscarTrabajos _buscarTrabajos;

  // Mapa para almacenar las actividades asociadas a cada trabajo en
  // memoria.  La clave es el ID del trabajo y el valor es una lista de
  // actividades registradas.  Almacena información local sin
  // persistencia; en una implementación real esto se guardaría en
  // Firebase u otra base de datos.
  final Map<String, List<Actividad>> _actividadesPorTrabajo = {};

  /// Mapa público de actividades por trabajo.
  ///
  /// Este getter expone el mapa interno [_actividadesPorTrabajo] para que
  /// otras capas (páginas o widgets) puedan iterar sobre las actividades
  /// registradas de todos los trabajos.  Se utiliza en la agenda para
  /// calcular métricas como el total de horas trabajadas.  Al acceder
  /// directamente al mapa no se realizan copias; sin embargo, es sólo
  /// lectura por conveniencia.  Para modificar la lista de actividades
  /// utilice [agregarActividad].
  Map<String, List<Actividad>> get actividadesPorTrabajo =>
      _actividadesPorTrabajo;

  TrabajosViewModel(
    this._obtenerTrabajos,
    this._agregarTrabajo,
    this._actualizarTrabajo,
    this._cancelarTrabajo,
    this._buscarTrabajos,
  );

  List<Trabajo> _trabajos = [];
  List<Trabajo> _filtrados = [];
  bool _cargando = false;

  List<Trabajo> get trabajos => _filtrados.isEmpty ? _trabajos : _filtrados;
  bool get cargando => _cargando;

  Future<void> cargarTrabajos(String empresaId) async {
    _cargando = true;
    notifyListeners();
    _trabajos = await _obtenerTrabajos(empresaId);
    _filtrados = [];
    _cargando = false;
    notifyListeners();
  }

  Future<void> agregar(Trabajo trabajo) async {
    await _agregarTrabajo(trabajo);
    await cargarTrabajos(trabajo.empresaId);
  }

  Future<void> actualizar(Trabajo trabajo) async {
    await _actualizarTrabajo(trabajo);
    await cargarTrabajos(trabajo.empresaId);
  }

  Future<void> cancelar(String id, String empresaId) async {
    await _cancelarTrabajo(id);
    await cargarTrabajos(empresaId);
  }

  Future<void> buscar(String query, String empresaId) async {
    if (query.trim().isEmpty) {
      _filtrados = [];
    } else {
      _filtrados = await _buscarTrabajos(query, empresaId);
    }
    notifyListeners();
  }

  /// Agrega una actividad a la lista de un trabajo y notifica a los
  /// escuchas.  Si no hay una lista previa se crea una nueva.
  void agregarActividad(String trabajoId, Actividad actividad) {
    final lista = _actividadesPorTrabajo.putIfAbsent(trabajoId, () => []);
    lista.add(actividad);
    notifyListeners();
  }
}
