import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider to manage the current user session information.
/// This allows centralized access to `empresaId`, `userId`, and `userName`
/// throughout the application without passing them down the widget tree manually.
class UserSessionProvider extends ChangeNotifier {
  String _empresaId = '';
  String _userId = '';
  String _userName = '';
  String _userRole = '';
  bool _isLoading = true;

  String get empresaId => _empresaId;
  String get userId => _userId;
  String get userName => _userName;
  String get userRole => _userRole;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _userId.isNotEmpty && _empresaId.isNotEmpty;

  UserSessionProvider() {
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _empresaId = prefs.getString('empresa_id') ?? '';
    _userId = prefs.getString('user_id') ?? '';
    _userName = prefs.getString('user_name') ?? '';
    _userRole = prefs.getString('user_role') ?? '';
    _isLoading = false;
    notifyListeners();
  }

  Future<void> setSession({
    required String empresaId,
    required String userId,
    required String userName,
    required String userRole,
  }) async {
    _empresaId = empresaId;
    _userId = userId;
    _userName = userName;
    _userRole = userRole;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('empresa_id', empresaId);
    await prefs.setString('user_id', userId);
    await prefs.setString('user_name', userName);
    await prefs.setString('user_role', userRole);

    notifyListeners();
  }

  Future<void> clearSession() async {
    _empresaId = '';
    _userId = '';
    _userName = '';
    _userRole = '';

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('empresa_id');
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_role');

    notifyListeners();
  }
}
