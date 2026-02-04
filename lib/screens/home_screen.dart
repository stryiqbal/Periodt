import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // --- VARIABEL STATE ---
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // Data User
  String _userName = "User";
  int _cycleLength = 28;
  bool _isLoading = true;

  // Data Haid
  List<String> _periodDates = [];

  // Variabel Prediksi
  String _predictionText = "Belum ada data cukup";
  String _subPredictionText = "Catat haid pertamamu";

  @override
  void initState() {
    super.initState();
    // [PERBAIKAN] Kita pakai Listener agar update otomatis
    _listenToUserData();
    _listenToPeriodData();
  }

  // --- [PERBAIKAN] FUNGSI 1: DENGARKAN PROFIL USER (REALTIME) ---
  // Dulu pakai .get() (sekali ambil), sekarang pakai .onValue.listen (terus update)
  void _listenToUserData() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final ref = FirebaseDatabase.instance.ref('users/${user.uid}');

      // Setiap kali ada perubahan di menu Settings, fungsi ini otomatis jalan!
      ref.onValue.listen((event) {
        final data = event.snapshot.value;
        if (data != null && data is Map) {
          setState(() {
            _userName = data['name'] ?? "User";
            // Pastikan formatnya Integer
            _cycleLength = int.parse((data['cycleLength'] ?? 28).toString());
            _isLoading = false;
          });

          // Langsung hitung ulang prediksi dengan angka siklus baru
          _calculatePrediction();
        }
      });
    }
  }

  // --- FUNGSI 2: DENGARKAN DATA HAID (READ) ---
  void _listenToPeriodData() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DatabaseService().getCycleStream(user.uid).listen((event) {
        final data = event.snapshot.value;

        if (data != null && data is Map) {
          setState(() {
            _periodDates = data.values.map((e) {
              return (e['date'] as String).substring(0, 10);
            }).toList().cast<String>();

            _calculatePrediction();
          });
        } else {
          setState(() {
            _periodDates = [];
            _predictionText = "Belum ada data";
            _subPredictionText = "Silakan catat haidmu";
          });
        }
      });
    }
  }

  // --- FUNGSI 3: ALGORITMA PREDIKSI ---
  void _calculatePrediction() {
    if (_periodDates.isEmpty) return;

    List<DateTime> sortedDates = _periodDates.map((e) => DateTime.parse(e)).toList();
    sortedDates.sort((a, b) => a.compareTo(b));

    DateTime lastPeriodDate = sortedDates.last;

    DateTime today = DateTime.now();
    String todayStr = today.toIso8601String().substring(0, 10);

    if (_periodDates.contains(todayStr)) {
      setState(() {
        _predictionText = "Sedang Haid";
        _subPredictionText = "Jaga kesehatanmu ya! 🩸";
      });
      return;
    }

    // [LOGIKA UTAMA] Di sini _cycleLength yang baru akan dipakai
    DateTime nextPeriodDate = lastPeriodDate.add(Duration(days: _cycleLength));

    int difference = nextPeriodDate.difference(today).inDays;

    setState(() {
      if (difference > 0) {
        _predictionText = "$difference Hari Lagi";
        _subPredictionText = "Perkiraan: ${DateFormat('d MMMM', 'id_ID').format(nextPeriodDate)}";
      } else if (difference == 0) {
        _predictionText = "Hari Ini";
        _subPredictionText = "Siapkan pembalutmu";
      } else {
        _predictionText = "Telat ${difference.abs()} Hari";
        _subPredictionText = "Mungkin siklusmu berubah?";
      }
    });
  }

  // --- FUNGSI 4: INTERAKSI KLIK TANGGAL ---
  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = focusedDay;
    });

    String dateStr = selectedDay.toIso8601String().substring(0, 10);
    bool isPeriodDay = _periodDates.contains(dateStr);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          height: 220,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Tanggal: ${DateFormat('d MMMM y', 'id_ID').format(selectedDay)}",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(isPeriodDay ? "Status: Sedang Haid" : "Status: Tidak Haid"),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final user = FirebaseAuth.instance.currentUser;
                    if (user == null) return;
                    Navigator.pop(context);

                    if (isPeriodDay) {
                      await DatabaseService().removePeriodDate(uid: user.uid, date: selectedDay);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dihapus.")));
                    } else {
                      await DatabaseService().addPeriodDate(uid: user.uid, date: selectedDay);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tercatat.")));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPeriodDay ? Colors.grey : const Color(0xFFFF5252),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: Icon(isPeriodDay ? Icons.delete : Icons.water_drop),
                  label: Text(isPeriodDay ? "Hapus Catatan" : "Tandai Mulai Haid"),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
            "Periodt.",
            style: TextStyle(color: Color(0xFFFF5252), fontWeight: FontWeight.bold, fontSize: 24)
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.grey),
            onPressed: () {
              // [PERBAIKAN] Tidak perlu logic 'then' atau 'await' ribet
              // Karena fungsi _listenToUserData di atas sudah otomatis memantau
              Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsScreen())
              );
            },
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF5252)))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Halo, $_userName! 👋", style: const TextStyle(fontSize: 18, color: Colors.grey)),
            const SizedBox(height: 5),
            const Text("Pantau kesehatanmu hari ini.", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF5252), Color(0xFFFF8A80)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: const Color(0xFFFF5252).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Status Saat Ini", style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 8),
                  Text(
                    _predictionText,
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                    child: Text(_subPredictionText, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            const Text("Kalender Siklus", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: TableCalendar(
                locale: 'id_ID',
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                eventLoader: (day) {
                  String dateStr = day.toIso8601String().substring(0, 10);
                  if (_periodDates.contains(dateStr)) return ['Haid'];
                  return [];
                },
                headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true, titleTextStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                calendarStyle: const CalendarStyle(
                  todayDecoration: BoxDecoration(color: Color(0xFFFF8A80), shape: BoxShape.circle),
                  selectedDecoration: BoxDecoration(color: Colors.grey, shape: BoxShape.circle),
                  markerDecoration: BoxDecoration(color: Color(0xFFFF5252), shape: BoxShape.circle),
                ),
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: _onDaySelected,
                onFormatChanged: (format) => setState(() => _calendarFormat = format),
                onPageChanged: (focusedDay) => _focusedDay = focusedDay,
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}