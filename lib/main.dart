import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyDsMoIoPvu3TyTa3HXg5HL2-Mb4tRPLN1k",
      authDomain: "shafaz-tickets.firebaseapp.com",
      projectId: "shafaz-tickets",
      storageBucket: "shafaz-tickets.firebasestorage.app",
      messagingSenderId: "706994544224",
      appId: "1:706994544224:web:5614da7697c67413bcad05",
    ),
  );
  runApp(const ShafazAdminApp());
}

class ShafazAdminApp extends StatelessWidget {
  const ShafazAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SHAFAZ Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF580C1F)),
        useMaterial3: true,
      ),
      home: const AdminHomeScreen(),
    );
  }
}

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const BookingsVerifyTab(),
      const SeatLockControlTab(),
      const SiteSettingsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF580C1F),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SHAFAZ GRAND • ADMIN', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('Counter & Show Control', style: TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan Ticket QR',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QrScannerScreen()),
              );
            },
          ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_seat_outlined),
            selectedIcon: Icon(Icons.event_seat),
            label: 'Seat Lock',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

// ---------------- TAB 1: BOOKINGS & VERIFICATION ----------------

class BookingsVerifyTab extends StatefulWidget {
  const BookingsVerifyTab({super.key});

  @override
  State<BookingsVerifyTab> createState() => _BookingsVerifyTabState();
}

class _BookingsVerifyTabState extends State<BookingsVerifyTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _markVerified(String docId) async {
    await FirebaseFirestore.instance.collection('bookings').doc(docId).update({
      'status': 'VERIFIED',
      'verifiedAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Ticket $docId marked as VERIFIED')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search Ticket ID (SHZ-...) or UTR...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .orderBy('createdAt', descending: true)
                .limit(60)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = (snapshot.data?.docs ?? []).where((d) {
                if (_query.isEmpty) return true;
                final data = d.data();
                final tid = (data['ticketId'] ?? d.id).toString().toLowerCase();
                final utr = (data['utr'] ?? '').toString().toLowerCase();
                final movie = (data['movieName'] ?? '').toString().toLowerCase();
                return tid.contains(_query) || utr.contains(_query) || movie.contains(_query);
              }).toList();

              if (docs.isEmpty) {
                return const Center(child: Text('No bookings found.'));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final doc = docs[i];
                  final d = doc.data();
                  final tid = (d['ticketId'] ?? doc.id).toString();
                  final status = (d['status'] ?? 'PENDING_VERIFY').toString();
                  final isVerified = status == 'VERIFIED';
                  final seats = (d['seats'] as List<dynamic>? ?? []).join(', ');

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                tid,
                                style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF580C1F)),
                              ),
                              Chip(
                                label: Text(status, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                backgroundColor: isVerified ? Colors.green.shade100 : Colors.amber.shade100,
                              ),
                            ],
                          ),
                          Text(d['movieName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 4),
                          Text('${d['showDate'] ?? ''} • ${d['showTime'] ?? ''} • ${d['screen'] ?? ''}'),
                          Text('Seats: $seats  |  ₹${d['totalAmount'] ?? 0}  |  UTR: ${d['utr'] ?? '-'}'),
                          if ((d['customerEmail'] ?? '').toString().isNotEmpty)
                            Text('Email: ${d['customerEmail']}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: isVerified ? null : () => _markVerified(doc.id),
                              icon: const Icon(Icons.verified, size: 18),
                              label: Text(isVerified ? 'Verified' : 'Verify & Approve'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------- QR SCANNER SCREEN ----------------

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  bool _handled = false;

  Future<void> _handleRawCode(String raw) async {
    if (_handled) return;
    _handled = true;

    String ticketId = raw.trim();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['ticketId'] != null) {
        ticketId = decoded['ticketId'].toString();
      }
    } catch (_) {}

    final ref = FirebaseFirestore.instance.collection('bookings').doc(ticketId);
    final snap = await ref.get();

    if (!mounted) return;
    if (!snap.exists) {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Ticket Not Found'),
          content: Text('No booking found for ID: $ticketId'),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('OK'))],
        ),
      );
      if (mounted) {
        setState(() => _handled = false);
      }
      return;
    }

    final d = snap.data() ?? <String, dynamic>{};
    final seats = (d['seats'] as List<dynamic>? ?? []).join(', ');
    await ref.update({'status': 'VERIFIED', 'verifiedAt': FieldValue.serverTimestamp()});

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Verified: $ticketId'),
        content: Text(
          'Movie: ${d['movieName'] ?? ''}\n'
          'Show: ${d['showDate'] ?? ''} • ${d['showTime'] ?? ''}\n'
          'Screen: ${d['screen'] ?? ''}\n'
          'Seats: $seats\n'
          'Amount: ₹${d['totalAmount'] ?? 0} | UTR: ${d['utr'] ?? '-'}',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              if (mounted) {
                Navigator.pop(context);
              }
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Ticket QR')),
      body: MobileScanner(
        onDetect: (capture) {
          for (final b in capture.barcodes) {
            final val = b.rawValue;
            if (val != null && val.isNotEmpty) {
              _handleRawCode(val);
              break;
            }
          }
        },
      ),
    );
  }
}

