import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/repositories/empresa_repository.dart';
import '../../models/empresa.dart';

/// Implementación de [EmpresaRepository] respaldada por Firebase Firestore.
///
/// Los datos de la empresa se almacenan en la colección `empresa`.  Se
/// asume que habrá un único documento en esta colección que
/// representa a la empresa actual.  Si existieran varios registros
/// este repositorio devolverá el primero que encuentre.  Las
/// actualizaciones se realizan sobre el documento correspondiente.
class EmpresaRepositoryFirestore implements EmpresaRepository {
  EmpresaRepositoryFirestore({FirebaseFirestore? firestore})
    : _coleccion = (firestore ?? FirebaseFirestore.instance).collection(
        'empresa',
      );

  final CollectionReference<Map<String, dynamic>> _coleccion;

  @override
  Future<void> actualizarEmpresa(Empresa empresa) async {
    final id = empresa.id;
    final data = empresa.toJson();
    // Convertir fechas a Timestamp
    if (empresa.fechaCreacion != null) {
      data['fechaCreacion'] = Timestamp.fromDate(empresa.fechaCreacion!);
    }
    data['fechaActualizacion'] = Timestamp.fromDate(
      empresa.fechaActualizacion ?? DateTime.now(),
    );
    if (id.isNotEmpty) {
      await _coleccion.doc(id).set(data, SetOptions(merge: true));
    } else {
      // Si no hay id, crea un nuevo documento
      await _coleccion.add(data);
    }
  }

  @override
  Future<List<Empresa>> obtenerEmpresas() async {
    final snapshot = await _coleccion.where('activo', isEqualTo: true).get();
    return snapshot.docs
        .map((doc) => Empresa.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<Empresa?> obtenerEmpresa(String id) async {
    final doc = await _coleccion.doc(id).get();
    if (!doc.exists) return null;
    return Empresa.fromJson({...doc.data()!, 'id': doc.id});
  }

  @override
  Future<bool> existeEmpresa(String id) async {
    try {
      final doc = await _coleccion.doc(id).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<String> agregarEmpresa(Empresa empresa) async {
    final data = empresa.toJson();

    // Convertir fechas a Timestamp
    if (empresa.fechaCreacion != null) {
      data['fechaCreacion'] = Timestamp.fromDate(empresa.fechaCreacion!);
    }
    data['fechaActualizacion'] = Timestamp.fromDate(
      empresa.fechaActualizacion ?? DateTime.now(),
    );

    // Usar el ID personalizado de la empresa (EMP_NOMBRE formato)
    // en lugar de generar uno automático
    if (empresa.id.isNotEmpty) {
      await _coleccion.doc(empresa.id).set(data);
      return empresa.id;
    } else {
      // Si no hay ID, generar uno automático como fallback
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final sanitizedName = empresa.nombre
          .replaceAll(RegExp(r'\s+'), '_')
          .toUpperCase();
      final id = 'EMP_${sanitizedName}_$timestamp';
      await _coleccion.doc(id).set(data);
      return id;
    }
  }
}
