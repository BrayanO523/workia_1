import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/expenses/expenses_page.dart';
import 'package:anubis_gpt_logo/views/reports/balance_page.dart';
import 'package:anubis_gpt_logo/views/settings/config_page.dart';
import 'package:anubis_gpt_logo/views/employees/users_page.dart';
import 'package:anubis_gpt_logo/views/ai/messages_page.dart';

/// A simple page that lists links to additional sections of the app
/// not represented directly in the bottom navigation.  Each list
/// item navigates to a new page via [Navigator.push].
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text('Más')),
        body: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text('Gastos'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ExpensesPage(userName: '', role: ''),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Balance'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const BalancePage(userName: '', role: ''),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              // Provide a clearer description for company settings
              title: const Text('Datos de la Empresa'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ConfigPage(userName: '', role: ''),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Usuarios'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const UsersPage(userName: '', role: ''),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.message),
              title: const Text('Mensajes IA'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const MessagesPage(userName: '', role: ''),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
