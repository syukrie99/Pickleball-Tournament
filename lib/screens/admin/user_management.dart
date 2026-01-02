import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../services/auth_service.dart';

class UserManagement extends StatefulWidget {
  @override
  State<UserManagement> createState() => _UserManagementState();
}

class _UserManagementState extends State<UserManagement> {
  String filter = "All";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("User Management"),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection("users").snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = snap.data!.docs.map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            return User(
              id: doc.id,
              name: d["name"],
              email: d["email"],
              phone: d["phone"] ?? "",
              role: _mapRole(d["role"]),
              createdAt: (d["createdAt"] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              membershipType: d["membership"] ?? "Standard",
              isActive: d["isActive"] ?? true,
            );
          }).toList();

          final filtered = filter == "All"
              ? users
              : users.where((u) => u.roleName == filter).toList();

          return ListView.builder(
            itemCount: filtered.length,
            itemBuilder: (context, i) =>
                _UserTile(user: filtered[i]),
          );
        },
      ),
    );
  }

  UserRole _mapRole(String r) {
    switch (r) {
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

class _UserTile extends StatelessWidget {
  final User user;

  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);

    return Card(
      child: ListTile(
        title: Text(user.name),
        subtitle: Text("${user.email}\n${user.roleName}"),
        isThreeLine: true,
        trailing: Switch(
          value: user.isActive,
          onChanged: (v) {
            auth.toggleUserStatus(user.id, v);
          },
        ),
      ),
    );
  }
}
