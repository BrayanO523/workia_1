import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/repositories/actividad_repository.dart';
import '../../models/actividad.dart';

/// Implementación de [ActividadRepository] respaldada por Firebase
/// Firestore.  Cada actividad se almacena como un documento en la
/// colección `actividades`.  Esta clase se encarga de mapear
/// documentos de Firestore a instancias de [Actividad] y viceversa.
class ActividadRepositoryFirestore implements ActividadRepository {
  ActividadRepositoryFirestore({FirebaseFirestore? firestore})
      : _coleccion =
            (firestore ?? FirebaseFirestore.instance).collection('actividades');

  final CollectionReference<Map<String, dynamic>> _coleccion;

  @override
  Future<List<Actividad>> obtenerActividades(String trabajoAsignadoId) async {
    // Consultar todas las actividades con el identificador
    // del trabajo asignado.  Firestore no permite combinar orderBy
    // con where sin índice compuesto; por simplicidad ordenamos en
    // memoria después de la obtención.
    final snapshot = await _coleccion
        .where('trabajoAsignadoId', isEqualTo: trabajoAsignadoId)
        .get();
    final actividades = snapshot.docs.map(_desdeDocumento).toList();
    // Ordenar de más reciente a más antigua por fecha de actividad.
    actividades.sort((a, b) => b.fechaActividad.compareTo(a.fechaActividad));
    return actividades;
  }

  @override
  Future<void> agregarActividad(Actividad actividad) async {
    // Generar id si está vacío
    final String id;
    if (actividad.id.isNotEmpty) {
      id = actividad.id;
    } else {
      // Generar un ID basado en trabajo asignado y marca de tiempo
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

  /// Convierte un documento Firestore en una instancia de [Actividad].
  Actividad _desdeDocumento(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final rawData = doc.data();
    // Copiar todos los campos en un nuevo mapa y añadir el id del
    // documento para que `Actividad.fromJson` lo utilice.
    final Map<String, dynamic> data = {...rawData, 'id': doc.id};
    // Combinar campos de materiales en una estructura anidada que
    // `Actividad.fromJson` pueda interpretar.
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
    // Permitir que las fechas se mapearán mediante `Actividad.fromJson`.
    return Actividad.fromJson(data);
  }

  /// Prepara un mapa para enviar a Firestore a partir de un modelo
  /// [Actividad].  Convierte fechas a Timestamp y descompone
  /// materiales usados en campos individuales para mantener
  /// compatibilidad con la estructura observada en la colección.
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
      // Convertir fechas a Timestamp
      'fechaActividad': Timestamp.fromDate(actividad.fechaActividad),
      'fechaCreacion': Timestamp.fromDate(
          actividad.fechaCreacion ?? DateTime.now()),
      'fechaActualizacion': Timestamp.fromDate(
          actividad.fechaActualizacion ?? DateTime.now()),
    };
    // Materiales usados se dividen en campos individuales.  Si
    // `materialesUsados` es nulo, se guardan valores nulos.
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