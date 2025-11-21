import 'package:flutter/foundation.dart';

import '../../domain/usecases/trabajos_asignados/obtener_trabajos_asignados.dart';
import '../../domain/usecases/trabajos_asignados/agregar_trabajo_asignado.dart';
import '../../domain/usecases/trabajos_asignados/actualizar_trabajo_asignado.dart';
import '../../domain/usecases/trabajos_asignados/cancelar_trabajo_asignado.dart';
import '../../domain/usecases/trabajos_asignados/buscar_trabajos_asignados.dart';
import '../../models/trabajo_asignado.dart';
import '../../models/actividad.dart';

/// ViewModel para gestionar operaciones sobre trabajos asignados.
class TrabajosAsignadosViewModel extends ChangeNotifier {
  final ObtenerTrabajosAsignados _obtener;
  final AgregarTrabajoAsignado _agregar;
  final ActualizarTrabajoAsignado _actualizar;
  final CancelarTrabajoAsignado _cancelar;
  final BuscarTrabajosAsignados _buscar;

  TrabajosAsignadosViewModel(
    this._obtener,
    this._agregar,
    this._actualizar,
    this._cancelar,
    this._buscar,
  );

  List<TrabajoAsignado> _trabajos = [];
  List<TrabajoAsignado> _filtrados = [];
  bool _cargando = false;

  /// Mapa de actividades por trabajo asignado, utilizado para
  /// calcular métricas locales y mostrar actividades recientes sin
  /// requerir llamadas adicionales a la base de datos.
  final Map<String, List<Actividad>> _actividadesPorTrabajoAsignado = {};

  List<TrabajoAsignado> get trabajos =>
      _filtrados.isEmpty ? _trabajos : _filtrados;
  bool get cargando => _cargando;
  Map<String, List<Actividad>> get actividadesPorTrabajoAsignado =>
      _actividadesPorTrabajoAsignado;

  /// Carga todos los trabajos asignados desde el repositorio y
  /// notifica a los listeners al finalizar.
  Future<void> cargarTrabajosAsignados() async {
    _cargando = true;
    notifyListeners();
    _trabajos = await _obtener();
    _filtrados = [];
    _cargando = false;
    notifyListeners();
  }

  /// Agrega un nuevo trabajo asignado y recarga la lista.
  Future<void> agregar(TrabajoAsignado trabajo) async {
    await _agregar(trabajo);
    await cargarTrabajosAsignados();
  }

  /// Actualiza un trabajo asignado existente y recarga la lista.
  Future<void> actualizar(TrabajoAsignado trabajo) async {
    await _actualizar(trabajo);
    await cargarTrabajosAsignados();
  }

  /// Cancela un trabajo asignado marcándolo como inactivo.
  Future<void> cancelar(String id) async {
    await _cancelar(id);
    await cargarTrabajosAsignados();
  }

  /// Filtra los trabajos asignados por la consulta proporcionada.
  Future<void> buscar(String consulta) async {
    if (consulta.trim().isEmpty) {
      _filtrados = [];
    } else {
      _filtrados = await _buscar(consulta);
    }
    notifyListeners();
  }

  /// Obtiene la lista de actividades registradas localmente para
  /// un trabajo asignado.  Devuelve una lista vacía si no existen.
  List<Actividad> obtenerActividades(String trabajoAsignadoId) {
    return _actividadesPorTrabajoAsignado[trabajoAsignadoId] ?? [];
  }

  /// Agrega una actividad a la lista local del trabajo asignado y
  /// notifica a los listeners.  Este almacenamiento es local y no
  /// persiste en la base de datos.
  void agregarActividad(String trabajoAsignadoId, Actividad actividad) {
    final lista = _actividadesPorTrabajoAsignado.putIfAbsent(
        trabajoAsignadoId, () => []);
    lista.add(actividad);
    notifyListeners();
  }
}