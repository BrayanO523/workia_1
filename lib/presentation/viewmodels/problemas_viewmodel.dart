import 'package:flutter/foundation.dart';

import '../../domain/usecases/problemas/obtener_problemas.dart';
import '../../domain/usecases/problemas/agregar_problema.dart';
import '../../domain/usecases/problemas/ignorar_problema.dart';
import '../../domain/usecases/problemas/resolver_problema.dart';
import '../../models/problem.dart';

/// ViewModel para gestionar problemas reportados por técnicos.
class ProblemasViewModel extends ChangeNotifier {
  final ObtenerProblemasPendientes _obtenerProblemas;
  final AgregarProblema _agregarProblema;
  final IgnorarProblema _ignorarProblema;
  final ResolverProblema _resolverProblema;

  ProblemasViewModel(
    this._obtenerProblemas,
    this._agregarProblema,
    this._ignorarProblema,
    this._resolverProblema,
  );

  List<Problema> _problemas = [];
  bool _cargando = false;

  List<Problema> get problemas => _problemas;
  bool get cargando => _cargando;

  Future<void> cargarProblemas() async {
    _cargando = true;
    notifyListeners();
    _problemas = await _obtenerProblemas();
    _cargando = false;
    notifyListeners();
  }

  Future<void> agregar(Problema problema) async {
    await _agregarProblema(problema);
    await cargarProblemas();
  }

  Future<void> ignorar(int indice) async {
    await _ignorarProblema(indice);
    await cargarProblemas();
  }

  Future<void> resolver(int indice) async {
    await _resolverProblema(indice);
    await cargarProblemas();
  }
}