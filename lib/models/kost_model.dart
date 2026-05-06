class Kost {
  final int id;
  final String nama;
  final String deskripsi;
  final int harga;
  final String lokasi;
  final String fasilitas;
  final String tipe;
  final String image;
  final String? latitude;
  final String? longitude;
  final String? phone;
  final int? ownerId;
  final String? ownerName;
  final String? ownerPhoto;
  final List<String>? images;
  bool isFavorite;

  Kost({
    required this.id,
    required this.nama,
    required this.deskripsi,
    required this.harga,
    required this.lokasi,
    required this.fasilitas,
    required this.tipe,
    required this.image,
    this.latitude,
    this.longitude,
    this.phone,
    this.ownerId,
    this.ownerName,
    this.ownerPhoto,
    this.images,
    this.isFavorite = false,
  });

  // Base URL Railway Mas Ganteng
  static const String _baseUrl =
      'https://backendpabp-production.up.railway.app';

  static String _formatImageUrl(String? path) {
    if (path == null || path.isEmpty || path == "null") {
      return 'https://via.placeholder.com/400x300?text=No+Image';
    }

    String url = path.toString();

    // 1. ANTI LOCALHOST & FORCE HTTPS: Jika backend kirim link localhost atau http biasa
    if (url.contains('localhost') ||
        url.contains('127.0.0.1') ||
        url.contains('up.railway.app')) {
      url = url.replaceAll(
        RegExp(r'http://(localhost|127\.0\.0\.1)(:8000)?'),
        _baseUrl,
      );
      // Paksa https jika menggunakan domain railway agar tidak kena blokir cleartext traffic
      if (url.contains('up.railway.app') && url.startsWith('http:')) {
        url = url.replaceFirst('http:', 'https:');
      }
    }

    if (url.startsWith('http')) return url;

    String cleanPath = url.startsWith('/') ? url : '/$url';

    // 2. Pastikan path Laravel memiliki prefix /storage/ agar gambar muncul
    if (!cleanPath.toLowerCase().contains('/storage/') &&
        !cleanPath.toLowerCase().contains('/assets/')) {
      return '$_baseUrl/storage$cleanPath'.replaceAll(
        RegExp(r'(?<!:)/{2,}'),
        '/',
      );
    }

    return '$_baseUrl$cleanPath'.replaceAll(RegExp(r'(?<!:)/{2,}'), '/');
  }

  String get formattedOwnerPhoto {
    if (ownerPhoto == null || ownerPhoto!.isEmpty || ownerPhoto == "null") {
      return 'https://ui-avatars.com/api/?name=${ownerName ?? 'Owner'}&background=random&color=fff';
    }
    return _formatImageUrl(ownerPhoto);
  }

  factory Kost.fromJson(Map<String, dynamic> json) {
    // Helper Harga: Sangat Tangguh (Bisa handle desimal "250000.00", "Rp 250.000", dll)
    int parsePrice(dynamic value) {
      if (value == null || value == "null" || value == "") return 0;

      // 1. Jika sudah angka (int/double), langsung ambil bulatnya
      if (value is num) return value.toInt();

      String s = value.toString();

      // 2. Coba parse sebagai double (untuk handle "250000.00" dari Laravel)
      double? d = double.tryParse(s);
      if (d != null) return d.toInt();

      // 3. Jika gagal (misal ada titik ribuan atau Rp), bersihkan karakter non-angka
      String clean = s
          .replaceAll(',', '')
          .replaceAll(' ', '')
          .replaceAll('Rp', '');
      d = double.tryParse(clean);
      if (d != null) return d.toInt();

      // 4. Jurus terakhir: ambil digit saja
      String digits = s.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(digits) ?? 0;
    }

    // Ambil Harga: Cek di rooms dulu, lalu cek di field utama
    int price = 0;
    if (json['rooms'] != null &&
        json['rooms'] is List &&
        (json['rooms'] as List).isNotEmpty) {
      var room = json['rooms'][0];
      price = parsePrice(
        room['price'] ?? room['harga'] ?? room['monthly_price'] ?? room['cost'],
      );
    }

    if (price == 0) {
      price = parsePrice(
        json['price'] ??
            json['harga'] ??
            json['min_price'] ??
            json['monthly_price'] ??
            json['cost'],
      );
    }

    // --- RADAR DEBUG UNTUK MAS GANTENG ---
    print("-----------------------------------------");
    print("🏠 KOST: ${json['name'] ?? json['nama']}");
    if (json['rooms'] != null && (json['rooms'] as List).isNotEmpty) {
      var r0 = json['rooms'][0] as Map;
      print("🔑 KEYS ROOM 0: ${r0.keys.toList()}");
      print(
        "📸 FOTO DI ROOM 0: ${r0['photos'] ?? r0['room_photos'] ?? r0['images']}",
      );
    }
    print("-----------------------------------------");

    // Ambil galeri foto secara sangat agresif
    List<String> imagesList = [];

    // 1. Cek di level utama Kost
    var mainImages =
        json['images'] ??
        json['photos'] ??
        json['room_photos'] ??
        json['photos_url'];
    if (mainImages is List) {
      for (var img in mainImages) {
        if (img is Map) {
          final val =
              img['photo_url'] ??
              img['image'] ??
              img['photo'] ??
              img['url'] ??
              img['path'];
          if (val != null) imagesList.add(_formatImageUrl(val.toString()));
        } else {
          imagesList.add(_formatImageUrl(img.toString()));
        }
      }
    }

    // 2. Cek di dalam setiap Room (Relasi rooms.photos)
    if (json['rooms'] is List) {
      for (var room in json['rooms']) {
        final roomImg =
            room['photo_url'] ??
            room['image'] ??
            room['photo'] ??
            room['thumbnail'];
        if (roomImg != null)
          imagesList.add(_formatImageUrl(roomImg.toString()));

        var roomPhotos =
            room['photos'] ?? room['room_photos'] ?? room['images'];
        if (roomPhotos is List) {
          for (var p in roomPhotos) {
            final pVal = p is Map
                ? (p['photo_url'] ??
                      p['image'] ??
                      p['photo'] ??
                      p['url'] ??
                      p['path'])
                : p;
            if (pVal != null) imagesList.add(_formatImageUrl(pVal.toString()));
          }
        }
      }
    }

    // Tentukan foto utama: Gunakan imagesList[0] jika field utama kosong
    String? mainImageInput =
        (json['photo_url'] ??
                json['image'] ??
                json['photo'] ??
                json['thumbnail'] ??
                json['main_photo'])
            ?.toString();
    String finalMainImage;

    if (mainImageInput != null &&
        mainImageInput != "null" &&
        mainImageInput.isNotEmpty) {
      finalMainImage = _formatImageUrl(mainImageInput);
    } else if (imagesList.isNotEmpty) {
      finalMainImage = imagesList[0];
    } else {
      finalMainImage = _formatImageUrl(null);
    }

    // Perbaikan Fasilitas: Handle jika backend kirim List [] atau String
    String fasilitasStr = 'Fasilitas standar';
    var rawFasilitas = json['facilities'] ?? json['fasilitas'];

    if (rawFasilitas is List && rawFasilitas.isNotEmpty) {
      fasilitasStr = rawFasilitas.join(', ');
    } else if (rawFasilitas != null &&
        rawFasilitas is String &&
        rawFasilitas.isNotEmpty) {
      fasilitasStr = rawFasilitas;
    } else if (json['rooms'] != null && (json['rooms'] as List).isNotEmpty) {
      String roomDesc = json['rooms'][0]['description']?.toString() ?? '';
      if (roomDesc.contains('Fasilitas:')) {
        fasilitasStr = roomDesc.split('Fasilitas:').last.trim();
      }
    }

    return Kost(
      id: int.tryParse(json['id'].toString()) ?? 0,
      nama:
          json['name']?.toString() ??
          json['nama']?.toString() ??
          'Kost Tanpa Nama',
      deskripsi:
          json['description']?.toString() ??
          json['deskripsi']?.toString() ??
          '',
      harga: price,
      lokasi:
          json['address']?.toString() ??
          json['lokasi']?.toString() ??
          'Lokasi tidak tersedia',
      fasilitas: fasilitasStr,
      tipe: json['type']?.toString() ?? json['tipe']?.toString() ?? 'campur',
      image: finalMainImage,
      latitude: json['latitude']?.toString(),
      longitude: json['longitude']?.toString(),
      phone:
          json['phone']?.toString() ??
          (json['owner'] is Map ? json['owner']['phone']?.toString() : null),
      ownerId: int.tryParse(
        (json['owner_id'] ??
                (json['owner'] is Map ? json['owner']['id'] : null))
            .toString(),
      ),
      ownerName: json['owner'] is Map
          ? json['owner']['name']?.toString()
          : null,
      ownerPhoto: json['owner'] is Map
          ? json['owner']['photo']?.toString()
          : null,
      images: imagesList.isNotEmpty ? imagesList : [finalMainImage],
      isFavorite: json['is_favorite'] == 1 || json['is_favorite'] == true,
    );
  }
}
