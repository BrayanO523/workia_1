import 'package:flutter/foundation.dart';

/// Model representing a user account.
@immutable
class Usuario {
  final String id;
  final String nombre;
  final String email;
  final bool activo;
  final String idEmpresa;
  final String telefono;
  final String perfilId;

  const Usuario({
    this.id = '',
    required this.nombre,
    required this.email,
    this.activo = true,
    required this.idEmpresa,
    this.telefono = '',
    required this.perfilId,
  });

  /// Devuelve una copia del usuario con campos modificados.
  ///
  /// Este método permite actualizar parcialmente un usuario de
  /// manera inmutable.  Si un argumento es nulo se conserva el
  /// valor actual.
  Usuario copyWith({
    String? id,
    String? nombre,
    String? email,
    bool? activo,
    String? idEmpresa,
    String? telefono,
    String? perfilId,
  }) {
    return Usuario(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      email: email ?? this.email,
      activo: activo ?? this.activo,
      idEmpresa: idEmpresa ?? this.idEmpresa,
      telefono: telefono ?? this.telefono,
      perfilId: perfilId ?? this.perfilId,
    );
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      email: json['email'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      idEmpresa: json['idEmpresa'] as String? ?? '',
      telefono: json['telefono'] as String? ?? '',
      perfilId: json['perfilId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'email': email,
      'activo': activo,
      'idEmpresa': idEmpresa,
      'telefono': telefono,
      'perfilId': perfilId,
    };
  }
}
