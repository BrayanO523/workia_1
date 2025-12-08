import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:workia/models/trabajo_asignado.dart';
import 'package:workia/models/actividad.dart';
import 'package:workia/presentation/viewmodels/actividades_viewmodel.dart';
import 'package:workia/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:workia/widgets/activity_item.dart';
import 'package:workia/widgets/activity_dialog.dart';
import 'package:workia/l10n/app_localizations.dart';

/// Página que muestra las actividades registradas para una
/// asignación de trabajo y permite registrar nuevas actividades.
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
  /// AppBar.
  final String tituloTrabajo;

  /// Rol del usuario actual.
  final String role;

  /// Identificador del usuario autenticado.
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
      // Usar la nueva carga robusta por Cliente + Trabajo para asegurar que
      // se muestren todas las actividades, incluso si el ID de asignación
      // no coincide (casos legacy o creados desde otra vista).
      actividadesVM.cargarActividadesPorCliente(
        widget.asignacion.trabajoId,
        widget.asignacion.clienteId,
        widget.asignacion.empresaId,
        widget.asignacion.id, // Usar este ID como clave para el mapa local
      );
      // Asegurar que la lista de usuarios esté cargada para mostrar
      // el nombre del técnico.
      final usuariosVM = context.read<UsuariosViewModel>();
      if (usuariosVM.usuarios.isEmpty) {
        usuariosVM.cargarUsuarios(widget.asignacion.empresaId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final asig = widget.asignacion;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.activitiesForJobTitle(widget.tituloTrabajo)),
      ),
      body: Consumer<ActividadesViewModel>(
        builder: (context, actividadesVM, _) {
          final actividades = actividadesVM.obtenerActividades(asig.id);

          if (actividadesVM.cargando) {
            return const Center(child: CircularProgressIndicator());
          }
          if (actividades.isEmpty) {
            return Center(child: Text(t.noActivitiesMessage));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: actividades.length,
            itemBuilder: (context, index) {
              final act = actividades[index];
              return ActivityItem(
                actividad: act,
                showClient: false,
                onEdit: () => _showEditActivityDialog(context, act),
                onDelete: () => _deleteActivity(context, act),
              );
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
  /// vinculada al trabajo asignado.
  void _showAddActivityDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return ActivityDialog(
          trabajoId: widget.asignacion.trabajoId,
          trabajoAsignadoId: widget.asignacion.id,
          clienteId: widget.asignacion.clienteId,
          empresaId: widget.asignacion.empresaId,
          userId: widget.userId,
          userName: widget
              .userId, // Usamos userId como nombre si no hay más info disponible aquí
        );
      },
    );
  }

  void _showEditActivityDialog(BuildContext context, Actividad activity) {
    showDialog(
      context: context,
      builder: (context) {
        return ActivityDialog(
          trabajoId: widget.asignacion.trabajoId,
          trabajoAsignadoId: widget.asignacion.id,
          clienteId: widget.asignacion.clienteId,
          empresaId: widget.asignacion.empresaId,
          userId: widget.userId,
          userName: widget.userId,
          existingActivity: activity,
        );
      },
    );
  }

  Future<void> _deleteActivity(BuildContext context, Actividad activity) async {
    final t = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(t.confirmDeleteTitle),
          content: Text(t.confirmDeleteActivityMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancelButton),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                t.deleteButton,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true && context.mounted) {
      final actividadesVM = context.read<ActividadesViewModel>();
      await actividadesVM.eliminar(
        activity.id,
        widget.asignacion.id,
        widget.asignacion.empresaId,
      );
    }
  }
}
