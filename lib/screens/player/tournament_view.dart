import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/tournament.dart';
import '../../utils/constants.dart';

class TournamentView extends StatefulWidget {
  final Tournament tournament;

  const TournamentView({super.key, required this.tournament});

  @override
  State<TournamentView> createState() => _TournamentViewState();
}

class _TournamentViewState extends State<TournamentView> {
  bool loading = true;
  bool isRegistered = false;
  String status = "pending";

  Duration timeLeft = Duration.zero;
  Timer? countdownTimer;

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _checkStatus();
    _startCountdown();
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    super.dispose();
  }

  String _fmt(DateTime d) => "${d.day}/${d.month}/${d.year}";

  /// ================= REGISTRATION STATUS =================
  Future<void> _checkStatus() async {
    final snap = await FirebaseFirestore.instance
        .collection("registrations")
        .doc("${widget.tournament.id}_$uid")
        .get();

    if (snap.exists) {
      isRegistered = true;
      status = (snap.data()!["status"] ?? "pending").toString();
    } else {
      isRegistered = false;
    }

    setState(() => loading = false);
  }

  /// ================= COUNTDOWN TIMER =================
  void _startCountdown() {
    void update() {
      final now = DateTime.now();
      if (widget.tournament.startDate.isAfter(now)) {
        setState(() {
          timeLeft = widget.tournament.startDate.difference(now);
        });
      } else {
        setState(() {
          timeLeft = Duration.zero;
        });
      }
    }

    update();

    countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => update());
  }

  /// ================= REGISTRATION FORM =================
  void _openForm() {
    final name = TextEditingController();
    final age = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    String gender = "Male";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: 45,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 10),

                const Text(
                  "Tournament Registration",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: "Full Name",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: age,
                  decoration: const InputDecoration(
                    labelText: "Age",
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  value: gender,
                  decoration: const InputDecoration(
                    labelText: "Gender",
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: "Male", child: Text("Male")),
                    DropdownMenuItem(value: "Female", child: Text("Female")),
                  ],
                  onChanged: (v) => gender = v!,
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: email,
                  decoration: const InputDecoration(
                    labelText: "Email",
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: phone,
                  decoration: const InputDecoration(
                    labelText: "Phone Number",
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    label: const Text("Submit Registration"),
                    onPressed: () async {
                      if (name.text.isEmpty ||
                          age.text.isEmpty ||
                          email.text.isEmpty ||
                          phone.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("All fields are required"),
                          ),
                        );
                        return;
                      }

                      // registrations collection
                      await FirebaseFirestore.instance
                          .collection("registrations")
                          .doc("${widget.tournament.id}_$uid")
                          .set({
                        "tournamentId": widget.tournament.id,
                        "userId": uid,
                        "playerName": name.text,
                        "age": int.tryParse(age.text) ?? 0,
                        "gender": gender,
                        "email": email.text,
                        "phone": phone.text,
                        "status": "pending",
                        "createdAt": FieldValue.serverTimestamp(),
                      });

                      // players subcollection (organizer approval)
                      await FirebaseFirestore.instance
                          .collection("tournaments")
                          .doc(widget.tournament.id)
                          .collection("players")
                          .doc(uid)
                          .set({
                        "userId": uid,
                        "name": name.text,
                        "email": email.text,
                        "gender": gender,
                        "approved": false,
                        "createdAt": FieldValue.serverTimestamp(),
                      });

                      Navigator.pop(context);
                      _checkStatus();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _cancel() async {
    await FirebaseFirestore.instance
        .collection("registrations")
        .doc("${widget.tournament.id}_$uid")
        .delete();

    await FirebaseFirestore.instance
        .collection("tournaments")
        .doc(widget.tournament.id)
        .collection("players")
        .doc(uid)
        .delete();

    _checkStatus();
  }

  /// ================= UI =================
  @override
  Widget build(BuildContext context) {
    final t = widget.tournament;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.name),
        backgroundColor: AppColors.primary,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ---------- COUNTDOWN TIMER ----------
            _infoCard([
              const Text("Starts In",
                  style:
                  TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text(
                timeLeft.isNegative || timeLeft == Duration.zero
                    ? "Tournament started"
                    : "${timeLeft.inDays} days "
                    "${timeLeft.inHours % 24} hrs "
                    "${timeLeft.inMinutes % 60} mins",
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ]),

            const SizedBox(height: 12),

            /// ---------- REGISTRATION PROGRESS ----------
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("tournaments")
                  .doc(t.id)
                  .collection("players")
                  .where("approved", isEqualTo: true)
                  .snapshots(),
              builder: (context, snap) {
                int approved = snap.data?.docs.length ?? 0;
                int? max = t.maxPlayers;

                double value = 0;
                if (max != null && max > 0) {
                  value = approved / max;
                }

                return _infoCard([
                  const Text(
                    "Player Registration Progress",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 6),

                  LinearProgressIndicator(
                    value: max == null ? null : value,
                    backgroundColor: Colors.grey.shade300,
                    color: AppColors.primary,
                    minHeight: 8,
                  ),

                  const SizedBox(height: 6),

                  Text(
                    max == null
                        ? "$approved players registered"
                        : "$approved / $max players registered",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ]);
              },
            ),

            const SizedBox(height: 12),

            /// ---------- MAIN TOURNAMENT INFO ----------
            _infoCard([
              Text(t.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Chip(
                label: Text(t.status.name.toUpperCase()),
                backgroundColor: Colors.orange.shade200,
              ),
              _iconRow(Icons.calendar_month,
                  "${_fmt(t.startDate)} - ${_fmt(t.endDate)}"),
              _iconRow(Icons.place, t.location),
            ]),

            const SizedBox(height: 12),

            /// ---------- DETAILS ----------
            _infoCard([
              _section("Details"),
              _detail("Category", t.category),
              _detail("Type", t.type),
              _detail("Entry Fee",
                  t.entryFee == null ? "-" : "RM ${t.entryFee}"),
              _detail("Max Players",
                  t.maxPlayers == null ? "-" : "${t.maxPlayers} players"),
            ]),

            const SizedBox(height: 12),

            /// ---------- RULES ----------
            _infoCard([
              _section("Rules"),
              Text(t.rules.isEmpty ? "No rules provided" : t.rules),
            ]),

            const SizedBox(height: 20),

            /// ---------- REGISTER BUTTON ----------
            if (!isRegistered)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.how_to_reg),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary),
                  label: const Text("Register for Tournament"),
                  onPressed: _openForm,
                ),
              )
            else
              Column(
                children: [
                  Chip(
                    label: Text(
                      "Status: $status",
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: status == "approved"
                        ? Colors.green
                        : Colors.orange,
                  ),
                  if (status != "approved")
                    OutlinedButton.icon(
                      icon: const Icon(Icons.cancel),
                      label: const Text("Cancel Registration"),
                      onPressed: _cancel,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// ---------- REUSABLE UI ----------

  Widget _infoCard(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 8,
            offset: const Offset(0, 4)),
      ],
    ),
    child:
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  Widget _iconRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 6),
        Expanded(child: Text(text)),
      ],
    ),
  );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(title,
        style: const TextStyle(
            fontWeight: FontWeight.bold, fontSize: 15)),
  );

  Widget _detail(String key, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(key),
      Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
    ],
  );
}
