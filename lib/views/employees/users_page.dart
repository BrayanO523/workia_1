import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:anubis_gpt_logo/views/employees/user_edit_page.dart';
import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/views/auth/register_page.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
// Importar dropdown_search para filtros con búsqueda.
import 'package:dropdown_search/dropdown_search.dart';
// Importar viewmodel y modelo de problemas para notificaciones.
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

/// Page listing and managing users.  This version leverages
/// [UsersController] to store and search users.  Administrators
/// can create new users via a registration form and edit or
/// delete existing users.  All data remains in memory until a
/// backend integration is added.
class UsersPage extends StatefulWidget {
  const UsersPage({
    super.key,
    required this.userName,
    required this.role,
    required this.userId,
    required this.empresaId,
  });
  final String userName;
  final String role;
  final String userId;
  final String empresaId;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final TextEditingController _searchController = TextEditingController();
  // Variables para filtros
  bool _filtrosVisibles = false;
  // Mostrar únicamente usuarios activos por defecto
  String _estadoFiltro = 'Activos';
  String _rolFiltro = 'Todos';
  // Almacena la lista filtrada por búsqueda.  Se combinará con los filtros de estado y rol en build().
  List<Usuario> _filteredUsers = [];

  /// Construye el panel de filtros para la página de usuarios.  Se
  /// utiliza dentro de un AnimatedSwitcher para animar su aparición
  /// y desaparición.  Incluye filtros para estado (activo/inactivo) y
  /// rol/perfil.  La primera opción de cada lista debe ser 'Todos'.
  Widget _buildFilterPanel() {
    return Row(
      children: [
        Expanded(
          child: DropdownSearch<String>(
            items: (String filter, LoadProps? loadProps) => const [
              'Todos',
              'Activos',
              'Inactivos',
            ],
            selectedItem: _estadoFiltro == 'Todos' ? null : _estadoFiltro,
            decoratorProps: const DropDownDecoratorProps(
              decoration: InputDecoration(
                labelText: 'Estado',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            popupProps: const PopupProps.menu(showSearchBox: true),
            onChanged: (String? value) {
              setState(() {
                _estadoFiltro = value ?? 'Todos';
              });
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownSearch<String>(
            items: (String filter, LoadProps? loadProps) => const [
              'Todos',
              'PERF_ADMIN',
              'PERF_FIN',
              'PERF_TEC',
            ],
            selectedItem: _rolFiltro == 'Todos' ? null : _rolFiltro,
            decoratorProps: const DropDownDecoratorProps(
              decoration: InputDecoration(
                labelText: 'Rol',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            popupProps: const PopupProps.menu(showSearchBox: true),
            onChanged: (String? value) {
              setState(() {
                _rolFiltro = value ?? 'Todos';
              });
            },
          ),
        ),
      ],
    );
  }

  /// Devuelve una etiqueta legible para el perfil dado.
  String _roleLabel(String perfilId) {
    switch (perfilId) {
      case 'PERF_ADMIN':
        return 'Administrador';
      case 'PERF_FIN':
        return 'Finanzas';
      case 'PERF_TEC':
        return 'Técnico';
      default:
        return perfilId;
    }
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UsuariosViewModel>().cargarUsuarios(widget.empresaId);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    setState(() {
      // La búsqueda se maneja filtrando _filteredUsers en build(); aquí solo actualizamos la lista base.
      final all = context.read<UsuariosViewModel>().usuarios;
      if (query.isEmpty) {
        _filteredUsers = all;
      } else {
        final lower = query.toLowerCase();
        _filteredUsers = all
            .where(
              (u) =>
                  u.nombre.toLowerCase().contains(lower) ||
                  u.email.toLowerCase().contains(lower) ||
                  u.perfilId.toLowerCase().contains(lower),
            )
            .toList();
      }
    });
  }

  /// Muestra un diálogo para ver problemas y reportar nuevos.  Este método
  /// ya no se utiliza porque la navegación a los problemas se centralizó
  /// en `ProblemsPage`.  Se mantiene como referencia y se ignora la
  /// advertencia de elemento no utilizado.
  // ignore: unused_element
  void _openProblemsDialog() {
    final problemasVM = context.read<ProblemasViewModel>();
    if (widget.role == 'PERF_ADMIN') {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          return StatefulBuilder(
            builder: (context, setStateModal) {
              final problems = problemasVM.problemas;
              return AlertDialog(
                title: const Text('Problemas Reportados'),
                content: SizedBox(
                  width: double.maxFinite,
                  child: problems.isEmpty
                      ? const Text('No hay problemas pendientes.')
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: problems.length,
                          itemBuilder: (context, index) {
                            final p = problems[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(p.details),
                                  if (p.address != null &&
                                      p.address!.isNotEmpty)
                                    Text(
                                      'Dirección: ${p.address!}',
                                      style: const TextStyle(
                                        color: Colors.black54,
                                      ),
                                    ),
                                  // Se eliminaron los botones para resolver o
                                  // ignorar problemas, de modo que el
                                  // administrador sólo consulte información.
                                ],
                              ),
                            );
                          },
                        ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                ],
              );
            },
          );
        },
      );
    } else {
      final List<Problema> myProblems = problemasVM.problemas
          .where((p) => p.reporterName == widget.userName)
          .toList();
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) {
          final titleController = TextEditingController();
          final detailsController = TextEditingController();
          final addressController = TextEditingController();
          final imageController = TextEditingController();
          return StatefulBuilder(
            builder: (context, setStateDialog) {
              return AlertDialog(
                title: const Text('Mis Problemas'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (myProblems.isEmpty)
                        const Text('No hay problemas reportados.')
                      else
                        SizedBox(
                          height: 200,
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: myProblems.length,
                            itemBuilder: (context, index) {
                              final p = myProblems[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(p.details),
                                    if (p.address != null &&
                                        p.address!.isNotEmpty)
                                      Text(
                                        'Dirección: ${p.address!}',
                                        style: const TextStyle(
                                          color: Colors.black54,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Reportar nuevo problema',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Título',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: detailsController,
                        decoration: const InputDecoration(
                          labelText: 'Detalles del problema',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: addressController,
                        decoration: const InputDecoration(
                          labelText: 'Dirección (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: imageController,
                        decoration: const InputDecoration(
                          labelText: 'Ruta de imagen (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      final title = titleController.text.trim();
                      final details = detailsController.text.trim();
                      final addr = addressController.text.trim();
                      final img = imageController.text.trim();
                      if (title.isNotEmpty && details.isNotEmpty) {
                        final nuevo = Problema(
                          titulo: title,
                          detalles: details,
                          nombreReportante: widget.userName,
                          rolReportante: widget.role,
                          direccion: addr.isEmpty ? null : addr,
                          rutaImagen: img.isEmpty ? null : img,
                        );
                        problemasVM.agregar(nuevo);
                        Navigator.of(context).pop();
                        // No se muestra SnackBar; el problema se reflejará
                        // al abrir nuevamente la lista.
                      }
                    },
                    child: const Text('Enviar'),
                  ),
                ],
              );
            },
          );
        },
      );
    }
  }

  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final usuarios = context.watch<UsuariosViewModel>().usuarios;
    final t = AppLocalizations.of(context)!;
    if (_filteredUsers.isEmpty && _searchController.text.isEmpty) {
      _filteredUsers = usuarios;
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.usersTitle),
        actions: [
          // Icono de notificaciones para ver y reportar problemas.
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              // Abrir la página de problemas para este usuario.
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProblemsPage(
                    userName: widget.userName,
                    role: widget.role,
                  ),
                ),
              );
            },
          ),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => UserSettingsPage(
                    userName: widget.userName,
                    role: widget.role,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue,
                child: Text(
                  _initials(),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Búsqueda y filtros
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText: t.searchUserPlaceholder,
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    _filtrosVisibles ? Icons.filter_alt_off : Icons.filter_alt,
                    color: Colors.grey,
                  ),
                  tooltip: _filtrosVisibles
                      ? t.hideFiltersTooltip
                      : t.showFiltersTooltip,
                  onPressed: () {
                    setState(() {
                      _filtrosVisibles = !_filtrosVisibles;
                    });
                  },
                ),
              ],
            ),
            // Panel de filtros animado: utiliza AnimatedSwitcher para
            // mostrar u ocultar suavemente los filtros de estado y rol.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1.0,
                  child: child,
                );
              },
              child: _filtrosVisibles
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                      child: _buildFilterPanel(),
                    )
                  : const SizedBox.shrink(),
            ),
            // Añadir un espacio cuando los filtros están ocultos para separar la lista
            if (!_filtrosVisibles) const SizedBox(height: 12),
            // Lista filtrada por búsqueda y filtros de estado y rol
            Expanded(
              child: Consumer<UsuariosViewModel>(
                builder: (context, usuariosVM, child) {
                  // Tomar la lista filtrada por búsqueda (_filteredUsers)
                  var list = List<Usuario>.from(_filteredUsers);
                  // Aplicar filtro por estado
                  if (_estadoFiltro != 'Todos') {
                    list = list.where((u) {
                      if (_estadoFiltro == 'Activos' && !u.activo) return false;
                      if (_estadoFiltro == 'Inactivos' && u.activo)
                        return false;
                      return true;
                    }).toList();
                  }
                  // Aplicar filtro por rol
                  if (_rolFiltro != 'Todos') {
                    list = list.where((u) => u.perfilId == _rolFiltro).toList();
                  }
                  return ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final user = list[index];
                      final canEdit = widget.role != 'PERF_TEC';
                      final canDelete = widget.role == 'PERF_ADMIN';
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: Text(user.nombre),
                          subtitle: Text(_roleLabel(user.perfilId)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Botón para editar
                              if (canEdit)
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.grey,
                                  ),
                                  tooltip: AppLocalizations.of(
                                    context,
                                  )!.editUserTooltip,
                                  onPressed: () async {
                                    final usuariosVM = context
                                        .read<UsuariosViewModel>();
                                    await Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            UserEditPage(user: user),
                                      ),
                                    );
                                    await usuariosVM.cargarUsuarios(
                                      widget.empresaId,
                                    );
                                    if (!mounted) return;
                                    // Actualizar lista al volver
                                    final query = _searchController.text.trim();
                                    final all = usuariosVM.usuarios;
                                    setState(() {
                                      if (query.isEmpty) {
                                        _filteredUsers = all;
                                      } else {
                                        final lower = query.toLowerCase();
                                        _filteredUsers = all
                                            .where(
                                              (u) =>
                                                  u.nombre
                                                      .toLowerCase()
                                                      .contains(lower) ||
                                                  u.email
                                                      .toLowerCase()
                                                      .contains(lower) ||
                                                  u.perfilId
                                                      .toLowerCase()
                                                      .contains(lower),
                                            )
                                            .toList();
                                      }
                                    });
                                  },
                                ),
                              // Botón para eliminar (solo admin)
                              if (canDelete)
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.grey,
                                  ),
                                  tooltip: AppLocalizations.of(
                                    context,
                                  )!.deleteUserTooltip,
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: Text(
                                          AppLocalizations.of(
                                            context,
                                          )!.deleteUserTooltip,
                                        ),
                                        content: Text(
                                          '¿Desea desactivar al usuario "${user.nombre}"?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: Text(
                                              AppLocalizations.of(
                                                context,
                                              )!.cancelButton,
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: Text(
                                              AppLocalizations.of(
                                                context,
                                              )!.deleteButton,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      final usuariosVM = context
                                          .read<UsuariosViewModel>();
                                      await usuariosVM.inactivar(
                                        user.id,
                                        widget.empresaId,
                                      );
                                      // Recargar usuarios después de eliminar
                                      await usuariosVM.cargarUsuarios(
                                        widget.empresaId,
                                      );
                                      if (!mounted) return;
                                      final query = _searchController.text
                                          .trim();
                                      final all = usuariosVM.usuarios;
                                      setState(() {
                                        if (query.isEmpty) {
                                          _filteredUsers = all;
                                        } else {
                                          final lower = query.toLowerCase();
                                          _filteredUsers = all
                                              .where(
                                                (u) =>
                                                    u.nombre
                                                        .toLowerCase()
                                                        .contains(lower) ||
                                                    u.email
                                                        .toLowerCase()
                                                        .contains(lower) ||
                                                    u.perfilId
                                                        .toLowerCase()
                                                        .contains(lower),
                                              )
                                              .toList();
                                        }
                                      });
                                    }
                                  },
                                ),
                            ],
                          ),
                          onTap: canEdit
                              ? null
                              : () async {
                                  // Técnicos no tienen botón de editar; abrir detalle
                                  final usuariosVM = context
                                      .read<UsuariosViewModel>();
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => UserEditPage(user: user),
                                    ),
                                  );
                                  await usuariosVM.cargarUsuarios(
                                    widget.empresaId,
                                  );
                                  if (!mounted) return;
                                  // Actualizar lista al volver
                                  final query = _searchController.text.trim();
                                  final all = usuariosVM.usuarios;
                                  setState(() {
                                    if (query.isEmpty) {
                                      _filteredUsers = all;
                                    } else {
                                      final lower = query.toLowerCase();
                                      _filteredUsers = all
                                          .where(
                                            (u) =>
                                                u.nombre.toLowerCase().contains(
                                                  lower,
                                                ) ||
                                                u.email.toLowerCase().contains(
                                                  lower,
                                                ) ||
                                                u.perfilId
                                                    .toLowerCase()
                                                    .contains(lower),
                                          )
                                          .toList();
                                    }
                                  });
                                },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Capturar el ViewModel antes de navegar
          final usuariosVM = context.read<UsuariosViewModel>();
          // Navega a la página de registro para agregar un nuevo usuario.
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RegisterPage(
                isAdminCreation: true,
                empresaId: widget.empresaId,
              ),
            ),
          );
          // Recargar la lista de usuarios al volver
          await usuariosVM.cargarUsuarios(widget.empresaId);
          if (!mounted) return;
          setState(() {
            _filteredUsers = usuariosVM.usuarios;
          });
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _UserItem extends StatelessWidget {
  const _UserItem({required this.user, required this.onTap});
  final Usuario user;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    String roleLabel;
    switch (user.perfilId) {
      case 'PERF_ADMIN':
        roleLabel = 'Administrador';
        break;
      case 'PERF_FIN':
        roleLabel = 'Finanzas';
        break;
      case 'PERF_TEC':
        roleLabel = 'Técnico';
        break;
      default:
        roleLabel = user.perfilId;
    }
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(user.nombre),
        subtitle: Text(roleLabel),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
