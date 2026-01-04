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

  void _listenToTournaments() {
    isLoading = true;
    notifyListeners();

    _db.collection('tournaments').snapshots().listen((snapshot) {
      _tournaments = snapshot.docs.map((doc) {
        return Tournament.fromMap(doc.data(), doc.id);
      }).toList();

      isLoading = false;
      notifyListeners();
    });
  }

  List<Tournament> getTournamentsByStatus(TournamentStatus status) {
    return _tournaments.where((t) => t.status == status).toList();
  }

  Future<void> addTournament(Tournament tournament) async {
    await _db.collection('tournaments').add(tournament.toMap());
  }

  Future<void> updateTournament(Tournament tournament) async {
    await _db
        .collection('tournaments')
        .doc(tournament.id)
        .update(tournament.toMap());
  }

  Future<void> deleteTournament(String id) async {
    await _db.collection('tournaments').doc(id).delete();

    // remove locally so UI updates immediately
    _tournaments.removeWhere((t) => t.id == id);

    notifyListeners();
  }
}
