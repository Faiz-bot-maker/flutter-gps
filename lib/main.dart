import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'config/constants.dart'; 

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF4C6EF5),
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      ),
      home: const GPSPage(),
    );
  }
}

class GPSPage extends StatefulWidget {
  const GPSPage({super.key});

  @override
  State<GPSPage> createState() => _GPSPageState();
}

class _GPSPageState extends State<GPSPage> {
  String latitude = "-";
  String longitude = "-";

  LatLng? currentPosition;
  double? distanceFromCampus;

  bool isMocked = false;

  final Distance _distance = Distance();

  // ==========================
  // FUNGSI AMBIL LOKASI
  // ==========================
  Future<void> _getLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    Position position = await Geolocator.getCurrentPosition(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.high),
    );

    // CEK FAKE GPS
    bool mocked = position.isMocked;

    // Hitung jarak ke kampus
    double jarak = _distance.as(
      LengthUnit.Meter,
      LatLng(position.latitude, position.longitude),
      LatLng(CAMPUS_LAT, CAMPUS_LON),
    );

    setState(() {
      latitude = position.latitude.toString();
      longitude = position.longitude.toString();
      currentPosition = LatLng(position.latitude, position.longitude);
      distanceFromCampus = jarak;
      isMocked = mocked;
    });
  }

  // ==========================
  // FUNGSI ABSEN
  // ==========================
  void _doAttendance() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Absensi berhasil!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  // ==========================
  // BUILD UI
  // ==========================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Absensi Kampus",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        elevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),

      body: Column(
        children: [
          // ==================== MAP DI ATAS ====================
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                clipBehavior: Clip.hardEdge,
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: currentPosition == null
                    ? const Center(
                        child: Text(
                          "Map belum tersedia",
                          style: TextStyle(
                              color: Colors.grey,
                              fontSize: 15,
                              fontWeight: FontWeight.w500),
                        ),
                      )
                    : FlutterMap(
                        options: MapOptions(
                          initialCenter: currentPosition!,
                          initialZoom: 16,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                            subdomains: const ['a', 'b', 'c'],
                            userAgentPackageName: 'com.example.absensi',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: currentPosition!,
                                width: 80,
                                height: 80,
                                child: Icon(
                                  Icons.location_pin,
                                  color: Colors.red.shade700,
                                  size: 40,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ),

          // ==================== PANEL ABSENSI DI BAWAH ====================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, -2),
                )
              ],
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Koordinat
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Latitude",
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    Text(latitude,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Longitude",
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    Text(longitude,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),

                if (distanceFromCampus != null) ...[
                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Jarak dari kampus",
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey,
                            fontWeight: FontWeight.w600),
                      ),
                      Text(
                        "${distanceFromCampus!.toStringAsFixed(1)} KM",
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 18),

                // Tombol Ambil Lokasi
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _getLocation,
                    icon: const Icon(Icons.my_location),
                    label: const Text("Dapatkan Lokasi"),
                  ),
                ),

                const SizedBox(height: 16),

                // Tombol ABSEN
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: (distanceFromCampus != null &&
                            distanceFromCampus! <= PRESENCE_RADIUS_M &&
                            isMocked == false)
                        ? _doAttendance
                        : null,
                    child: Text(
                      isMocked
                          ? "Fake GPS terdeteksi!"
                          : (distanceFromCampus == null)
                              ? "Lokasi belum diambil"
                              : (distanceFromCampus! <= PRESENCE_RADIUS_M)
                                  ? "Absen Sekarang"
                                  : "Anda di luar radius",
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
