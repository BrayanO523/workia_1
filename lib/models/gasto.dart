import 'package:flutter/foundation.dart';

/// Model representing an expense entry.
@immutable
class Gasto {
  final String id;
  final DateTime fechaGasto;
  final double monto;
  final String empresaId;
  final bool activo;
  final String urlComprobante;
  final String responsable;
  final String idTipoGasto;

  const Gasto({
    this.id = '',
    required this.fechaGasto,
    required this.monto,
    required this.empresaId,
    this.activo = true,
    this.urlComprobante = '',
    this.responsable = '',
    required this.idTipoGasto,
  });

  /// Devuelve una copia del gasto con campos modificados.
  ///
  /// Permite crear una nueva instancia de [Gasto] tomando la
  /// existente como base.  Se utiliza para actualizar campos
  /// individuales de forma inmutable.
  Gasto copyWith({
    String? id,
    DateTime? fechaGasto,
    double? monto,
    String? empresaId,
    bool? activo,
    String? urlComprobante,
    String? responsable,
    String? idTipoGasto,
  }) {
    return Gasto(
      id: id ?? this.id,
      fechaGasto: fechaGasto ?? this.fechaGasto,
      monto: monto ?? this.monto,
      empresaId: empresaId ?? this.empresaId,
      activo: activo ?? this.activo,
      urlComprobante: urlComprobante ?? this.urlComprobante,
      responsable: responsable ?? this.responsable,
      idTipoGasto: idTipoGasto ?? this.idTipoGasto,
    );
  }

  factory Gasto.fromJson(Map<String, dynamic> json) {
    return Gasto(
      id: json['id'] as String? ?? '',
      fechaGasto: DateTime.parse(
        json['fechaGasto'] as String? ??
            DateTime.now().toIso8601String(),
      ),
      monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
      empresaId: json['empresaId'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      urlComprobante: json['urlComprobante'] as String? ?? '',
      responsable: json['responsable'] as String? ?? '',
      idTipoGasto: json['idTipoGasto'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fechaGasto': fechaGasto.toIso8601String(),
      'monto': monto,
      'empresaId': empresaId,
      'activo': activo,
      'urlComprobante': urlComprobante,
      'responsable': responsable,
      'idTipoGasto': idTipoGasto,
    };
  }
}
