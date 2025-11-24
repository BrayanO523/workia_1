import 'package:cloud_firestore/cloud_firestore.dart';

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
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
        .where('ignorado', isEqualTo: false)
        .where('resuelto', isEqualTo: false)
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
    // Generar identificador personalizado para el problema basado en su
    // título.  Se antepone "PRB_", se reemplazan espacios por guiones
    // bajos, se transforma en mayúsculas y se añade un timestamp para
    // evitar colisiones.
    final String id =
        'PRB_' +
        problema.title.replaceAll(RegExp(r'\s+'), '_').toUpperCase() +
        '_' +
        DateTime.now().millisecondsSinceEpoch.toString();
    await _coleccion.doc(id).set(data);
  }

  /// Actualiza el estado de un problema en la posición [indice] de la
  /// lista de pendientes.  Recupera la lista actual de pendientes y
  /// actualiza el documento correspondiente.  Si el índice no
  /// corresponde a un elemento existente no se realiza ninguna
  /// acción.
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
    final snapshot = await _coleccion
        .where('empresaId', isEqualTo: empresaId)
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
    String userName,
  ) async {
    await _coleccion.doc(id).update({
      'ignorado': true,
      'actualizadoPor': userName,
      'fechaActualizacion': Timestamp.fromDate(DateTime.now()),
    });
  }

  @override
  Future<void> resolverProblemaPorId(
    String id,
    String empresaId,
    String userName,
  ) async {
    await _coleccion.doc(id).update({
      'resuelto': true,
      'actualizadoPor': userName,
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
    // This legacy method relies on fetching pending problems to find the ID.
    // It's inefficient and prone to race conditions, but kept for compatibility.
    await _actualizarProblemaPorIndice(indice, empresaId, {
      'ignorado': true,
      'actualizadoPor': userName,
    });
  }

  /// DEPRECATED: Use resolverProblemaPorId instead.
  @override
  Future<void> resolverProblema(
    int indice,
    String empresaId,
    String userName,
  ) async {
    // This legacy method relies on fetching pending problems to find the ID.
    // It's inefficient and prone to race conditions, but kept for compatibility.
    await _actualizarProblemaPorIndice(indice, empresaId, {
      'resuelto': true,
      'actualizadoPor': userName,
    });
  }
}
