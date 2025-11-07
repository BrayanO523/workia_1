import 'package:flutter/foundation.dart';

/// Model representing an activity recorded for a job.
@immutable
class Actividad {
  /// Unique identifier of the job associated with this activity.  Use
  /// this field to link an activity to its parent job.  If no job is
  /// associated, leave this empty.
  final String trabajoId;
  final String id;
  final String empleadoId;
  final DateTime fechaActividad;
  final String descripcion;
  final double horasTrabajadas;
  final MaterialesUsados? materialesUsados;
  final String notas;

  const Actividad({
    this.trabajoId = '',
    this.id = '',
    required this.empleadoId,
    required this.fechaActividad,
    required this.descripcion,
    required this.horasTrabajadas,
    this.materialesUsados,
    this.notas = '',
  });

  factory Actividad.fromJson(Map<String, dynamic> json) {
    return Actividad(
      trabajoId: json['trabajoId'] as String? ?? '',
      id: json['id'] as String? ?? '',
      empleadoId: json['empleadoId'] as String? ?? '',
      fechaActividad: DateTime.parse(
        json['fechaActividad'] as String? ??
            DateTime.now().toIso8601String(),
      ),
      descripcion: json['descripcion'] as String? ?? '',
      horasTrabajadas:
          (json['horasTrabajadas'] as num?)?.toDouble() ?? 0.0,
      materialesUsados: json['materialesUsados'] != null
          ? MaterialesUsados.fromJson(
              json['materialesUsados'] as Map<String, dynamic>)
          : null,
      notas: json['notas'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trabajoId': trabajoId,
      'id': id,
      'empleadoId': empleadoId,
      'fechaActividad': fechaActividad.toIso8601String(),
      'descripcion': descripcion,
      'horasTrabajadas': horasTrabajadas,
      'materialesUsados': materialesUsados?.toJson(),
      'notas': notas,
    };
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
      cantidad: json['cantidad'] as int? ?? 0,
      precioUnitario:
          (json['precioUnitario'] as num?)?.toDouble() ?? 0.0,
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
