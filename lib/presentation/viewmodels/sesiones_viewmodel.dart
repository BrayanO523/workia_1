import 'dart:async';
import 'package:flutter/material.dart';
import 'package:workia/domain/repositories/sesion_trabajo_repository.dart';
import 'package:workia/models/sesion_trabajo.dart';

class SesionesViewModel extends ChangeNotifier {
  final SesionTrabajoRepository _repository;

  List<SesionTrabajo> _sesiones = [];
  bool _isLoading = false;

  List<SesionTrabajo> get sesiones => _sesiones;
  bool get isLoading => _isLoading;

  SesionesViewModel({required SesionTrabajoRepository repository})
    : _repository = repository;

  // Mapa para acceso rápido a la sesión activa de cada técnicos
  // Key: tecnicoId, Value: SesionTrabajo (activa)
  final Map<String, SesionTrabajo> _activeSessions = {};

  bool isSessionActiveFor(String tecnicoId) {
    return _activeSessions.containsKey(tecnicoId);
  }

  SesionTrabajo? getActiveSessionFor(String tecnicoId) {
    return _activeSessions[tecnicoId];
  }

  StreamSubscription? _subscription;

  /// Cargar sesiones y escuchar cambios en tiempo real
  void init(String trabajoAsignadoId) {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _subscription = _repository.getSesionesPorAsignacion(trabajoAsignadoId).listen((
      data,
    ) {
      print('DEBUG: Sesiones cargadas: ${data.length}');
      for (var s in data) {
        print(
          'DEBUG: Sesion cargada: ID="${s.id}", Tecnico="${s.tecnicoId}", Fin="${s.fin}"',
        );
      }
      _sesiones = data;
      _updateActiveSessions();
      _isLoading = false;

      // Si hay sesiones nuevas o cerradas, podría ser útil recargar los totales
      // en el TrabajoAsignadoViewModel, aunque Firestore debería notificar
      // el cambio en el documento principal automáticamente.
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _updateActiveSessions() {
    _activeSessions.clear();
    for (var s in _sesiones) {
      if (s.fin == null) {
        // Asumimos que la más reciente es la activa, lógica de seguridad
        _activeSessions[s.tecnicoId] = s;
      }
    }
  }

  Future<void> iniciarSesion(
    String trabajoAsignadoId,
    String tecnicoId,
    String trabajoId,
  ) async {
    // Optimistic Update: Generar ID real para uso inmediato
    final newSessionId = _repository.generateId();
    final tempSession = SesionTrabajo(
      id: newSessionId, // Ahora el ID es válido en servidor
      trabajoAsignadoId: trabajoAsignadoId,
      tecnicoId: tecnicoId,
      inicio: DateTime.now(),
    );
    _sesiones.insert(0, tempSession);
    _updateActiveSessions();
    notifyListeners();

    try {
      await _repository.iniciarSesion(
        trabajoAsignadoId,
        tecnicoId,
        trabajoId,
        sesionId: newSessionId,
      );
      // El stream actualizará la lista real, pero el ID ya coincide
    } catch (e) {
      debugPrint('Error iniciando sesión: $e');
      // Revertir en caso de error
      _sesiones.removeWhere((s) => s.id == newSessionId);
      _updateActiveSessions();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> finalizarSesion(
    String sesionId,
    String trabajoAsignadoId,
  ) async {
    // Optimistic Update: Actualizar sesión localmente
    final index = _sesiones.indexWhere((s) => s.id == sesionId);
    SesionTrabajo? backupSession;

    if (index != -1) {
      backupSession = _sesiones[index];
      _sesiones[index] = _sesiones[index].copyWith(fin: DateTime.now());
      _updateActiveSessions();
      notifyListeners();
    }

    try {
      await _repository.finalizarSesion(sesionId, trabajoAsignadoId);
      // El stream actualizará la UI
    } catch (e) {
      debugPrint('Error finalizando sesión: $e');
      // Revertir
      if (index != -1 && backupSession != null) {
        _sesiones[index] = backupSession;
        _updateActiveSessions();
        notifyListeners();
      }
      rethrow;
    }
  }
}
