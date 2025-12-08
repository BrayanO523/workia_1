import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/actividad_repository.dart';
import '../../models/actividad.dart';

/// Implementación de [ActividadRepository] respaldada por Firebase Firestore.
/// Maneja el CRUD de actividades asociadas a trabajos asignados,
/// garantizando el filtrado por empresa.
class ActividadRepositoryFirestore implements ActividadRepository {
  ActividadRepositoryFirestore({FirebaseFirestore? firestore})
    : _coleccion = (firestore ?? FirebaseFirestore.instance).collection(
        'actividades',
      );

  final CollectionReference<Map<String, dynamic>> _coleccion;

  @override
  Future<List<Actividad>> obtenerActividades(
    String trabajoAsignadoId,
    String empresaId,
  ) async {
    if (empresaId.isEmpty) throw ArgumentError('empresaId cannot be empty');
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
        .where('trabajoAsignadoId', isEqualTo: trabajoAsignadoId)
        .get();

    final actividades = snapshot.docs.map(_desdeDocumento).toList();
    actividades.sort((a, b) => b.fechaActividad.compareTo(a.fechaActividad));
    return actividades;
  }

  @override
  Future<List<Actividad>> obtenerActividadesPorCliente(
    String trabajoId,
    String clienteId,
    String empresaId,
  ) async {
    if (empresaId.isEmpty) throw ArgumentError('empresaId cannot be empty');

    // Consultar actividades que coincidan con la empresa, cliente y trabajo.
    // Esto incluirá actividades creadas desde la vista general de trabajos
    // (que tienen trabajoId pero no necesariamente trabajoAsignadoId específico de esta asignación
    // si se creó antes o de otra forma) y actividades específicas de la asignación.
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
        .where('trabajoId', isEqualTo: trabajoId)
        .where('clienteId', isEqualTo: clienteId)
        .get();

    final actividades = snapshot.docs.map(_desdeDocumento).toList();
    actividades.sort((a, b) => b.fechaActividad.compareTo(a.fechaActividad));
    return actividades;
  }

  @override
  Future<List<Actividad>> obtenerTodasActividades(String empresaId) async {
    if (empresaId.isEmpty) throw ArgumentError('empresaId cannot be empty');
    debugPrint(
      '--- [ActividadRepository] obtenerTodasActividades: fetching for empresaId: $empresaId',
    );
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
        .get();

    final actividades = snapshot.docs.map(_desdeDocumento).toList();
    actividades.sort((a, b) => b.fechaActividad.compareTo(a.fechaActividad));
    return actividades;
  }

  @override
  Future<void> agregarActividad(Actividad actividad) async {
    final String id;
    if (actividad.id.isNotEmpty) {
      id = actividad.id;
    } else {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      id = 'ACT_${actividad.trabajoAsignadoId}_$timestamp';
    }
    final data = _aMapaFirestore(actividad);
    await _coleccion.doc(id).set(data);
  }

  @override
  Future<void> actualizarActividad(Actividad actividad) async {
    if (actividad.id.isEmpty) return;
    final data = _aMapaFirestore(actividad);
    await _coleccion.doc(actividad.id).update(data);
  }

  @override
  Future<void> eliminarActividad(String id) async {
    if (id.isEmpty) return;
    await _coleccion.doc(id).delete();
  }

  Actividad _desdeDocumento(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final rawData = doc.data();
    final Map<String, dynamic> data = {'id': doc.id};

    rawData.forEach((key, value) {
      if (value is Timestamp) {
        data[key] = value.toDate();
      } else {
        data[key] = value;
      }
    });

    final materialNombre = rawData['materialNombre'];
    final materialCantidad = rawData['materialCantidad'];
    final materialCostoUnitario = rawData['materialCostoUnitario'];
    if (materialNombre != null ||
        materialCantidad != null ||
        materialCostoUnitario != null) {
      data['materialesUsados'] = {
        'nombre': materialNombre,
        'cantidad': materialCantidad,
        'precioUnitario': materialCostoUnitario,
      };
    }

    return Actividad.fromJson(data);
  }

  Map<String, dynamic> _aMapaFirestore(Actividad actividad) {
    final data = <String, dynamic>{
      'trabajoId': actividad.trabajoId,
      'trabajoAsignadoId': actividad.trabajoAsignadoId,
      'clienteId': actividad.clienteId,
      'empresaId': actividad.empresaId,
      'tecnicoId': actividad.tecnicoId,
      'tecnicoNombre': actividad.tecnicoNombre,
      'descripcion': actividad.descripcion,
      'horasTrabajadas': actividad.horasTrabajadas,
      'notas': actividad.notas,
      'activo': actividad.activo,
      'creadoPor': actividad.creadoPor,
      'actualizadoPor': actividad.actualizadoPor,
      'fechaActividad': Timestamp.fromDate(actividad.fechaActividad),
      'fechaCreacion': Timestamp.fromDate(
        actividad.fechaCreacion ?? DateTime.now(),
      ),
      'fechaActualizacion': Timestamp.fromDate(
        actividad.fechaActualizacion ?? DateTime.now(),
      ),
    };

    if (actividad.materialesUsados != null) {
      data['materialNombre'] = actividad.materialesUsados!.nombre;
      data['materialCantidad'] = actividad.materialesUsados!.cantidad;
      data['materialCostoUnitario'] =
          actividad.materialesUsados!.precioUnitario;
    } else {
      data['materialNombre'] = null;
      data['materialCantidad'] = null;
      data['materialCostoUnitario'] = null;
    }

    return data;
  }
}