// ---------------- TAB 2: SEAT & ROW LOCK CONTROL ----------------

class SeatLockControlTab extends StatefulWidget {
  const SeatLockControlTab({super.key});

  @override
  State<SeatLockControlTab> createState() => _SeatLockControlTabState();
}

class _SeatLockControlTabState extends State<SeatLockControlTab> {
  String _dateKey = '2026-12-04';
  String _screenKey = 'grand_4k';
  String _timeStr = '07:00 PM';
  final TextEditingController _seatInputCtrl = TextEditingController();
  final TextEditingController _rowInputCtrl = TextEditingController();

  final List<String> _dates = ['2026-12-04', '2026-12-05', '2026-12-06', '2026-12-07'];
  final List<String> _times = [
    '12:45 PM',
    '01:00 PM',
    '03:30 PM',
    '04:00 PM',
    '06:30 PM',
    '07:00 PM',
    '09:00 PM',
    '10:00 PM',
  ];

  String get _docId => '${_dateKey}_${_screenKey}_${_timeStr.replaceAll(RegExp(r'[:\s]'), '')}';

  @override
  void dispose() {
    _seatInputCtrl.dispose();
    _rowInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleSeatLock() async {
    final seatId = _seatInputCtrl.text.trim().toUpperCase();
    if (seatId.isEmpty) return;
    final ref = FirebaseFirestore.instance.collection('shows').doc(_docId);
    final snap = await ref.get();
    final locked = List<String>.from((snap.data()?['lockedSeats'] as List<dynamic>? ?? []));
    if (locked.contains(seatId)) {
      locked.remove(seatId);
    } else {
      locked.add(seatId);
    }
    await ref.set({'lockedSeats': locked}, SetOptions(merge: true));
    _seatInputCtrl.clear();
  }

  Future<void> _toggleRowLock() async {
    final rowLbl = _rowInputCtrl.text.trim().toUpperCase();
    if (rowLbl.isEmpty) return;
    final ref = FirebaseFirestore.instance.collection('shows').doc(_docId);
    final snap = await ref.get();
    final rows = List<String>.from((snap.data()?['lockedRows'] as List<dynamic>? ?? []));
    if (rows.contains(rowLbl)) {
      rows.remove(rowLbl);
    } else {
      rows.add(rowLbl);
    }
    await ref.set({'lockedRows': rows}, SetOptions(merge: true));
    _rowInputCtrl.clear();
  }

  Future<void> _clearBookedSeats() async {
    await FirebaseFirestore.instance.collection('shows').doc(_docId).set({
      'bookedSeats': <String>[],
    }, SetOptions(merge: true));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booked seats cleared for this show')));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _screenKey,
                decoration: const InputDecoration(labelText: 'Theatre', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'grand_4k', child: Text('Shafaz Grand 4K')),
                  DropdownMenuItem(value: 'shafaz', child: Text('4K RGB Laser 7.1')),
                ],
                onChanged: (v) => setState(() => _screenKey = v ?? 'grand_4k'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _dateKey,
                decoration: const InputDecoration(labelText: 'Date', border: OutlineInputBorder()),
                items: _dates.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) => setState(() => _dateKey = v ?? _dates.first),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _timeStr,
          decoration: const InputDecoration(labelText: 'Show Time', border: OutlineInputBorder()),
          items: _times.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: (v) => setState(() => _timeStr = v ?? _times.first),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _seatInputCtrl,
                decoration: const InputDecoration(hintText: 'Seat ID (e.g. A-1)', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _toggleSeatLock, child: const Text('Lock/Unlock')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _rowInputCtrl,
                decoration: const InputDecoration(hintText: 'Row Label (e.g. H or AF)', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _toggleRowLock, child: const Text('Row Lock/Unlock')),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<DocumentSnapshot>>(
          stream: FirebaseFirestore.instance.collection('shows').doc(_docId).snapshots(),
          builder: (context, snap) {
            final data = snap.data?.data() ?? {};
            final booked = (data['bookedSeats'] as List<dynamic>? ?? []).join(', ');
            final locked = (data['lockedSeats'] as List<dynamic>? ?? []).join(', ');
            final lockedRows = (data['lockedRows'] as List<dynamic>? ?? []).join(', ');

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Show Doc: $_docId', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text('Locked Rows: ${lockedRows.isEmpty ? "None" : lockedRows}'),
                    Text('Locked Seats: ${locked.isEmpty ? "None" : locked}'),
                    Text('Booked Seats: ${booked.isEmpty ? "None" : booked}'),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _clearBookedSeats,
                      icon: const Icon(Icons.delete_sweep),
                      label: const Text('Clear Booked Seats'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// ---------------- TAB 3: SITE & GEO SETTINGS ----------------

class SiteSettingsTab extends StatefulWidget {
  const SiteSettingsTab({super.key});

  @override
  State<SiteSettingsTab> createState() => _SiteSettingsTabState();
}

class _SiteSettingsTabState extends State<SiteSettingsTab> {
  final TextEditingController _upiCtrl = TextEditingController(text: 'shafaztheatre@upi');
  final TextEditingController _distCtrl = TextEditingController(text: '100');
  bool _isOnline = true;
  bool _geoLockEnabled = false;
  bool _loaded = false;

  @override
  void dispose() {
    _upiCtrl.dispose();
    _distCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final maxDist = int.tryParse(_distCtrl.text.trim()) ?? 100;
    await FirebaseFirestore.instance.collection('settings').doc('siteControl').set({
      'isOnline': _isOnline,
      'geoLockEnabled': _geoLockEnabled,
      'upiId': _upiCtrl.text.trim(),
      'maxDistance': maxDist,
    }, SetOptions(merge: true));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Site settings saved')));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>>(
      stream: FirebaseFirestore.instance.collection('settings').doc('siteControl').snapshots(),
      builder: (context, snap) {
        if (snap.hasData && snap.data!.exists && !_loaded) {
          final d = snap.data!.data()!;
          _isOnline = d['isOnline'] != false;
          _geoLockEnabled = d['geoLockEnabled'] == true;
          _upiCtrl.text = (d['upiId'] ?? 'shafaztheatre@upi').toString();
          _distCtrl.text = (d['maxDistance'] ?? 100).toString();
          _loaded = true;
        }

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            SwitchListTile(
              title: const Text('Online QR Booking Active'),
              subtitle: const Text('Turn OFF to pause online booking'),
              value: _isOnline,
              onChanged: (v) => setState(() => _isOnline = v),
            ),
            SwitchListTile(
              title: const Text('Geo-Lock Enabled'),
              subtitle: const Text('Restrict booking to theatre radius'),
              value: _geoLockEnabled,
              onChanged: (v) => setState(() => _geoLockEnabled = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _upiCtrl,
              decoration: const InputDecoration(labelText: 'Theatre UPI ID', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _distCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Max Distance (meters)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('Save Settings'),
            ),
          ],
        );
      },
    );
  }
}
