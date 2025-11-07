import '../../models/cliente.dart';

/// Contrato que define las operaciones que pueden realizarse sobre clientes.
///
/// Al definir un repositorio se desacopla la obtención de datos de la
/// interfaz de usuario.  Las implementaciones pueden usar Firestore,
/// SQLite o listas en memoria sin afectar al resto de la aplicación.
abstract class ClienteRepository {
  /// Obtiene la lista de clientes.
  Future<List<Cliente>> obtenerClientes();

  /// Agrega un nuevo cliente.
  Future<void> agregarCliente(Cliente cliente);

  /// Actualiza un cliente existente.
  Future<void> actualizarCliente(Cliente cliente);

  /// Inactiva (elimina lógicamente) un cliente por su ID.
  Future<void> inactivarCliente(String id);

  /// Busca clientes cuyo nombre, razón social o persona de contacto
  /// coincida con la consulta.
  Future<List<Cliente>> buscarClientes(String consulta);
}