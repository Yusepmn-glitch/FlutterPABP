import 'package:flutter/material.dart';
import '../models/kost_model.dart';
import '../services/api_service.dart';
import 'package:dio/dio.dart';
import 'dart:io';

class KostProvider with ChangeNotifier {
  List<Kost> _kosts = [];
  List<Kost> _favorites = [];
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  List<Kost> get kosts => _kosts;
  List<Kost> get favorites => _favorites;
  bool get isLoading => _isLoading;

  Future<void> fetchKosts() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.dio.get('kosts');
      if (response.statusCode == 200) {
        final dynamic responseData = response.data;
        List data = [];
        if (responseData is List) {
          data = responseData;
        } else if (responseData is Map) {
          data = (responseData['data'] is List) ? responseData['data'] : [];
        }
        _kosts = data.map((item) => Kost.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('Fetch kosts error: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addKostComplex({
    required Map<String, dynamic> kostData, 
    required String price, 
    required List<File> images,
    required String facilities,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Create Kost
      final kostRes = await _apiService.dio.post('kosts', data: kostData);
      
      if (kostRes.statusCode == 201 || kostRes.statusCode == 200) {
        final dynamic rawId = kostRes.data['id'] ?? kostRes.data['data']?['id'];
        final int kostId = int.tryParse(rawId.toString()) ?? 0;

        if (kostId != 0) {
          // 2. Create Room (Sertakan Fasilitas di deskripsi atau field terkait jika ada)
          final roomRes = await _apiService.dio.post('kosts/$kostId/rooms', data: {
            "name": "Kamar Standar",
            "price": price,
            "capacity": 1,
            "description": "Fasilitas: $facilities",
            "is_available": true
          });

          if ((roomRes.statusCode == 201 || roomRes.statusCode == 200) && images.isNotEmpty) {
            final dynamic rawRoomId = roomRes.data['id'] ?? roomRes.data['data']?['id'];
            final int roomId = int.tryParse(rawRoomId.toString()) ?? 0;

            if (roomId != 0) {
              // 3. Upload Semua Foto (Maksimal 3)
              for (int i = 0; i < images.length; i++) {
                String fileName = images[i].path.split('/').last;
                FormData formData = FormData.fromMap({
                  "photo": await MultipartFile.fromFile(images[i].path, filename: fileName),
                  "is_primary": i == 0 ? 1 : 0 // Foto pertama jadi utama (Laravel butuh integer 1/0)
                });
                await _apiService.dio.post('rooms/$roomId/photos', data: formData);
              }
            }
          }
        }

        await fetchKosts(); 
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Add Kost Error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> fetchFavorites() async {
    try {
      final response = await _apiService.dio.get('favorites');
      if (response.statusCode == 200) {
        final dynamic responseData = response.data;
        List data = [];
        if (responseData is List) {
          data = responseData;
        } else if (responseData is Map) {
          var possibleData = responseData['data'] ?? responseData['favorites'];
          data = (possibleData is List) ? possibleData : [];
        }
        _favorites = data.map((item) {
          if (item is Map && item['kost'] != null) return Kost.fromJson(item['kost']);
          return Kost.fromJson(item);
        }).toList();
      }
    } catch (e) {
      debugPrint('Fetch favorites error: $e');
    }
    notifyListeners();
  }

  Future<void> toggleFavorite(int kostId) async {
    try {
      final response = await _apiService.dio.post('favorites', data: {'kost_id': kostId});
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchFavorites();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Toggle favorite error: $e');
    }
  }

  Future<bool> deleteKost(int id) async {
    try {
      final response = await _apiService.dio.delete('kosts/$id');
      if (response.statusCode == 200 || response.statusCode == 204) {
        _kosts.removeWhere((k) => k.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Delete kost error: $e');
    }
    return false;
  }
}
