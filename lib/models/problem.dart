import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// A model representing a problem reported by a technician.  Each
/// problem contains a title, detailed description, an optional
/// address where the issue was encountered and an optional path to
/// an image illustrating the problem.  Problems can be marked as
/// ignored or resolved by an administrator.
/// Modelo que representa un problema reportado por un técnico.
///
/// Cada problema contiene un identificador único [id], un título
/// descriptivo [titulo], una descripción detallada [detalles], el
/// nombre y rol del usuario que lo reporta ([nombreReportante] y
/// [rolReportante]), así como campos opcionales para la ubicación
/// [direccion] y la ruta de la imagen [rutaImagen].  Además, incluye
/// banderas [ignorado] y [resuelto] que permiten marcar el estado del
/// problema desde la interfaz de administrador.  Los campos
/// [referenciaTipo] y [referenciaId] permiten asociar el problema con
/// otra entidad de la aplicación como un trabajo o un gasto.
class Problema {
  /// Identificador único del problema.  Si no se especifica, se
  /// generará automáticamente en la implementación del repositorio.
  final String id;

  /// Título breve que describe el problema.
  final String titulo;

  /// Descripción más detallada del problema.
  final String detalles;

  /// Nombre del usuario que reportó el problema.  Permite que los
  /// administradores identifiquen quién lo creó.
  final String nombreReportante;

  /// Rol del usuario que reportó el problema.  Por ejemplo, PERF_TEC
  /// para técnicos.  Ayuda a clasificar los problemas por perfiles.
  final String rolReportante;

  /// Ubicación o dirección asociada al problema (opcional).
  final String? direccion;

  /// Ruta a una imagen que ilustra el problema (opcional).
  final String? rutaImagen;

  /// Fecha en que se creó el problema en la base de datos.
  final DateTime? fechaCreacion;

  /// Fecha de la última actualización registrada para el problema.
  final DateTime? fechaActualizacion;

  /// Indica si el problema ha sido marcado como ignorado por un admin.
  bool ignorado;

  /// Indica si el problema ha sido marcado como resuelto por un admin.
  bool resuelto;

  /// Tipo de referencia asociada al problema.  Puede ser 'Trabajo',
  /// 'Gasto', 'Ingreso' u 'Otro'.
  final String referenciaTipo;

  /// Identificador de la entidad referenciada por el problema.
  final String? referenciaId;

  /// Crea un nuevo [Problema].  Se aceptan parámetros en español y en inglés
  /// para mantener compatibilidad con código existente.  Si se
  /// proporcionan ambas variantes, prevalece la versión en español.
  Problema({
    this.id = '',
    // Nombres en español
    String? titulo,
    String? detalles,
    String? nombreReportante,
    String? rolReportante,
    String? direccion,
    String? rutaImagen,
    this.ignorado = false,
    this.resuelto = false,
    this.referenciaTipo = 'Otro',
    this.referenciaId,
    this.fechaCreacion,
    this.fechaActualizacion,
    // Nombres en inglés (compatibilidad)
    String? title,
    String? details,
    String? reporterName,
    String? reporterRole,
    String? address,
    String? imagePath,
  }) : titulo = titulo ?? title ?? '',
       detalles = detalles ?? details ?? '',
       nombreReportante = nombreReportante ?? reporterName ?? '',
       rolReportante = rolReportante ?? reporterRole ?? '',
       direccion = direccion ?? address,
       rutaImagen = rutaImagen ?? imagePath;

  // -------------------------------------------------------------------------
  // Sinónimos para compatibilidad con código previo
  //
  // Algunos widgets existentes hacen referencia a propiedades en inglés como
  // `title`, `details`, `reporterName`, `reporterRole`, `address`,
  // `imagePath`, `ignored` y `resolved`.  Para mantener compatibilidad
  // sin romper la interfaz, se exponen getters y setters que delegan
  // hacia los nuevos campos en español.  A partir de ahora se deben
  // utilizar los nombres en español, pero estos miembros se conservan
  // para evitar errores en el código de presentación.

  /// Versión en inglés de [titulo].  No modifique directamente este
  /// valor; utilice [titulo] en su lugar.
  String get title => titulo;

  /// Versión en inglés de [detalles].
  String get details => detalles;

  /// Versión en inglés de [nombreReportante].
  String get reporterName => nombreReportante;

  /// Versión en inglés de [rolReportante].
  String get reporterRole => rolReportante;

  /// Versión en inglés de [direccion].
  String? get address => direccion;

  /// Versión en inglés de [rutaImagen].
  String? get imagePath => rutaImagen;

  /// Getter en inglés de [ignorado].
  bool get ignored => ignorado;

