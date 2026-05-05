class User {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String? photo;
  final String? token;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.photo,
    this.token,
  });

  // Base URL Railway
  static const String _baseUrl = 'https://backendpabp-production.up.railway.app';

  String get formattedPhoto {
    if (photo == null || photo!.isEmpty || photo == "null") {
      return 'https://ui-avatars.com/api/?name=$name&background=random&color=fff';
    }
    
    String url = photo.toString();
    
    if (url.contains('localhost') || url.contains('127.0.0.1')) {
      url = url.replaceAll(RegExp(r'http://(localhost|127\.0\.0\.1)(:8000)?'), _baseUrl);
    }

    if (url.startsWith('http')) return url;
    
    String cleanPath = url.startsWith('/') ? url : '/$url';
    
    if (!cleanPath.toLowerCase().contains('/storage/') && !cleanPath.toLowerCase().contains('/assets/')) {
       return '$_baseUrl/storage$cleanPath'.replaceAll(RegExp(r'(?<!:)/{2,}'), '/');
    }

    return '$_baseUrl$cleanPath'.replaceAll(RegExp(r'(?<!:)/{2,}'), '/');
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      role: json['role'] ?? '',
      photo: json['photo']?.toString(),
      token: json['token'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'photo': photo,
      'token': token,
    };
  }
}
