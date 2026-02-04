import 'package:firebase_database/firebase_database.dart';

class DatabaseService {
  // Instance database
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  // --- FUNGSI 1: SIMPAN USER BARU ---
  // Dipanggil saat Register
  Future<void> saveUserData({
    required String uid,
    required String name,
    required int cycleLength, // Rata-rata siklus (misal 28 hari)
    required int periodLength, // Rata-rata lama haid (misal 7 hari)
  }) async {
    try {
      // Di RTDB, path-nya seperti folder: users -> [uid_user]
      await _db.child('users').child(uid).set({
        'name': name,
        'cycleLength': cycleLength,
        'periodLength': periodLength,
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      rethrow; // Lempar error ke UI biar bisa muncul Snackbar
    }
  }

  // --- FUNGSI 2: AMBIL DATA USER ---
  // Nanti dipakai di Home
  Future<DataSnapshot> getUserData(String uid) async {
    return await _db.child('users').child(uid).get();
  }

  // --- FUNGSI BARU: CATAT HAID (CREATE) ---
  Future<void> addPeriodDate({required String uid, required DateTime date}) async {
    try {
      // Kita simpan per tanggal agar mudah
      // Format Key: yyyyMMdd (Contoh: 20231025) agar unik per hari
      String dateKey = "${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}";

      await _db.child('cycles').child(uid).child(dateKey).set({
        'date': date.toIso8601String(),
        'type': 'period', // Penanda bahwa ini hari haid
        'symptoms': [], // Persiapan untuk fitur gejala nanti
      });
    } catch (e) {
      rethrow;
    }
  }

  // --- FUNGSI BARU: HAPUS CATATAN (DELETE) ---
  Future<void> removePeriodDate({required String uid, required DateTime date}) async {
    String dateKey = "${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}";
    await _db.child('cycles').child(uid).child(dateKey).remove();
  }

  // --- FUNGSI BARU: AMBIL SEMUA TANGGAL HAID (READ) ---
  // Kita pakai Stream agar kalau ada perubahan, kalender update otomatis (Realtime)
  Stream<DatabaseEvent> getCycleStream(String uid) {
    return _db.child('cycles').child(uid).onValue;
  }
}