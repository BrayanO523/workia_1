import 'package:flutter/foundation.dart';

/// Model representing a job entry with its details.
///
/// This model can be extended or connected to a backend service
/// such as Firestore.  It includes helper methods for JSON
/// serialization to facilitate data interchange.
@immutable
/// Modelo que representa un trabajo o servicio que realiza la empresa.
///
/// Cada trabajo está asociado a un cliente, tiene un título descriptivo,
/// un rango de fechas de ejecución, un estado (pendiente, en progreso,
/// completo o cancelado) y un costo que representa el ingreso que
/// generará al finalizarse.  Opcionalmente puede incluir una ubicación
/// humanamente legible y coordenadas geográficas para mostrar un mapa.
class Trabajo {
  /// Identificador único del trabajo. Si no se especifica, se generará
  /// automáticamente en el controlador.
  final String id;

  /// Título o nombre del trabajo.
  final String titulo;

  /// Nombre del cliente asociado a este trabajo.
  final String cliente;

  /// Fecha de inicio del trabajo.
  final DateTime fechaInicio;

  /// Fecha de fin del trabajo.
  final DateTime fechaFin;

  /// Estado actual del trabajo (Pendiente, En Progreso, Completo, Cancelado).
  final String estado;

  /// Descripción detallada del trabajo.  Este campo permite
  /// almacenar información adicional sobre las tareas a realizar
  /// (por ejemplo, "revisión de cinco equipos", "instalación de
  /// filtros", etc.).  Si se deja en blanco la descripción será
  /// una cadena vacía.
  final String descripcion;
  /// Optional human‑readable description of the job’s location.  This might
  /// be an address, business name or general area.  When provided it is
  /// displayed on the job list and detail pages.  Use together with
  /// [lat] and [lng] to show a mini map.
  final String? ubicacion;

  /// Optional latitude coordinate for the location.  A mini map will be
  /// displayed when both latitude and longitude are provided.
  final double? latitud;

  /// Optional longitude coordinate for the location.
  final double? longitud;

  /// Cost associated with the job.  When the job is completed this
  /// value is treated as revenue (ingreso) for financial reports.  If
  /// not provided it defaults to zero.  Adding this property makes it
  /// straightforward to calculate incomes from completed jobs.
  /// Monto de ingreso asociado a este trabajo al terminarlo.
  final double costo;

  /// Indica si el trabajo es de carácter cíclico.  Cuando es
  /// verdadero, el trabajo se repetirá según [frecuenciaCiclico] y
  /// se utilizará [proximaFecha] para la siguiente ejecución.
  final bool esCiclico;

  /// Frecuencia con la que se repite un trabajo cíclico.  Puede ser
  /// "mensual", "trimestral" o "anual".  Sólo aplica cuando
  /// [esCiclico] es verdadero.  Para trabajos no cíclicos será
  /// nulo.
  final String? frecuenciaCiclico;

  /// Próxima fecha programada para ejecutar un trabajo cíclico.  Si
  /// el trabajo no es cíclico o aún no se ha calculado la siguiente
  /// fecha, este valor puede ser nulo.
  final DateTime? proximaFecha;

  /// Lista de identificadores de empleados asignados a este trabajo.
  /// Permite asignar uno o varios técnicos responsables.  Si no se
  /// asigna ninguno, la lista será vacía.  En una implementación
  /// real estos IDs corresponderán a los UIDs de autenticación.
  final List<String> empleadosAsignados;

  /// Lista de nombres o identificadores de clientes asignados a este
  /// trabajo.  Permite asociar el trabajo a varios clientes cuando
  /// corresponda.  Si no se asigna ninguno se utiliza el valor
  /// almacenado en [cliente] como cliente principal.  Esta lista se
  /// mantiene para soportar casos en los que un mismo trabajo pueda
  /// involucrar a varios clientes distintos.
  final List<String> clientesAsignados;

  const Trabajo({
    this.id = '',
    required this.titulo,
    required this.cliente,
    required this.fechaInicio,
    required this.fechaFin,
    required this.estado,
    this.descripcion = '',
    this.ubicacion,
    this.latitud,
    this.longitud,
    this.costo = 0.0,
    this.esCiclico = false,
    this.frecuenciaCiclico,
    this.proximaFecha,
    this.empleadosAsignados = const [],
    this.clientesAsignados = const [],
  });

