import 'package:flutter/foundation.dart';

/// Model representing an AI-generated message awaiting approval.
@immutable
class DestinatarioMensajeIA {
  final String rol;
  final String email;
  final String nombre;
  final String estado;
  final String entregadoA;
  final DateTime? ultimoEnvio;
  final String detalleError;

  const DestinatarioMensajeIA({
    required this.rol,
    required this.email,
    required this.nombre,
    this.estado = 'pendiente',
    this.entregadoA = '',
    this.ultimoEnvio,
    this.detalleError = '',
  });

  factory DestinatarioMensajeIA.fromJson(Map<String, dynamic> json) {
    return DestinatarioMensajeIA(
      rol: json['rol'] as String? ?? '',
      email: json['email'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      estado: json['estado'] as String? ?? 'pendiente',
      entregadoA:
          json['entregadoA'] as String? ?? json['entregado_a'] as String? ?? '',
      ultimoEnvio: _parseDate(json['ultimo_envio']),
      detalleError: json['detalle_error'] as String? ?? '',
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'rol': rol,
      'email': email,
      'nombre': nombre,
      'estado': estado,
      if (entregadoA.isNotEmpty) 'entregadoA': entregadoA,
      if (ultimoEnvio != null) 'ultimo_envio': ultimoEnvio!.toIso8601String(),
      if (detalleError.isNotEmpty) 'detalle_error': detalleError,
    };
  }
}

@immutable
class MensajeIA {
  final String id;
  final String empresaId;
  final String clienteId;
  final String trabajoId;
  final String aprobadoPor;
  final DateTime fechaEnvio;
  final String textoSugerido;
  final String canal;
  final String estado;
  final List<DestinatarioMensajeIA> destinatarios;

  const MensajeIA({
    this.id = '',
    required this.empresaId,
    required this.clienteId,
    required this.trabajoId,
    this.aprobadoPor = '',
    required this.fechaEnvio,
    required this.textoSugerido,
    required this.canal,
    required this.estado,
    this.destinatarios = const [],
  });

  factory MensajeIA.fromJson(Map<String, dynamic> json) {
    return MensajeIA(
      id: json['id'] as String? ?? '',
      empresaId: json['empresaId'] as String? ?? '',
      clienteId: json['clienteId'] as String? ?? '',
      trabajoId: json['trabajoId'] as String? ?? '',
      aprobadoPor: json['aprobadoPor'] as String? ?? '',
      fechaEnvio: DateTime.parse(
        json['fechaEnvio'] as String? ?? DateTime.now().toIso8601String(),
      ),
      textoSugerido: json['textoSugerido'] as String? ?? '',
      canal: json['canal'] as String? ?? '',
      estado: json['estado'] as String? ?? '',
      destinatarios:
          (json['destinatarios'] as List?)
              ?.whereType<Map>()
              .map(
                (entry) => DestinatarioMensajeIA.fromJson(
                  Map<String, dynamic>.from(entry),
                ),
              )
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'empresaId': empresaId,
      'clienteId': clienteId,
      'trabajoId': trabajoId,
      'aprobadoPor': aprobadoPor,
      'fechaEnvio': fechaEnvio.toIso8601String(),
      'textoSugerido': textoSugerido,
      'canal': canal,
      'estado': estado,
      if (destinatarios.isNotEmpty)
        'destinatarios': destinatarios.map((e) => e.toJson()).toList(),
    };
  }
}
