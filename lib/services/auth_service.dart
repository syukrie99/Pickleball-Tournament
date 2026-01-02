import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import '../models/user.dart';

class AuthService with ChangeNotifier {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? _currentUser;
  bool _loading = false;
  String? _error;

  User? get currentUser => _currentUser;
  bool get isLoading => _loading;
  String? get error => _error;

  /// LOGIN
  Future<bool> login(String email, String password) async {
    try {
      _loading = true;
      notifyListeners();

      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final doc =
      await _db.collection("users").doc(result.user!.uid).get();

      if (!doc.exists) {
        _error = "User profile not found in Firestore";
        _loading = false;
        notifyListeners();
        return false;
      }

      final data = doc.data()!;

      _currentUser = User(
        id: doc.id,
        name: data["name"],
        email: data["email"],
        phone: data["phone"] ?? "",
        role: _mapRole(data["role"]),
        createdAt: (data["createdAt"] as Timestamp?)?.toDate() ??
            DateTime.now(),
        membershipType: data["membership"] ?? "Standard",
        isActive: data["isActive"] ?? true,
      );

      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  /// REGISTER
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
  }) async {
    try {
      _loading = true;
      notifyListeners();

      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await _db.collection("users").doc(result.user!.uid).set({
        "name": name,
        "email": email,
        "phone": phone,
        "role": role.name,
        "membership": role == UserRole.player ? "Standard" : "Premium",
        "createdAt": FieldValue.serverTimestamp(),
        "isActive": true,
      });

      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  /// LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  /// UPDATE USER (admin edit user)
  Future<bool> updateUser(User user) async {
    try {
      await _db.collection("users").doc(user.id).update({
        "name": user.name,
        "email": user.email,
        "phone": user.phone,
        "role": user.role.name,
        "membership": user.membershipType,
        "isActive": user.isActive,
      });

      if (_currentUser?.id == user.id) {
        _currentUser = user;
        notifyListeners();
      }

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// TOGGLE ACTIVE USER
  Future<void> toggleUserStatus(String uid, bool newStatus) async {
    await _db.collection("users").doc(uid).update({
      "isActive": newStatus,
    });
  }

  /// MAP ROLE STRING → ENUM
  UserRole _mapRole(String role) {
    switch (role) {
      case "admin":
        return UserRole.admin;
      case "organizer":
        return UserRole.organizer;
      case "referee":
        return UserRole.referee;
      default:
        return UserRole.player;
    }
  }
}
