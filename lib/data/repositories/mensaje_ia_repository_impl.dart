import '../../domain/repositories/mensaje_ia_repository.dart';
import '../../models/mensaje.dart';

/// Implementación en memoria del repositorio de mensajes generados por IA.
///
/// Los mensajes se almacenan en una lista interna.  Cada vez que se
/// agrega un mensaje nuevo se genera un identificador basado en un
/// contador interno para garantizar unicidad.  Las acciones de
/// aprobar o rechazar actualizan el estado del mensaje y registran
/// quién realizó la acción.
class MensajeIARepositoryImpl implements MensajeIARepository {
  final List<MensajeIA> _mensajes = [];
  int _idCounter = 0;

  /// Devuelve la lista completa de mensajes IA.  El uso de
  /// [List.unmodifiable] evita que la capa de presentación pueda
  /// modificar directamente la lista interna, preservando la
  /// integridad del estado.
  @override
  Future<List<MensajeIA>> obtenerMensajes() async {
    return List.unmodifiable(_mensajes);
  }

  /// Agrega un nuevo mensaje a la lista.  Se genera un id único
  /// incremental y se devuelve un [Future] completado cuando la
  /// operación finaliza.  No se realiza validación adicional.
  @override
  Future<void> agregarMensaje(MensajeIA mensaje) async {
    final id = (++_idCounter).toString();
    final nuevo = MensajeIA(
      id: id,
      empresaId: mensaje.empresaId,
      clienteId: mensaje.clienteId,
      trabajoId: mensaje.trabajoId,
      aprobadoPor: mensaje.aprobadoPor,
      fechaEnvio: mensaje.fechaEnvio,
      textoSugerido: mensaje.textoSugerido,
      canal: mensaje.canal,
      estado: mensaje.estado,
    );
    _mensajes.add(nuevo);
  }

  /// Marca un mensaje como aprobado.  Se busca el mensaje por id y
  /// se actualiza el campo [estado] a 'aprobado' y [aprobadoPor] con
  /// el nombre o id de la persona que aprobó el mensaje.
  @override
  Future<void> aprobarMensaje(String id, String aprobadoPor) async {
    final index = _mensajes.indexWhere((m) => m.id == id);
    if (index != -1) {
      final m = _mensajes[index];
      _mensajes[index] = MensajeIA(
        id: m.id,
        empresaId: m.empresaId,
        clienteId: m.clienteId,
        trabajoId: m.trabajoId,
        aprobadoPor: aprobadoPor,
        fechaEnvio: m.fechaEnvio,
        textoSugerido: m.textoSugerido,
        canal: m.canal,
        estado: 'aprobado',
      );
    }
  }

  /// Marca un mensaje como rechazado.  Se actualiza el campo
  /// [estado] a 'rechazado' y [aprobadoPor] almacena el usuario que
  /// rechazó el mensaje para mantener trazabilidad.  El repositorio
  /// no distingue entre aprobadores y rechazadores en cuanto al
  /// atributo que almacena su identificación; la capa de
  /// presentación puede distinguir según el estado.
  @override
  Future<void> rechazarMensaje(String id, String rechazadoPor) async {
    final index = _mensajes.indexWhere((m) => m.id == id);
    if (index != -1) {
      final m = _mensajes[index];
      _mensajes[index] = MensajeIA(
        id: m.id,
        empresaId: m.empresaId,
        clienteId: m.clienteId,
        trabajoId: m.trabajoId,
        aprobadoPor: rechazadoPor,
        fechaEnvio: m.fechaEnvio,
        textoSugerido: m.textoSugerido,
        canal: m.canal,
        estado: 'rechazado',
      );
    }
  }
}