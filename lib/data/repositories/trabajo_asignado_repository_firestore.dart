import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/trabajo_asignado_repository.dart';
import '../../models/trabajo_asignado.dart';

/// Implementación de [TrabajoAsignadoRepository] respaldada por Firebase Firestore.
///
/// Cada trabajo asignado vive como un documento en la colección
/// `trabajosAsignados`.  Este repositorio mapea documentos a
/// instancias de [TrabajoAsignado] y realiza la operación inversa
/// al crear o actualizar registros.
class TrabajoAsignadoRepositoryFirestore implements TrabajoAsignadoRepository {
  TrabajoAsignadoRepositoryFirestore({FirebaseFirestore? firestore})
    : _coleccion = (firestore ?? FirebaseFirestore.instance).collection(
        'trabajosAsignados',
      );

  final CollectionReference<Map<String, dynamic>> _coleccion;

  @override
  Future<List<TrabajoAsignado>> obtenerTrabajosAsignados(
    String empresaId,
  ) async {
    if (empresaId.isEmpty) throw ArgumentError('empresaId cannot be empty');
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
        .get();
    final asignados = snapshot.docs.map(_desdeDocumento).toList();
    return asignados;
  }

  @override
  Future<void> agregarTrabajoAsignado(TrabajoAsignado trabajoAsignado) async {
    // Generar identificador si no viene definido.  Se utiliza un
    // prefijo "ASIG_" seguido del id del trabajo y del cliente para
    // evitar colisiones.  Se incluyen guiones bajos y la fecha en
    // milisegundos para distinguir múltiples asignaciones al mismo
    // cliente y trabajo.
    String id = trabajoAsignado.id;
    if (id.isEmpty) {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      id =
          'ASIG_${trabajoAsignado.trabajoId}__'
          '${trabajoAsignado.clienteId}_$timestamp';
    }
    await _coleccion.doc(id).set(_aMapaFirestore(trabajoAsignado));
  }

  @override
  Future<void> actualizarTrabajoAsignado(
    TrabajoAsignado trabajoAsignado,
  ) async {
    if (trabajoAsignado.id.isEmpty) return;
    await _coleccion
        .doc(trabajoAsignado.id)
        .update(_aMapaFirestore(trabajoAsignado));
  }

  @override
  Future<void> cancelarTrabajoAsignado(String id) async {
    if (id.isEmpty) return;
    await _coleccion.doc(id).update({
      'estado': 'Cancelado',
      'activo': false,
      'fechaActualizacion': Timestamp.fromDate(DateTime.now()),
    });
  }

  @override
  Future<List<TrabajoAsignado>> buscarTrabajosAsignados(
    String consulta,
    String empresaId,
  ) async {
    debugPrint(
      '--- [TrabajoAsignadoRepository] buscarTrabajosAsignados: fetching for empresaId: $empresaId, query: $consulta',
    );
    final lower = consulta.trim().toLowerCase();
    if (lower.isEmpty) {
      return obtenerTrabajosAsignados(empresaId);
    }
    final asignados = await obtenerTrabajosAsignados(empresaId);
    return asignados
        .where(
          (a) =>
              a.trabajoId.toLowerCase().contains(lower) ||
              a.clienteId.toLowerCase().contains(lower) ||
              a.estado.toLowerCase().contains(lower),
        )
        .toList();
  }

  TrabajoAsignado _desdeDocumento(DocumentSnapshot<Map<String, dynamic>> doc) {
    final rawData = doc.data() ?? {};
    final data = <String, dynamic>{};
    rawData.forEach((key, value) {
      if (value is Timestamp) {
        data[key] = value.toDate();
      } else if (value is Map) {
        data[key] = value;
      } else if (value is List) {
        data[key] = List.from(value);
      } else {
        data[key] = value;
      }
    });
    return TrabajoAsignado.fromJson({...data, 'id': doc.id});
  }

  Map<String, dynamic> _aMapaFirestore(TrabajoAsignado trabajo) {
    // Utilizar el método toJson del modelo para convertir a mapa.
    // El modelo se encarga de convertir fechas a Timestamps y de
    // omitir campos que no corresponden a Firestore.
    return trabajo.toJson();
  }
}