  /// Devuelve una copia del trabajo con algunos campos modificados.
  ///
  /// Este método permite crear versiones actualizadas de un trabajo
  /// existente sin mutar la instancia original.  Sólo se modifican
  /// los parámetros no nulos proporcionados.
  Trabajo copyWith({
    String? id,
    String? titulo,
    String? cliente,
    DateTime? fechaInicio,
    DateTime? fechaFin,
    String? estado,
    String? descripcion,
    String? ubicacion,
    double? latitud,
    double? longitud,
    double? costo,
    bool? esCiclico,
    String? frecuenciaCiclico,
    DateTime? proximaFecha,
    List<String>? empleadosAsignados,
    List<String>? clientesAsignados,
  }) {
    return Trabajo(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      cliente: cliente ?? this.cliente,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
      estado: estado ?? this.estado,
      descripcion: descripcion ?? this.descripcion,
      ubicacion: ubicacion ?? this.ubicacion,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      costo: costo ?? this.costo,
      esCiclico: esCiclico ?? this.esCiclico,
      frecuenciaCiclico: frecuenciaCiclico ?? this.frecuenciaCiclico,
      proximaFecha: proximaFecha ?? this.proximaFecha,
      empleadosAsignados: empleadosAsignados ?? this.empleadosAsignados,
      clientesAsignados: clientesAsignados ?? this.clientesAsignados,
    );
  }

  /// Helper to format the date range for display in lists.
  /// Devuelve una cadena formateada con el rango de fechas del trabajo.
  String get rangoFechas =>
      '${fechaInicio.day}/${fechaInicio.month}/${fechaInicio.year} - '
      '${fechaFin.day}/${fechaFin.month}/${fechaFin.year}';

  /// Creates a [Job] instance from a JSON map.
  factory Trabajo.fromJson(Map<String, dynamic> json) {
    return Trabajo(
      id: json['id'] as String? ?? '',
      titulo: json['titulo'] as String? ?? json['title'] as String? ?? '',
      cliente: json['cliente'] as String? ?? json['client'] as String? ?? '',
      fechaInicio: DateTime.parse(
          json['fechaInicio'] as String? ?? json['startDate'] as String? ??
              DateTime.now().toIso8601String()),
      fechaFin: DateTime.parse(
          json['fechaFin'] as String? ?? json['endDate'] as String? ??
              DateTime.now().toIso8601String()),
      estado: json['estado'] as String? ?? json['status'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      ubicacion: json['ubicacion'] as String? ?? json['location'] as String?,
      latitud: json['latitud'] != null
          ? (json['latitud'] as num).toDouble()
          : (json['lat'] != null
              ? (json['lat'] as num).toDouble()
              : null),
      longitud: json['longitud'] != null
          ? (json['longitud'] as num).toDouble()
          : (json['lng'] != null
              ? (json['lng'] as num).toDouble()
              : null),
      costo: json['costo'] != null ? (json['costo'] as num).toDouble() : 0.0,
      esCiclico: json['esCiclico'] as bool? ?? false,
      frecuenciaCiclico: json['frecuenciaCiclico'] as String?,
      proximaFecha: json['proximaFecha'] != null
          ? DateTime.tryParse(json['proximaFecha'] as String)
          : null,
      empleadosAsignados: json['empleadosAsignados'] != null
          ? List<String>.from(json['empleadosAsignados'] as List)
          : const [],
      clientesAsignados: json['clientesAsignados'] != null
          ? List<String>.from(json['clientesAsignados'] as List)
          : const [],
    );
  }

  /// Converts this [Job] into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titulo': titulo,
      'cliente': cliente,
      'fechaInicio': fechaInicio.toIso8601String(),
      'fechaFin': fechaFin.toIso8601String(),
      'estado': estado,
      'descripcion': descripcion,
      if (ubicacion != null) 'ubicacion': ubicacion,
      if (latitud != null) 'latitud': latitud,
      if (longitud != null) 'longitud': longitud,
      'costo': costo,
      'esCiclico': esCiclico,
      if (frecuenciaCiclico != null)
        'frecuenciaCiclico': frecuenciaCiclico,
      if (proximaFecha != null)
        'proximaFecha': proximaFecha!.toIso8601String(),
      if (empleadosAsignados.isNotEmpty)
        'empleadosAsignados': empleadosAsignados,
      if (clientesAsignados.isNotEmpty)
        'clientesAsignados': clientesAsignados,
    };
  }
}

/// Alias para compatibilidad con código existente.
///
/// Algunos widgets y controladores siguen refiriéndose al tipo `Job`.
/// Esta definición hace que `Job` sea un alias de [Trabajo], por lo
/// que ambos nombres pueden usarse indistintamente.
typedef Job = Trabajo;