  /// Setter en inglés de [ignorado].
  set ignored(bool value) => ignorado = value;

  /// Getter en inglés de [resuelto].
  bool get resolved => resuelto;

  /// Setter en inglés de [resuelto].
  set resolved(bool value) => resuelto = value;

  /// Crea una copia del objeto actual con los campos modificados.
  Problema copyWith({
    String? id,
    String? titulo,
    String? detalles,
    String? nombreReportante,
    String? rolReportante,
    String? direccion,
    String? rutaImagen,
    bool? ignorado,
    bool? resuelto,
    String? referenciaTipo,
    String? referenciaId,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
  }) {
    return Problema(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      detalles: detalles ?? this.detalles,
      nombreReportante: nombreReportante ?? this.nombreReportante,
      rolReportante: rolReportante ?? this.rolReportante,
      direccion: direccion ?? this.direccion,
      rutaImagen: rutaImagen ?? this.rutaImagen,
      ignorado: ignorado ?? this.ignorado,
      resuelto: resuelto ?? this.resuelto,
      referenciaTipo: referenciaTipo ?? this.referenciaTipo,
      referenciaId: referenciaId ?? this.referenciaId,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
    );
  }

  /// Crea una instancia [Problema] a partir de un mapa JSON.  Se
  /// utilizan claves en español pero también se aceptan las claves
  /// antiguas en inglés para mantener compatibilidad con datos
  /// persistidos previamente.
  factory Problema.fromJson(Map<String, dynamic> json) {
    return Problema(
      id: json['id'] as String? ?? '',
      titulo: json['titulo'] as String? ?? json['title'] as String? ?? '',
      detalles: json['detalles'] as String? ?? json['details'] as String? ?? '',
      nombreReportante:
          json['nombreReportante'] as String? ??
          json['reporterName'] as String? ??
          '',
      rolReportante:
          json['rolReportante'] as String? ??
          json['reporterRole'] as String? ??
          '',
      direccion: json['direccion'] as String? ?? json['address'] as String?,
      rutaImagen: json['rutaImagen'] as String? ?? json['imagePath'] as String?,
      ignorado: json['ignorado'] as bool? ?? json['ignored'] as bool? ?? false,
      resuelto: json['resuelto'] as bool? ?? json['resolved'] as bool? ?? false,
      referenciaTipo: json['referenciaTipo'] as String? ?? '',
      referenciaId: json['referenciaId'] as String?,
      fechaCreacion: _parseProblemaFecha(
        json['fechaCreacion'] ?? json['createdAt'],
      ),
      fechaActualizacion: _parseProblemaFecha(
        json['fechaActualizacion'] ?? json['updatedAt'],
      ),
    );
  }

  /// Convierte esta instancia en un mapa JSON.  Las claves están en
  /// español para mantener coherencia con la app.  Sólo se incluyen
  /// los campos opcionales cuando tienen valor.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titulo': titulo,
      'detalles': detalles,
      'nombreReportante': nombreReportante,
      'rolReportante': rolReportante,
      if (direccion != null) 'direccion': direccion,
      if (rutaImagen != null) 'rutaImagen': rutaImagen,
      if (fechaCreacion != null)
        'fechaCreacion': fechaCreacion!.toIso8601String(),
      if (fechaActualizacion != null)
        'fechaActualizacion': fechaActualizacion!.toIso8601String(),
      'ignorado': ignorado,
      'resuelto': resuelto,
      'referenciaTipo': referenciaTipo,
      if (referenciaId != null) 'referenciaId': referenciaId,
    };
  }
}

/// Alias para mantener compatibilidad con código existente que hace
/// referencia al tipo `Problem`.  A partir de ahora se debe
/// utilizar [Problema] como nombre de la clase.
typedef Problem = Problema;

DateTime? _parseProblemaFecha(dynamic valor) {
  if (valor == null) return null;
  if (valor is DateTime) return valor;
  if (valor is Timestamp) return valor.toDate();
  if (valor is int) return DateTime.fromMillisecondsSinceEpoch(valor);
  if (valor is num) return DateTime.fromMillisecondsSinceEpoch(valor.toInt());
  if (valor is String && valor.isNotEmpty) return DateTime.tryParse(valor);
  if (valor is Map) {
    final seconds = valor['_seconds'] ?? valor['seconds'];
    final nanos = valor['_nanoseconds'] ?? valor['nanoseconds'];
    if (seconds is num) {
      final milliseconds = seconds * 1000 + (nanos is num ? nanos / 1e6 : 0);
      return DateTime.fromMillisecondsSinceEpoch(milliseconds.round());
    }
  }
  return null;
}
