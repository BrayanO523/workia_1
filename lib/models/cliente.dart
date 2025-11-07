import 'package:flutter/foundation.dart';

/// Model representing a client (cliente) entity.
@immutable
class Cliente {
  final String id;
  final String nombre;
  final String razonSocial;
  final String personaContacto;
  final String telefono;
  final String correo;
  final String direccion;
  final bool activo;

  /// Optional latitude of the client's location.  When
  /// provided this can be used to display a mini map in the
  /// clients list or detail view.
  final double? lat;

  /// Optional longitude of the client's location.
  final double? lng;

  const Cliente({
    this.id = '',
    required this.nombre,
    required this.razonSocial,
    required this.personaContacto,
    required this.telefono,
    required this.correo,
    required this.direccion,
    this.activo = true,
    this.lat,
    this.lng,
  });

  /// Devuelve una copia del cliente con algunos campos modificados.
  ///
  /// Este método es útil para actualizar de manera inmutable un
  /// cliente existente.  Si un parámetro es nulo se mantiene el
  /// valor original de la instancia.
  Cliente copyWith({
    String? id,
    String? nombre,
    String? razonSocial,
    String? personaContacto,
    String? telefono,
    String? correo,
    String? direccion,
    bool? activo,
    double? lat,
    double? lng,
  }) {
    return Cliente(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      razonSocial: razonSocial ?? this.razonSocial,
      personaContacto: personaContacto ?? this.personaContacto,
      telefono: telefono ?? this.telefono,
      correo: correo ?? this.correo,
      direccion: direccion ?? this.direccion,
      activo: activo ?? this.activo,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
    );
  }

  factory Cliente.fromJson(Map<String, dynamic> json) {
    return Cliente(
      id: json['id'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      razonSocial: json['razonSocial'] as String? ?? '',
      personaContacto: json['personaContacto'] as String? ?? '',
      telefono: json['telefono'] as String? ?? '',
      correo: json['correo'] as String? ?? '',
      direccion: json['direccion'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      lat: json['lat'] != null ? (json['lat'] as num).toDouble() : null,
      lng: json['lng'] != null ? (json['lng'] as num).toDouble() : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'razonSocial': razonSocial,
      'personaContacto': personaContacto,
      'telefono': telefono,
      'correo': correo,
      'direccion': direccion,
      'activo': activo,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    };
  }
}
