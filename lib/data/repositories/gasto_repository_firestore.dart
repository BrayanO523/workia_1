import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/gasto_repository.dart';
import '../../models/gasto.dart';
import '../../models/tipo_gasto.dart';

/// Implementación de [GastoRepository] respaldada por Firebase Firestore.
///
/// Los gastos se almacenan en la colección `gastos` y cada documento
/// representa un desembolso realizado por la empresa.  Los tipos de
/// gasto se almacenan en la colección `tiposGasto`.  Este
/// repositorio se encarga de traducir los documentos de Firestore a
/// instancias de [Gasto] y [TipoGasto] y viceversa.
class GastoRepositoryFirestore implements GastoRepository {
  GastoRepositoryFirestore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _gastosRef =>
      _firestore.collection('gastos');

  CollectionReference<Map<String, dynamic>> get _tiposRef =>
      _firestore.collection('tiposGasto');

  @override
  Future<List<Gasto>> obtenerGastos(String empresaId) async {
    if (empresaId.isEmpty) throw ArgumentError('empresaId cannot be empty');
    final snapshot = await _gastosRef
        .where('empresaId', isEqualTo: empresaId)
        .where('activo', isEqualTo: true)
        .get();
    final gastos = snapshot.docs
        .map((doc) => Gasto.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
    // Ordenar de más reciente a más antiguo por fecha de gasto
    gastos.sort((a, b) => b.fechaGasto.compareTo(a.fechaGasto));
    return gastos;
  }

  @override
  Future<void> agregarGasto(Gasto gasto) async {
    final data = gasto.toJson();
    // Generar un identificador personalizado para el gasto.  Utilizamos el
    // prefijo "GST_", seguido del identificador del tipo de gasto y un
    // timestamp en milisegundos para asegurar unicidad.
    final String id =
        'GST_${gasto.idTipoGasto}_${DateTime.now().millisecondsSinceEpoch}';
    // Convertir DateTime a Timestamp para Firestore
    data['fechaGasto'] = Timestamp.fromDate(gasto.fechaGasto);
    if (gasto.fechaCreacion != null) {
      data['fechaCreacion'] = Timestamp.fromDate(gasto.fechaCreacion!);
    } else {
      data['fechaCreacion'] = Timestamp.fromDate(DateTime.now());
    }
    data['fechaActualizacion'] = Timestamp.fromDate(
      gasto.fechaActualizacion ?? DateTime.now(),
    );
    await _gastosRef.doc(id).set(data);
  }

  @override
  Future<void> actualizarGasto(Gasto gasto) async {
    if (gasto.id.isEmpty) return;
    final doc = _gastosRef.doc(gasto.id);
    final data = gasto.toJson();
    // Manejar conversiones de fechas
    data['fechaGasto'] = Timestamp.fromDate(gasto.fechaGasto);
    if (gasto.fechaCreacion != null) {
      data['fechaCreacion'] = Timestamp.fromDate(gasto.fechaCreacion!);
    }
    data['fechaActualizacion'] = Timestamp.fromDate(
      gasto.fechaActualizacion ?? DateTime.now(),
    );
    await doc.update(data);
  }

  @override
  Future<void> eliminarGasto(String id) async {
    if (id.isEmpty) return;
    // En lugar de borrar físicamente, marcamos el gasto como inactivo
    await _gastosRef.doc(id).update({'activo': false});
  }

  @override
  Future<List<Gasto>> gastosPorTipo(String tipoId, String empresaId) async {
    debugPrint(
      '--- [GastoRepository] gastosPorTipo: fetching for empresaId: $empresaId, tipoId: $tipoId',
    );
    final snapshot = await _gastosRef
        .where('empresaId', isEqualTo: empresaId)
        .where('idTipoGasto', isEqualTo: tipoId)
        .where('activo', isEqualTo: true)
        .get();
    return snapshot.docs
        .map((doc) => Gasto.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<List<Gasto>> gastosPorRango(
    DateTime inicio,
    DateTime fin,
    String empresaId,
  ) async {
    debugPrint(
      '--- [GastoRepository] gastosPorRango: fetching for empresaId: $empresaId, range: $inicio - $fin',
    );
    // Incluir gastos cuyo fechaGasto esté en el rango [inicio, fin].
    final snapshot = await _gastosRef
        .where('empresaId', isEqualTo: empresaId)
        .where('fechaGasto', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('fechaGasto', isLessThanOrEqualTo: Timestamp.fromDate(fin))
        .where('activo', isEqualTo: true)
        .get();
    return snapshot.docs
        .map((doc) => Gasto.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<List<TipoGasto>> obtenerTipos() async {
    final snapshot = await _tiposRef.get();
    return snapshot.docs
        .map((doc) => TipoGasto.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }
}
