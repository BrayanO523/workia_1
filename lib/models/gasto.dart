import 'package:flutter/foundation.dart';

/// Model representing an expense entry.
@immutable
class Gasto {
  /// Identificador único del gasto.  Corresponde al ID de documento
  /// cuando se almacena en Firestore.
  final String id;

  /// Fecha en la que se efectuó el gasto.
  final DateTime fechaGasto;

  /// Monto desembolsado para este gasto.
  final double monto;

  /// Identificador de la empresa responsable del gasto.
  final String empresaId;

  /// Indica si el gasto está activo.  Se utiliza para permitir
  /// anulaciones lógicas sin eliminar el documento.
  final bool activo;

  /// URL a una imagen o PDF del comprobante de gasto.
  final String urlComprobante;

  /// Identificador del tipo de gasto.  Corresponde al ID de un
  /// documento en la colección `tiposGasto`.
  final String idTipoGasto;

  /// Fecha de creación del documento en Firestore.  Puede ser nula
  /// cuando el gasto aún no se ha persistido.
  final DateTime? fechaCreacion;

  /// Fecha de la última actualización del documento en Firestore.
  final DateTime? fechaActualizacion;

  /// Usuario que creó el registro.  Reemplaza al campo `responsable`.
  final String creadoPor;

  /// Usuario que actualizó por última vez el registro.
  final String actualizadoPor;

  const Gasto({
    this.id = '',
    required this.fechaGasto,
    required this.monto,
    required this.empresaId,
    this.activo = true,
    this.urlComprobante = '',
    required this.idTipoGasto,
    this.fechaCreacion,
    this.fechaActualizacion,
    this.creadoPor = '',
    this.actualizadoPor = '',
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
    String? idTipoGasto,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
    String? creadoPor,
    String? actualizadoPor,
    String? responsable,
  }) {
    return Gasto(
      id: id ?? this.id,
      fechaGasto: fechaGasto ?? this.fechaGasto,
      monto: monto ?? this.monto,
      empresaId: empresaId ?? this.empresaId,
      activo: activo ?? this.activo,
      urlComprobante: urlComprobante ?? this.urlComprobante,
      idTipoGasto: idTipoGasto ?? this.idTipoGasto,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      creadoPor: creadoPor ?? responsable ?? this.creadoPor,
      actualizadoPor: actualizadoPor ?? responsable ?? this.actualizadoPor,
    );
  }

  factory Gasto.fromJson(Map<String, dynamic> json) {
    DateTime? _parseFecha(dynamic valor) {
      if (valor is DateTime) return valor;
      if (valor is String) return DateTime.tryParse(valor);
      if (valor is Map && valor['__type__'] == 'timestamp') {
        final seconds = valor['_seconds'] as int?;
        final nanos = valor['_nanoseconds'] as int?;
        if (seconds != null && nanos != null) {
          return DateTime.fromMillisecondsSinceEpoch(
              seconds * 1000 + nanos ~/ 1000000);
        }
      }
      return null;
    }
    return Gasto(
      id: json['id'] as String? ?? '',
      fechaGasto: _parseFecha(json['fechaGasto'] ?? json['fecha_gasto']) ??
          DateTime.now(),
      monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
      empresaId:
          json['empresaId'] as String? ?? json['id_empresa'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      urlComprobante: json['urlComprobante'] as String? ??
          json['url_comprobante'] as String? ??
          '',
      idTipoGasto: json['idTipoGasto'] as String? ??
          json['idtipogasto'] as String? ??
          '',
      fechaCreacion:
          _parseFecha(json['fechaCreacion'] ?? json['fecha_creacion']),
      fechaActualizacion:
          _parseFecha(json['fechaActualizacion'] ?? json['fecha_actualizacion']),
      creadoPor: json['creadoPor'] as String? ??
          json['responsable'] as String? ??
          '',
      actualizadoPor: json['actualizadoPor'] as String? ??
          json['responsable'] as String? ??
          '',
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'id': id,
      'fechaGasto': fechaGasto.toIso8601String(),
      'monto': monto,
      'empresaId': empresaId,
      'activo': activo,
      'urlComprobante': urlComprobante,
      'idTipoGasto': idTipoGasto,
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