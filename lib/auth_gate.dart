import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'screens/auth/login_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/player/player_dashboard.dart';
import 'screens/referee/referee_dashboard.dart';
import 'screens/organizer/organizer_dashboard.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {

        // ⏳ waiting for Firebase
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // not logged in
        if (!snapshot.hasData) {
          return LoginScreen();
        }

        final user = snapshot.data!;

        // fetch user profile from Firestore
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, snap) {

            // ⏳ waiting on Firestore
            if (snap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            // Firestore error
            if (snap.hasError) {
              return const Scaffold(
                body: Center(child: Text("Failed to load user profile")),
              );
            }

            //  No profile doc → treat as player or onboarding
            if (!snap.hasData || !snap.data!.exists) {
              return const PlayerDashboard();
            }

            final data = snap.data!.data() as Map<String, dynamic>?;

            // SIMULATED CR-01: block deactivated users, including saved sessions
            if (data?['isActive'] == false) {
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Account deactivated. Contact the administrator."),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => FirebaseAuth.instance.signOut(),
                        child: const Text("Sign out"),
                      ),
                    ],
                  ),
                ),
              );
            }

            // get role (default = player)
            final role = (data?['role'] ?? 'player')
                .toString()
                .toLowerCase();

            switch (role) {
              case 'admin':
                return const AdminDashboard();
              case 'organizer':
                return const OrganizerDashboard();
              case 'referee':
                return const RefereeDashboard();
              default:
                return const PlayerDashboard();
            }
          },
        );
      },
    );
  }
}
