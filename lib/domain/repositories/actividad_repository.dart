import '../../models/actividad.dart';

/// Abstract repository defining operations for managing activities in
/// persistent storage.  Implementations of this interface handle
/// communication with data sources such as Firebase Firestore.
abstract class ActividadRepository {
  /// Obtiene todas las actividades asociadas a un trabajo asignado.
  ///
  /// [trabajoAsignadoId] es el identificador del documento en la
  /// colección `trabajosAsignados` para el que se desean recuperar
  /// las actividades.  Devuelve una lista ordenada por fecha de
  /// actividad de manera descendente (más recientes primero).
  Future<List<Actividad>> obtenerActividades(String trabajoAsignadoId);

  /// Persiste una nueva actividad en la colección de actividades.
  ///
  /// El modelo proporcionado debe contener todos los campos
  /// obligatorios.  Implementaciones pueden generar un ID
  /// automáticamente cuando [actividad.id] esté vacío.
  Future<void> agregarActividad(Actividad actividad);

  /// Actualiza un documento de actividad existente.  Si el campo
  /// [actividad.id] está vacío, la implementación puede ignorar
  /// la operación.  Este método permite modificar descripciones,
  /// horas, notas o materiales utilizados de actividades existentes.
  Future<void> actualizarActividad(Actividad actividad);
}