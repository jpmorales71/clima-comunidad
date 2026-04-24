import 'package:firebase_database/firebase_database.dart';

class RealtimeDbService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  Future<void> saveFavoriteCity(String city) async {
    final key = _db.child('favoritos').push().key;
    if (key != null) {
      await _db.child('favoritos/$key').set({
        'ciudad': city,
        'fecha': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> deleteFavoriteCity(String key) async {
    await _db.child('favoritos/$key').remove();
  }

  DatabaseReference getFavoritesRef() {
    return _db.child('favoritos');
  }
}