import 'package:flutter/foundation.dart';

/// Model representing an activity recorded for a job.
@immutable
class Actividad {
  /// Identificador del documento de la actividad.  Cuando se almacena
  /// en Firestore este valor corresponde al ID del documento.
  final String id;

  /// Identificador del trabajo asociado en el catálogo (opcional).
  final String trabajoId;

  /// Identificador del trabajo asignado al que pertenece esta actividad.
  /// Este campo es obligatorio para vincular la actividad con el
  /// documento en la colección `trabajosAsignados`.
  final String trabajoAsignadoId;

  /// Identificador del cliente al que pertenece la actividad.  Se
  /// utiliza para consultas agrupadas por cliente.
  final String clienteId;

  /// Identificador de la empresa a la que pertenece la actividad.
  final String empresaId;

  /// Identificador del técnico que realizó la actividad (corresponde
  /// al uid del usuario autenticado).
  final String tecnicoId;

  /// Nombre del técnico que realizó la actividad.  Se almacena como
  /// caché para evitar lecturas adicionales al mostrar los datos.
  final String tecnicoNombre;

  /// Fecha en la que se realizó la actividad.
  final DateTime fechaActividad;

  /// Descripción detallada de la actividad realizada.
  final String descripcion;

  /// Número de horas trabajadas en esta actividad.
  final double horasTrabajadas;

  /// Materiales utilizados durante la actividad.  Puede ser nulo si no
  /// se utilizaron materiales.
  final MaterialesUsados? materialesUsados;

  /// Notas adicionales de la actividad.
  final String notas;

  /// Indica si la actividad está activa.  Se usa para anulaciones
  /// lógicas sin eliminar el documento de Firestore.
  final bool activo;

  /// Usuario que creó el registro.
  final String creadoPor;

  /// Usuario que actualizó por última vez el registro.
  final String actualizadoPor;

  /// Fecha de creación del documento.
  final DateTime? fechaCreacion;

  /// Fecha de la última actualización del documento.
  final DateTime? fechaActualizacion;

  const Actividad({
    this.id = '',
    this.trabajoId = '',
    required this.trabajoAsignadoId,
    required this.clienteId,
    required this.empresaId,
    required this.tecnicoId,
    required this.tecnicoNombre,
    required this.fechaActividad,
    required this.descripcion,
    required this.horasTrabajadas,
    this.materialesUsados,
    this.notas = '',
    this.activo = true,
    this.creadoPor = '',
    this.actualizadoPor = '',
    this.fechaCreacion,
    this.fechaActualizacion,
  });

  /// Compatibilidad con versiones anteriores: alias para acceder al
  /// identificador y nombre del técnico utilizando los nombres
  /// tradicionales de `empleadoId` y `empleadoNombre`.  Estas
  /// propiedades devuelven los valores de [tecnicoId] y
  /// [tecnicoNombre], respectivamente.
  String get empleadoId => tecnicoId;

  String get empleadoNombre => tecnicoNombre;

  factory Actividad.fromJson(Map<String, dynamic> json) {
    DateTime? _parseFecha(dynamic valor) {
      if (valor == null) return null;
      if (valor is DateTime) return valor;
      if (valor is String && valor.isNotEmpty) {
        return DateTime.tryParse(valor);
      }
      if (valor is Map && valor['__type__'] == 'timestamp') {
        final seconds = valor['_seconds'] as int?;
        final nanos = valor['_nanoseconds'] as int?;
        if (seconds != null && nanos != null) {
          return DateTime.fromMillisecondsSinceEpoch(
            seconds * 1000 + nanos ~/ 1000000,
          );
        }
      }
      return null;
    }

    return Actividad(
      id: json['id'] as String? ?? '',
      trabajoId: json['trabajoId'] as String? ?? '',
      trabajoAsignadoId: json['trabajoAsignadoId'] as String? ?? '',
      clienteId:
          json['clienteId'] as String? ?? json['id_cliente'] as String? ?? '',
      empresaId:
          json['empresaId'] as String? ?? json['id_empresa'] as String? ?? '',
      tecnicoId:
          json['tecnicoId'] as String? ?? json['empleadoId'] as String? ?? '',
      tecnicoNombre:
          json['tecnicoNombre'] as String? ??
          json['empleadoNombre'] as String? ??
          '',
      fechaActividad:
          _parseFecha(json['fechaActividad'] ?? json['fechaActividad']) ??
          DateTime.now(),
      descripcion: json['descripcion'] as String? ?? '',
      horasTrabajadas: (json['horasTrabajadas'] as num?)?.toDouble() ?? 0.0,
      materialesUsados: json['materialesUsados'] != null
          ? MaterialesUsados.fromJson(
              Map<String, dynamic>.from(json['materialesUsados'] as Map),
            )
          : (json['materialNombre'] != null)
          ? MaterialesUsados(
              nombre: json['materialNombre'] as String? ?? '',
              cantidad: (json['materialCantidad'] as num?)?.toInt() ?? 0,
              precioUnitario:
                  (json['materialCostoUnitario'] as num?)?.toDouble() ?? 0.0,
            )
          : null,
      notas: json['notas'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      creadoPor:
          json['creadoPor'] as String? ?? json['responsable'] as String? ?? '',
      actualizadoPor:
          json['actualizadoPor'] as String? ??
          json['responsable'] as String? ??
          '',
      fechaCreacion: _parseFecha(
        json['fechaCreacion'] ?? json['fecha_creacion'],
      ),
      fechaActualizacion: _parseFecha(
        json['fechaActualizacion'] ?? json['fecha_actualizacion'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'id': id,
      if (trabajoId.isNotEmpty) 'trabajoId': trabajoId,
      'trabajoAsignadoId': trabajoAsignadoId,
      'clienteId': clienteId,
      'empresaId': empresaId,
      'tecnicoId': tecnicoId,
      'tecnicoNombre': tecnicoNombre,
      'fechaActividad': fechaActividad.toIso8601String(),
      'descripcion': descripcion,
      'horasTrabajadas': horasTrabajadas,
      if (materialesUsados != null)
        'materialesUsados': materialesUsados!.toJson(),
      'notas': notas,
      'activo': activo,
      'creadoPor': creadoPor,
      'actualizadoPor': actualizadoPor,
    };
    if (fechaCreacion != null) {
      data['fechaCreacion'] = fechaCreacion!.toIso8601String();
    }
    if (fechaActualizacion != null) {
      data['fechaActualizacion'] = fechaActualizacion!.toIso8601String();
    }
    return data;
  }
}

/// Nested model representing materials used during an activity.
@immutable
class MaterialesUsados {
  final String nombre;
  final int cantidad;
  final double precioUnitario;

  const MaterialesUsados({
    required this.nombre,
    required this.cantidad,
    required this.precioUnitario,
  });

  factory MaterialesUsados.fromJson(Map<String, dynamic> json) {
    return MaterialesUsados(
      nombre: json['nombre'] as String? ?? '',
      cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
      precioUnitario: (json['precioUnitario'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'cantidad': cantidad,
      'precioUnitario': precioUnitario,
    };
  }
}
