import 'package:flutter/foundation.dart';

import '../../domain/usecases/mensajes/obtener_mensajes.dart';
import '../../domain/usecases/mensajes/agregar_mensaje.dart';
import '../../domain/usecases/mensajes/aprobar_mensaje.dart';
import '../../domain/usecases/mensajes/rechazar_mensaje.dart';
import '../../models/mensaje.dart';

/// ViewModel para gestionar mensajes generados por IA.
class MensajesIAViewModel extends ChangeNotifier {
  final ObtenerMensajesIA _obtenerMensajes;
  final AgregarMensajeIA _agregarMensaje;
  final AprobarMensajeIA _aprobarMensaje;
  final RechazarMensajeIA _rechazarMensaje;

  MensajesIAViewModel(
    this._obtenerMensajes,
    this._agregarMensaje,
    this._aprobarMensaje,
    this._rechazarMensaje,
  );

  List<MensajeIA> _mensajes = [];
  bool _cargando = false;

  List<MensajeIA> get mensajes => _mensajes;
  bool get cargando => _cargando;

  Future<void> cargarMensajes() async {
    _cargando = true;
    notifyListeners();
    _mensajes = await _obtenerMensajes();
    _cargando = false;
    notifyListeners();
  }

  Future<void> agregar(MensajeIA mensaje) async {
    await _agregarMensaje(mensaje);
    await cargarMensajes();
  }

  Future<void> aprobar(String id, String aprobadoPor) async {
    await _aprobarMensaje(id, aprobadoPor);
    await cargarMensajes();
  }

  Future<void> rechazar(String id, String rechazadoPor) async {
    await _rechazarMensaje(id, rechazadoPor);
    await cargarMensajes();
  }
}