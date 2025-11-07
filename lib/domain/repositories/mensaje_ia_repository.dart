import '../../models/mensaje.dart';

/// Contrato para gestionar mensajes generados por IA.
abstract class MensajeIARepository {
  Future<List<MensajeIA>> obtenerMensajes();
  Future<void> agregarMensaje(MensajeIA mensaje);
  Future<void> aprobarMensaje(String id, String aprobadoPor);
  Future<void> rechazarMensaje(String id, String rechazadoPor);
}