import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/problema_repository.dart';
import '../../models/problem.dart';

/// Implementación de [ProblemaRepository] respaldada por Firebase Firestore.
///
/// Los problemas se almacenan en la colección `problemas`.  Cada
/// documento contiene la información de un problema reportado.  Este
/// repositorio permite obtener los problemas pendientes (no
/// ignorados ni resueltos) y marcar problemas como ignorados o
/// resueltos en función de su índice en la lista actual.

class ProblemaRepositoryFirestore implements ProblemaRepository {
  ProblemaRepositoryFirestore({FirebaseFirestore? firestore})
    : _coleccion = (firestore ?? FirebaseFirestore.instance).collection(
        'problemas',
      );

  final CollectionReference<Map<String, dynamic>> _coleccion;

  @override
  Future<List<Problema>> obtenerProblemasPendientes(String empresaId) async {
    if (empresaId.isEmpty) throw ArgumentError('empresaId cannot be empty');
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
        .where('estado', isEqualTo: 'pendiente')
        .where('activo', isEqualTo: true) // Filtrar borrados lógicos
        .orderBy('fechaCreacion', descending: true)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      return Problema.fromJson({...data, 'id': doc.id});
    }).toList();
  }

  @override
  Future<void> agregarProblema(Problema problema) async {
    final data = problema.toJson();
    // Convertir campos de fecha a Timestamp
    if (problema.fechaCreacion != null) {
      data['fechaCreacion'] = Timestamp.fromDate(problema.fechaCreacion!);
    } else {
      data['fechaCreacion'] = Timestamp.fromDate(DateTime.now());
    }
    data['fechaActualizacion'] = Timestamp.fromDate(
      problema.fechaActualizacion ?? DateTime.now(),
    );
    // Generar identificador personalizado
    final String id =
        'PRB_' +
        problema.title.replaceAll(RegExp(r'\s+'), '_').toUpperCase() +
        '_' +
        DateTime.now().millisecondsSinceEpoch.toString();
    await _coleccion.doc(id).set(data);
  }

  @override
  Future<void> actualizarProblema(Problema problema) async {
    final data = problema.toJson();
    data['fechaActualizacion'] = Timestamp.fromDate(DateTime.now());
    // Asegurar que no se sobrescriba fechaCreacion si no es necesario,
    // pero toJson ya lo maneja.
    await _coleccion.doc(problema.id).update(data);
  }

  /// Actualiza el estado de un problema en la posición [indice] de la
  /// lista de pendientes.
  Future<void> _actualizarProblemaPorIndice(
    int indice,
    String empresaId,
    Map<String, dynamic> cambios,
  ) async {
    final pendientes = await obtenerProblemasPendientes(empresaId);
    if (indice < 0 || indice >= pendientes.length) return;
    final problema = pendientes[indice];
    final doc = _coleccion.doc(problema.id);
    // Agregar fechaActualizacion y mergear cambios
    cambios['fechaActualizacion'] = Timestamp.fromDate(DateTime.now());
    await doc.update(cambios);
  }

  @override
  Future<List<Problema>> obtenerTodosLosProblemas(String empresaId) async {
    debugPrint(
      '--- [ProblemaRepository] obtenerTodosLosProblemas: fetching for empresaId: $empresaId',
    );
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
        .where('activo', isEqualTo: true) // Filtrar borrados lógicos
        .orderBy('fechaCreacion', descending: true)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      return Problema.fromJson({...data, 'id': doc.id});
    }).toList();
  }

  @override
  Future<void> ignorarProblemaPorId(
    String id,
    String empresaId,
    String userId,
  ) async {
    // Nota: 'ignorado' ya no es un estado oficial en el nuevo esquema,
    // pero si se requiere, se mapea a 'ignorado' o se elimina.
    // Asumimos que se mapea a estado 'ignorado' para mantener compatibilidad lógica.
    await _coleccion.doc(id).update({
      'estado': 'ignorado',
      'actualizadoPorId':
          userId, // Asumimos que userId es el ID en este contexto nuevo
      'fechaActualizacion': Timestamp.fromDate(DateTime.now()),
    });
  }

  @override
  Future<void> resolverProblemaPorId(
    String id,
    String empresaId,
    String userId,
    String userRole,
  ) async {
    await _coleccion.doc(id).update({
      'estado': 'resuelto',
      'actualizadoPorId': userId,
      'resueltoPorId': userId, // Guardar ID del resolutor
      'fechaActualizacion': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// DEPRECATED: Use ignorarProblemaPorId instead.
  @override
  Future<void> ignorarProblema(
    int indice,
    String empresaId,
    String userName,
  ) async {
    await _actualizarProblemaPorIndice(indice, empresaId, {
      'estado': 'ignorado',
      'actualizadoPorId': userName,
    });
  }

  /// DEPRECATED: Use resolverProblemaPorId instead.
  @override
  Future<void> resolverProblema(
    int indice,
    String empresaId,
    String userName,
  ) async {
    await _actualizarProblemaPorIndice(indice, empresaId, {
      'estado': 'resuelto',
      'actualizadoPorId': userName,
    });
  }

  @override
  Future<void> eliminarProblema(String id) async {
    await _coleccion.doc(id).update({
      'activo': false,
      'fechaActualizacion': Timestamp.fromDate(DateTime.now()),
    });
  }
}
