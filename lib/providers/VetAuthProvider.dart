import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vet_vision/models/user_model.dart';
import 'package:vet_vision/services/auth_service.dart';

class VetAuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _firebaseUser;
  UserModel? _currentUser;

  User? get firebaseUser => _firebaseUser;
  UserModel? get currentUser => _currentUser;

  // ✅ Getters for user properties
  String? get branchId => _currentUser?.branchId;
  String? get userId => _currentUser?.userId;
  String? get userRole => _currentUser?.role;
  String? get userEmail => _currentUser?.email;

  VetAuthProvider() {
    _authService.user.listen((User? user) {
      _firebaseUser = user;
      if (user != null) {
        _loadUserData(user.uid);
      } else {
        _currentUser = null;
        notifyListeners();
      }
    });
  }

  Future<void> _loadUserData(String uid) async {
    _currentUser = await _authService.getUser(uid);
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    UserModel? user = await _authService.signInWithEmail(email, password);
    if (user != null) {
      _currentUser = user;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String username,
    required String role,
    String? branchId,
  }) async {
    UserModel? user = await _authService.signUpWithEmail(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
      username: username,
      role: role,
      branchId: branchId,
    );
    if (user != null) {
      _currentUser = user;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    notifyListeners();
  }
}
