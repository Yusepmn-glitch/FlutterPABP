import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:provider/provider.dart';
import '../providers/kost_provider.dart';
import '../utils/theme.dart';
import '../widgets/kost_card.dart';

class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  String _currentAddress = 'Mencari lokasi...';
  Position? _currentPosition;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      // Cek apakah layanan GPS aktif
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _currentAddress = 'GPS HP Mati. Klik untuk aktifkan.';
          _isLocating = false;
        });
        return;
      }

      // Cek Izin
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _currentAddress = 'Izin lokasi ditolak';
            _isLocating = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _currentAddress = 'Izin ditolak permanen. Buka Pengaturan.';
          _isLocating = false;
        });
        return;
      }

      // Ambil Lokasi (Khusus Samsung: gunakan forceLocationManager)
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          forceLocationManager: true, // Bypass Google Play Services jika error
          timeLimit: const Duration(seconds: 20),
        ),
      );
      
      _currentPosition = position;

      try {
        // Coba cari nama alamat (Butuh Internet)
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );

        if (placemarks.isNotEmpty) {
          Placemark place = placemarks[0];
          setState(() {
            _currentAddress = '${place.subLocality ?? ''}, ${place.locality ?? ''}';
            _isLocating = false;
          });
        }
      } catch (e) {
        // Jika internet mati atau Geocoding gagal, tampilkan Koordinat saja
        setState(() {
          _currentAddress = 'Lokasi: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
          _isLocating = false;
        });
      }
      
      if (mounted) {
        Provider.of<KostProvider>(context, listen: false).fetchKosts();
      }
    } catch (e) {
      setState(() {
        _currentAddress = 'Gagal mendeteksi. Klik untuk coba lagi.';
        _isLocating = false;
      });
      debugPrint("Error detail: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Sekitarmu', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_isLocating)
            const Center(child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            ))
          else
            IconButton(
              icon: const Icon(Icons.refresh, color: AppTheme.primary),
              onPressed: _getCurrentLocation,
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: InkWell(
              onTap: () async {
                if (_currentAddress.contains('Pengaturan') || _currentAddress.contains('Mati')) {
                  await Geolocator.openLocationSettings();
                }
                _getCurrentLocation();
              },
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: AppTheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentAddress,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                        ),
                        const Text(
                          'Ketuk untuk perbarui lokasi',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Consumer<KostProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Filter Kost berdasarkan jarak maksimal 10km
                final filteredKosts = provider.kosts.where((kost) {
                  if (_currentPosition == null || kost.latitude == null || kost.longitude == null) {
                    return false; // Sembunyikan jika tidak ada data lokasi
                  }

                  double? lat = double.tryParse(kost.latitude!);
                  double? lng = double.tryParse(kost.longitude!);

                  if (lat == null || lng == null) return false;

                  double distanceInMeters = Geolocator.distanceBetween(
                    _currentPosition!.latitude,
                    _currentPosition!.longitude,
                    lat,
                    lng,
                  );

                  return distanceInMeters <= 10000; // Maksimal 10km (10000 meter)
                }).toList();

                if (filteredKosts.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text(
                        'Tidak ada kost dalam radius 10km dari lokasimu.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredKosts.length,
                  itemBuilder: (context, index) {
                    return KostCard(kost: filteredKosts[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
