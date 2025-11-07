import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:anubis_gpt_logo/views/employees/user_edit_page.dart';
import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/views/auth/register_page.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
// Importar viewmodel y modelo de problemas para notificaciones.
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';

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
  });
  final String userName;
  final String role;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Usuario> _filteredUsers = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    setState(() {
      if (query.isEmpty) {
        _filteredUsers = context.read<UsuariosViewModel>().usuarios;
      } else {
        final lower = query.toLowerCase();
        final all = context.read<UsuariosViewModel>().usuarios;
        _filteredUsers = all
            .where((u) => u.nombre.toLowerCase().contains(lower) ||
                u.email.toLowerCase().contains(lower) ||
                u.perfilId.toLowerCase().contains(lower))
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
                                  if (p.address != null && p.address!.isNotEmpty)
                                    Text('Dirección: ${p.address!}',
                                        style: const TextStyle(color: Colors.black54)),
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
      final List<Problem> myProblems = problemasVM.problemas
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
                                    if (p.address != null && p.address!.isNotEmpty)
                                      Text('Dirección: ${p.address!}',
                                          style: const TextStyle(color: Colors.black54)),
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
                        final nuevo = Problem(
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
    if (_filteredUsers.isEmpty && _searchController.text.isEmpty) {
      _filteredUsers = usuarios;
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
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
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Buscar usuario',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _filteredUsers.length,
                itemBuilder: (context, index) {
                  final user = _filteredUsers[index];
                  return _UserItem(
                    user: user,
                    onTap: () async {
                      // Capturar el ViewModel antes de navegar
                      final usuariosVM = context.read<UsuariosViewModel>();
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => UserEditPage(
                            user: user,
                          ),
                        ),
                      );
                      // Recargar usuarios tras editar usando el ViewModel capturado
                      await usuariosVM.cargarUsuarios();
                      if (!mounted) return;
                      setState(() {
                        _filteredUsers = usuariosVM.usuarios;
                      });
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
              builder: (_) => const RegisterPage(),
            ),
          );
          // Recargar la lista de usuarios al volver
          await usuariosVM.cargarUsuarios();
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