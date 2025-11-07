import 'package:flutter/foundation.dart';

/// Model representing an AI-generated message awaiting approval.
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
  });

  factory MensajeIA.fromJson(Map<String, dynamic> json) {
    return MensajeIA(
      id: json['id'] as String? ?? '',
      empresaId: json['empresaId'] as String? ?? '',
      clienteId: json['clienteId'] as String? ?? '',
      trabajoId: json['trabajoId'] as String? ?? '',
      aprobadoPor: json['aprobadoPor'] as String? ?? '',
      fechaEnvio: DateTime.parse(
        json['fechaEnvio'] as String? ??
            DateTime.now().toIso8601String(),
      ),
      textoSugerido: json['textoSugerido'] as String? ?? '',
      canal: json['canal'] as String? ?? '',
      estado: json['estado'] as String? ?? '',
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
    };
  }
}
