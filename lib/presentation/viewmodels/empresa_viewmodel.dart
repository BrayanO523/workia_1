import 'package:flutter/foundation.dart';

import '../../domain/usecases/empresa/obtener_empresa.dart';
import '../../domain/usecases/empresa/actualizar_empresa.dart';
import '../../models/empresa.dart';

/// ViewModel para gestionar la configuración de la empresa.
class EmpresaViewModel extends ChangeNotifier {
  final ObtenerEmpresa _obtenerEmpresa;
  final ActualizarEmpresa _actualizarEmpresa;

  EmpresaViewModel(this._obtenerEmpresa, this._actualizarEmpresa);

  Empresa? _empresa;
  bool _cargando = false;

  Empresa? get empresa => _empresa;
  bool get cargando => _cargando;

  Future<void> cargarEmpresa() async {
    _cargando = true;
    notifyListeners();
    _empresa = await _obtenerEmpresa();
    _cargando = false;
    notifyListeners();
  }

  Future<void> guardar(Empresa empresa) async {
    await _actualizarEmpresa(empresa);
    _empresa = empresa;
    notifyListeners();
  }
}