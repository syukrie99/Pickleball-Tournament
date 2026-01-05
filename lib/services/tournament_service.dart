import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/tournament.dart';

class TournamentService extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;

  List<Tournament> _tournaments = [];
  bool isLoading = false;

  List<Tournament> get tournaments => _tournaments;

  TournamentService() {
    _listenToTournaments();
  }

  // ---------- REALTIME LISTENER ----------
  void _listenToTournaments() {
    isLoading = true;
    notifyListeners();

    _db.collection('tournaments').orderBy('startDate').snapshots().listen((snapshot) {
      _tournaments = snapshot.docs
          .map((doc) => Tournament.fromMap(doc.data(), doc.id))
          .toList();

      isLoading = false;
      notifyListeners();
    });
  }

  // ---------- FILTER ----------
  List<Tournament> getTournamentsByStatus(TournamentStatus status) {
    return _tournaments.where((t) => t.status == status).toList();
  }

  // ---------- ADD ----------
  Future<void> addTournament(Tournament tournament) async {
    final doc = _db.collection('tournaments').doc();

    await doc.set(
      tournament.copyWith(id: doc.id).toMap(),
    );
  }

  // ---------- UPDATE ----------
  Future<void> updateTournament(Tournament tournament) async {
    await _db.collection('tournaments').doc(tournament.id).update(tournament.toMap());
  }

  // ---------- DELETE ----------
  Future<void> deleteTournament(String id) async {
    await _db.collection('tournaments').doc(id).delete();

    _tournaments.removeWhere((t) => t.id == id);
    notifyListeners();
  }
}
