import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../domain/repositories/mensaje_ia_repository.dart';
import '../../models/mensaje.dart';

/// Repositorio que consume Firestore y Cloud Functions para manejar los
/// mensajes generados por IA desde la app.
class MensajeIARepositoryImpl implements MensajeIARepository {
  MensajeIARepositoryImpl({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _mensajesRef =>
      _firestore.collection('mensajesIA');

  @override
  Future<List<MensajeIA>> obtenerMensajes() async {
    final snapshot = await _mensajesRef
        .orderBy('fecha_creacion', descending: true)
        .get();
    return snapshot.docs.map(_mapearMensaje).toList(growable: false);
  }

  MensajeIA _mapearMensaje(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final fechaEnvioTs = data['fecha_envio'];
    final fechaCreacionTs = data['fecha_creacion'];
    DateTime fecha = DateTime.now();
    if (fechaEnvioTs is Timestamp) {
      fecha = fechaEnvioTs.toDate();
    } else if (fechaCreacionTs is Timestamp) {
      fecha = fechaCreacionTs.toDate();
    }

    final destinatarios = <DestinatarioMensajeIA>[];
    final rawDest = data['destinatarios'];
    if (rawDest is List) {
      for (final entry in rawDest) {
        if (entry is Map) {
          destinatarios.add(
            DestinatarioMensajeIA.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    return MensajeIA(
      id: doc.id,
      empresaId: data['id_empresa'] as String? ?? '',
      clienteId: data['id_cliente'] as String? ?? '',
      trabajoId: data['id_trabajo'] as String? ?? '',
      aprobadoPor: data['aprobado_por'] as String? ?? '',
      fechaEnvio: fecha,
      textoSugerido: data['texto_sugerido'] as String? ?? '',
      canal: data['canal'] as String? ?? 'email',
      estado: data['estado'] as String? ?? 'pendiente',
      destinatarios: destinatarios,
    );
  }

  @override
  Future<void> agregarMensaje(MensajeIA mensaje) async {
    final callable = _functions.httpsCallable('generateReminder');
    try {
      final response = await callable.call({
        'trabajoId': mensaje.trabajoId,
        'send': false,
      });

      final data = response.data;
      if (data is Map &&
          data['messageId'] is String &&
          (data['messageId'] as String).isNotEmpty) {
        await _mensajesRef.doc(data['messageId'] as String).set({
          'canal': mensaje.canal,
          'aprobado_por': '',
        }, SetOptions(merge: true));
      }
    } on FirebaseFunctionsException catch (e) {
      final error =
          '[${e.code}] ${e.message ?? 'No se pudo generar el recordatorio.'}';
      throw Exception(error);
    }
  }

  @override
  Future<void> aprobarMensaje(String id, String aprobadoPor) async {
    final callable = _functions.httpsCallable('approveMessage');
    try {
      await callable.call({'messageId': id});
      await _mensajesRef.doc(id).set({
        'aprobado_por': aprobadoPor,
      }, SetOptions(merge: true));
    } on FirebaseFunctionsException catch (e) {
      final error =
          '[${e.code}] ${e.message ?? 'No se pudo aprobar el mensaje.'}';
      throw Exception(error);
    }
  }

  @override
  Future<void> rechazarMensaje(String id, String rechazadoPor) async {
    await _mensajesRef.doc(id).set({
      'estado': 'rechazado',
      'aprobado_por': rechazadoPor,
      'fecha_envio': null,
    }, SetOptions(merge: true));
  }
}
