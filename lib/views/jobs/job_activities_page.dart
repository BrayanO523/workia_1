import 'package:flutter/material.dart';
// Importar UsuariosViewModel para obtener el nombre del técnico
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:provider/provider.dart';

import 'package:anubis_gpt_logo/models/trabajo_asignado.dart';
import 'package:anubis_gpt_logo/models/actividad.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/actividades_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/widgets/activity_item.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

/// Página que muestra las actividades registradas para un trabajo
/// determinado y permite agregar nuevas actividades.  Cada
/// actividad almacena la descripción, horas trabajadas, fecha y
/// notas.  Al agregar una actividad se guarda de manera local
/// mediante el [TrabajosViewModel].
/// Página que muestra las actividades registradas para una
/// asignación de trabajo y permite registrar nuevas actividades.
///
/// En esta versión las actividades se recuperan y persisten
/// utilizando un [ActividadesViewModel], el cual delega en un
/// repositorio que se conecta a la colección `actividades` de
/// Firestore.  Cada actividad está ligada a un documento de
/// [TrabajoAsignado] mediante el campo `trabajoAsignadoId` y
/// opcionalmente al catálogo de trabajos a través de `trabajoId`.
class JobActivitiesPage extends StatefulWidget {
  const JobActivitiesPage({
    super.key,
    required this.asignacion,
    required this.tituloTrabajo,
    required this.role,
    required this.userId,
  });

  /// Asignación de trabajo sobre la cual se mostrarán y
  /// registrarán actividades.
  final TrabajoAsignado asignacion;

  /// Título del trabajo original, utilizado para mostrar en la
  /// AppBar.  El modelo de asignación no almacena el título del
  /// catálogo, por lo que se pasa como parámetro.
  final String tituloTrabajo;

  /// Rol del usuario actual (por ejemplo, "PERF_TEC" o "PERF_ADMIN").
  final String role;

  /// Identificador del usuario autenticado.  Se utiliza como
  /// técnicoId, tecnicoNombre, creadoPor y actualizadoPor en las
  /// actividades.
  final String userId;

  @override
  State<JobActivitiesPage> createState() => _JobActivitiesPageState();
}

class _JobActivitiesPageState extends State<JobActivitiesPage> {
  @override
  void initState() {
    super.initState();
    // Cargar actividades para la asignación actual cuando se crea la página.
    final actividadesVM = context.read<ActividadesViewModel>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      actividadesVM.cargarActividades(widget.asignacion.id);
      // Asegurar que la lista de usuarios esté cargada para mostrar
      // el nombre del técnico.  Si la lista está vacía se
      // solicita cargar usuarios desde el repositorio.
      final usuariosVM = context.read<UsuariosViewModel>();
      if (usuariosVM.usuarios.isEmpty) {
        usuariosVM.cargarUsuarios();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final asig = widget.asignacion;
    return Scaffold(
      appBar: AppBar(title: Text('Actividades - ${widget.tituloTrabajo}')),
      body: Consumer<ActividadesViewModel>(
        builder: (context, actividadesVM, _) {
          final actividades = actividadesVM.obtenerActividades(asig.id);
          if (actividadesVM.cargando) {
            return const Center(child: CircularProgressIndicator());
          }
          if (actividades.isEmpty) {
            return const Center(child: Text('No hay actividades registradas.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: actividades.length,
            itemBuilder: (context, index) {
              final act = actividades[index];
              return ActivityItem(actividad: act, showClient: false);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddActivityDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Muestra un cuadro de diálogo para registrar una nueva actividad
  /// vinculada al trabajo asignado.  Se incluyen campos para la
  /// descripción, horas, notas y materiales opcionales.  La nueva
  /// actividad se guarda en la base de datos a través del
  /// [ActividadesViewModel].
  void _showAddActivityDialog(BuildContext context) {
    final descController = TextEditingController();
    final horasController = TextEditingController();
    final notasController = TextEditingController();
    final materialNombreController = TextEditingController();
    final materialCantidadController = TextEditingController();
    final materialCostoController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Registrar actividad'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: horasController,
                  decoration: const InputDecoration(
                    labelText: 'Horas trabajadas',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notasController,
                  decoration: const InputDecoration(
                    labelText: 'Notas (opcional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: materialNombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del material (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: materialCantidadController,
                  decoration: const InputDecoration(
                    labelText: 'Cantidad de material (opcional)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: materialCostoController,
                  decoration: const InputDecoration(
                    labelText: 'Costo unitario (opcional)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context)!.cancelButton),
            ),
            ElevatedButton(
              onPressed: () async {
                final desc = descController.text.trim();
                final notas = notasController.text.trim();
                final horasStr = horasController.text.trim();
                if (desc.isEmpty || horasStr.isEmpty) {
                  return;
                }
                final horas = double.tryParse(horasStr) ?? 0.0;
                final matNombre = materialNombreController.text.trim();
                final matCantStr = materialCantidadController.text.trim();
                final matCostoStr = materialCostoController.text.trim();
                final int? matCantidad = matCantStr.isNotEmpty
                    ? int.tryParse(matCantStr)
                    : null;
                final double? matCosto = matCostoStr.isNotEmpty
                    ? double.tryParse(matCostoStr)
                    : null;
                // Obtener la asignación asociada y preparar el modelo de actividad.
                final asig = widget.asignacion;
                // Obtener el nombre del técnico desde UsuariosViewModel.
                final usuariosVM = context.read<UsuariosViewModel>();
                String tecnicoNombre = widget.userId;
                try {
                  final usuario = usuariosVM.usuarios.firstWhere(
                    (u) => u.id == widget.userId,
                  );
                  tecnicoNombre = usuario.nombre;
                } catch (_) {
                  // Si no se encuentra el usuario, se utiliza el id.
                  tecnicoNombre = widget.userId;
                }
                // Construir el objeto de materiales si se proporcionan todos los datos.
                MaterialesUsados? materiales;
                if (matNombre.isNotEmpty &&
                    matCantidad != null &&
                    matCosto != null) {
                  materiales = MaterialesUsados(
                    nombre: matNombre,
                    cantidad: matCantidad,
                    precioUnitario: matCosto,
                  );
                }
                final actividad = Actividad(
                  id: '',
                  trabajoId: asig.trabajoId,
                  trabajoAsignadoId: asig.id,
                  clienteId: asig.clienteId,
                  empresaId: asig.empresaId,
                  tecnicoId: widget.userId,
                  tecnicoNombre: tecnicoNombre,
                  fechaActividad: DateTime.now(),
                  descripcion: desc,
                  horasTrabajadas: horas,
                  materialesUsados: materiales,
                  notas: notas,
                  activo: true,
                  creadoPor: widget.userId,
                  actualizadoPor: widget.userId,
                  fechaCreacion: DateTime.now(),
                  fechaActualizacion: DateTime.now(),
                );
                // Guardar la actividad mediante el ViewModel.
                final actividadesVM = context.read<ActividadesViewModel>();
                await actividadesVM.agregar(actividad);
                // Actualizar también el mapa de actividades en TrabajosAsignadosViewModel
                // para que métricas como "Horas Registradas" se actualicen de inmediato.
                final trabajosAsignadosVM = context
                    .read<TrabajosAsignadosViewModel>();
                trabajosAsignadosVM.agregarActividad(asig.id, actividad);
                if (!mounted) return;
                Navigator.of(context).pop();
              },
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        );
      },
    );
  }
}
