import 'package:flutter/foundation.dart';

/// Model representing basic information about a company.
///
/// This entity stores contact and profile details for the company
/// operating the STGF system.  When connecting to Firestore this
/// model can be populated directly from a document.  For the
/// purposes of this prototype it holds data in memory via the
/// [CompanyController].
@immutable
class Empresa {
  final String id;
  final String nombreComercial;
  final String razonSocial;
  final String telefono;
  final String direccion;
  final String email;
  final String logoUrl;
  final bool activo;

  /// Fecha en la que se creó el registro de empresa.  Sirve para
  /// llevar un control de auditoría cuando se utilice una base
  /// de datos como Firestore.  Si no se especifica, será nula.
  final DateTime? fechaCreacion;

  /// Fecha de la última actualización del registro.  Se actualiza
  /// cada vez que se modifica cualquier campo de la empresa.
  final DateTime? fechaActualizacion;

  /// Nombre del usuario o administrador responsable de la última
  /// modificación de los datos de la empresa.  Útil para saber
  /// quién realizó el cambio.
  final String responsable;

  /// Coordenadas de ubicación de la empresa.  Se utilizan para
  /// mostrar la sede en el mapa.  Si no se proporcionan, serán
  /// nulas.
  final double? latitud;
  final double? longitud;

  const Empresa({
    this.id = '',
    this.nombreComercial = '',
    this.razonSocial = '',
    this.telefono = '',
    this.direccion = '',
    this.email = '',
    this.logoUrl = '',
    this.activo = true,
    this.fechaCreacion,
    this.fechaActualizacion,
    this.responsable = '',
    this.latitud,
    this.longitud,
  });

  /// Creates a new [Empresa] from a JSON map.  Missing keys will
  /// default to empty strings.
  factory Empresa.fromJson(Map<String, dynamic> json) {
    return Empresa(
      id: json['id'] as String? ?? '',
      nombreComercial: json['nombreComercial'] as String? ?? '',
      razonSocial: json['razonSocial'] as String? ?? '',
      telefono: json['telefono'] as String? ?? '',
      direccion: json['direccion'] as String? ?? '',
      email: json['email'] as String? ?? '',
      logoUrl: json['logoUrl'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      fechaCreacion: json['fechaCreacion'] != null
          ? DateTime.tryParse(json['fechaCreacion'] as String)
          : null,
      fechaActualizacion: json['fechaActualizacion'] != null
          ? DateTime.tryParse(json['fechaActualizacion'] as String)
          : null,
      responsable: json['responsable'] as String? ?? '',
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
    );
  }

  /// Converts this [Empresa] into a JSON map for persistence or
  /// interchange.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombreComercial': nombreComercial,
      'razonSocial': razonSocial,
      'telefono': telefono,
      'direccion': direccion,
      'email': email,
      'logoUrl': logoUrl,
      'activo': activo,
      if (fechaCreacion != null)
        'fechaCreacion': fechaCreacion!.toIso8601String(),
      if (fechaActualizacion != null)
        'fechaActualizacion': fechaActualizacion!.toIso8601String(),
      'responsable': responsable,
      if (latitud != null) 'latitud': latitud,
      if (longitud != null) 'longitud': longitud,
    };
  }

  /// Returns a copy of this [Empresa] with some fields replaced.
  Empresa copyWith({
    String? id,
    String? nombreComercial,
    String? razonSocial,
    String? telefono,
    String? direccion,
    String? email,
    String? logoUrl,
    bool? activo,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
    String? responsable,
    double? latitud,
    double? longitud,
  }) {
    return Empresa(
      id: id ?? this.id,
      nombreComercial: nombreComercial ?? this.nombreComercial,
      razonSocial: razonSocial ?? this.razonSocial,
      telefono: telefono ?? this.telefono,
      direccion: direccion ?? this.direccion,
      email: email ?? this.email,
      logoUrl: logoUrl ?? this.logoUrl,
      activo: activo ?? this.activo,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      responsable: responsable ?? this.responsable,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
    );
  }
}