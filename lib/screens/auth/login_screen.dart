import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user.dart';

import '../admin/admin_dashboard.dart';
import '../organizer/organizer_dashboard.dart';
import '../player/player_dashboard.dart';
import '../referee/referee_dashboard.dart';
import '../spectator/spectator_dashboard.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.player;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _updateDemoCredentials(_selectedRole);
  }

  Future<void> _loginWithFirebase() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });

      // 1️⃣ Firebase Auth login
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final uid = credential.user!.uid;

      // 2️⃣ Get user role from Firestore
      final snap =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (!snap.exists) {
        setState(() => _errorMessage = "User profile not found.");
        return;
      }

      final data = snap.data()!;

      // SIMULATED CR-01: stop inactive users before role navigation.
      // If this screen is already disposed, AuthGate shows the blocked screen.
      if (data['isActive'] == false) {
        if (mounted) {
          setState(() => _errorMessage = "Account deactivated. Contact the administrator.");
          await FirebaseAuth.instance.signOut();
        }
        return;
      }
      final roleString = data['role'] as String;

      // Convert Firestore role text → UserRole enum
      final UserRole role = UserRole.values.firstWhere(
            (r) => r.displayName.toLowerCase() == roleString.toLowerCase(),
        orElse: () => UserRole.player,
      );

      // 3️⃣ Navigate based on role
      _navigateToDashboard(role);
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = e.message ?? "Authentication error";
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.orange[50],
      body: SafeArea(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: screenHeight -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom,
            ),
            child: IntrinsicHeight(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    // 🔶 Logo + Title (unchanged UI)
                    Container(
                      padding: EdgeInsets.all(12),
                      margin: EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.1),
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Image.asset(
                            'assets/logo.jpg',
                            height: 80,
                            width: 80,
                            fit: BoxFit.contain,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Summer Pickleball Arena',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange[700],
                            ),
                          ),
                          Text(
                            'Tournament System',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: Card(
                        elevation: 6,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [

                                Text(
                                  'Sign In',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange[700],
                                  ),
                                ),

                                SizedBox(height: 16),

                                // 🔶 role dropdown (still works)
                                DropdownButtonFormField<UserRole>(
                                  value: _selectedRole,
                                  items: UserRole.values.map((role) {
                                    return DropdownMenuItem(
                                      value: role,
                                      child: Text(role.displayName),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedRole = value!;
                                      _updateDemoCredentials(value);
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(),
                                    labelText: "Role",
                                  ),
                                ),

                                SizedBox(height: 12),

                                // email field
                                TextFormField(
                                  controller: _emailController,
                                  decoration: InputDecoration(
                                    labelText: 'Email',
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (value) =>
                                  value == null || !value.contains('@')
                                      ? "Invalid email"
                                      : null,
                                ),

                                SizedBox(height: 12),

                                // password field
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    border: OutlineInputBorder(),
                                    suffixIcon: IconButton(
                                      icon: Icon(_obscurePassword
                                          ? Icons.visibility
                                          : Icons.visibility_off),
                                      onPressed: () => setState(() =>
                                      _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                ),

                                SizedBox(height: 12),

                                // error message
                                if (_errorMessage != null)
                                  Text(
                                    _errorMessage!,
                                    style:
                                    TextStyle(color: Colors.red, fontSize: 12),
                                  ),

                                SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _loading
                                        ? null
                                        : () {
                                      _loginWithFirebase();
                                    },
                                    child: _loading
                                        ? CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2)
                                        : Text("Sign In"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.orange[700],
                                      foregroundColor: Colors.white,
                                      padding:
                                      EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),

                                TextButton(
                                  child: Text("Register"),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => RegisterScreen()),
                                    );
                                  },
                                ),

                                OutlinedButton.icon(
                                  icon: Icon(Icons.remove_red_eye),
                                  label: Text("Continue as Spectator"),
                                  onPressed: () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => SpectatorDashboard()),
                                    );
                                  },
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _updateDemoCredentials(UserRole role) {
    switch (role) {
      case UserRole.admin:
        _emailController.text = 'manager@summerpickleball.com';
        break;
      case UserRole.organizer:
        _emailController.text = 'organizer@summerpickleball.com';
        break;
      case UserRole.player:
        _emailController.text = 'player@summerpickleball.com';
        break;
      case UserRole.referee:
        _emailController.text = 'referee@summerpickleball.com';
        break;
    }
  }

  void _navigateToDashboard(UserRole role) {
    switch (role) {
      case UserRole.admin:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => AdminDashboard()),
        );
        break;
      case UserRole.organizer:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OrganizerDashboard()),
        );
        break;
      case UserRole.player:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => PlayerDashboard()),
        );
        break;
      case UserRole.referee:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => RefereeDashboard()),
        );
        break;
    }
  }
}
