import 'package:flutter/foundation.dart';

import '../../domain/usecases/actividades/obtener_actividades.dart';
import '../../domain/usecases/actividades/obtener_todas_actividades.dart';
import '../../domain/usecases/actividades/obtener_actividades_por_cliente.dart';
import '../../domain/usecases/actividades/agregar_actividad.dart';
import '../../domain/usecases/actividades/actualizar_actividad.dart';
import '../../domain/usecases/actividades/eliminar_actividad.dart';
import '../../models/actividad.dart';

/// ViewModel encargado de gestionar las actividades registradas
/// para trabajos asignados.  Proporciona métodos para cargar
/// actividades desde la base de datos y para agregar nuevas
/// actividades, manteniendo un mapa local indexado por el
/// identificador del trabajo asignado.
class ActividadesViewModel extends ChangeNotifier {
  final ObtenerActividades _obtener;
  final ObtenerTodasActividades _obtenerTodas;
  final ObtenerActividadesPorCliente _obtenerPorCliente;
  final AgregarActividad _agregar;
  final ActualizarActividad _actualizar;
  final EliminarActividad _eliminar;

  ActividadesViewModel(
    this._obtener,
    this._obtenerTodas,
    this._obtenerPorCliente,
    this._agregar,
    this._actualizar,
    this._eliminar,
  );

  /// Mapa de actividades por trabajo asignado.  La clave es el ID
  /// del trabajo asignado y el valor es la lista de actividades
  /// correspondientes.  Este mapa se actualiza cuando se
  /// invoca [cargarActividades] o [agregar].
  final Map<String, List<Actividad>> _actividadesPorAsignacion = {};

  Map<String, List<Actividad>> get actividadesPorAsignacion =>
      _actividadesPorAsignacion;

  /// Indica si se está cargando información desde la base de datos.
  bool _cargando = false;
  bool get cargando => _cargando;

  /// Devuelve la lista de actividades para un trabajo asignado.  Si no
  /// se han cargado actividades para este ID devuelve una lista
  /// vacía.  Este método no consulta la base de datos; para
  /// refrescar los datos utilice [cargarActividades].
  List<Actividad> obtenerActividades(String trabajoAsignadoId) {
    return _actividadesPorAsignacion[trabajoAsignadoId] ?? [];
  }

  /// Carga las actividades desde el repositorio para el trabajo
  /// asignado especificado.  Actualiza el mapa local y notifica a
  /// los escuchas.  Mientras se cargan los datos se establece
  /// [_cargando] a true.
  Future<void> cargarActividades(
    String trabajoAsignadoId,
    String empresaId,
  ) async {
    _cargando = true;
    notifyListeners();

    final actividades = await _obtener.call(trabajoAsignadoId, empresaId);

    _actividadesPorAsignacion[trabajoAsignadoId] = actividades;
    _cargando = false;
    notifyListeners();
    _actividadesPorAsignacion[trabajoAsignadoId] = actividades;
    _cargando = false;
    notifyListeners();
  }

  /// Carga las actividades filtradas por trabajo y cliente.
  /// Se almacena en el mapa bajo la clave [trabajoAsignadoKey] para que
  /// los widgets suscritos a esa key (como JobActivitiesPage) reciban la actualización.
  Future<void> cargarActividadesPorCliente(
    String trabajoId,
    String clienteId,
    String empresaId,
    String trabajoAsignadoKey,
  ) async {
    _cargando = true;
    notifyListeners();

    final actividades = await _obtenerPorCliente.call(
      trabajoId,
      clienteId,
      empresaId,
    );

    _actividadesPorAsignacion[trabajoAsignadoKey] = actividades;
    _cargando = false;
    notifyListeners();
  }

  /// Agrega una nueva actividad al repositorio y actualiza la lista
  /// local para el trabajo asignado correspondiente.  Tras
  /// persistir la actividad se recargan las actividades de ese
  /// trabajo asignado para reflejar la nueva entrada.
  Future<void> agregar(Actividad actividad) async {
    await _agregar.call(actividad);
    // Recargar actividades para el trabajo asignado
    await cargarActividades(actividad.trabajoAsignadoId, actividad.empresaId);
  }

  /// Actualiza una actividad existente y recarga la lista.
  Future<void> actualizar(Actividad actividad) async {
    await _actualizar.call(actividad);
    await cargarActividades(actividad.trabajoAsignadoId, actividad.empresaId);
  }

  /// Elimina una actividad por su ID y recarga la lista.
  Future<void> eliminar(
    String id,
    String trabajoAsignadoId,
    String empresaId,
  ) async {
    await _eliminar.call(id);
    await cargarActividades(trabajoAsignadoId, empresaId);
  }

  /// Carga todas las actividades de la empresa y actualiza el mapa local.
  /// Esto es útil para calcular métricas globales.
  Future<void> cargarTodasActividades(String empresaId) async {
    _cargando = true;
    notifyListeners();

    final actividades = await _obtenerTodas.call(empresaId);

    // Organizar las actividades en el mapa por trabajoAsignadoId
    for (final actividad in actividades) {
      if (_actividadesPorAsignacion.containsKey(actividad.trabajoAsignadoId)) {
        final lista = _actividadesPorAsignacion[actividad.trabajoAsignadoId]!;
        if (!lista.any((a) => a.id == actividad.id)) {
          lista.add(actividad);
        }
      } else {
        _actividadesPorAsignacion[actividad.trabajoAsignadoId] = [actividad];
      }
    }

    _cargando = false;
    notifyListeners();
  }

  /// Limpia el estado del ViewModel.
  void limpiar() {
    _actividadesPorAsignacion.clear();
    _cargando = false;
    notifyListeners();
  }
}
