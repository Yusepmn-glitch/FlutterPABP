import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../providers/kost_provider.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';

class AddKostTab extends StatefulWidget {
  const AddKostTab({super.key});

  @override
  State<AddKostTab> createState() => _AddKostTabState();
}

class _AddKostTabState extends State<AddKostTab> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _provinceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _facilitiesController = TextEditingController();

  String _selectedType = 'campur';
  List<File> _images = [];
  final _picker = ImagePicker();

  double? _lat;
  double? _lng;
  bool _isGettingLocation = false;

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      // Perbaikan Baris 40: Pakai forceLocationManager: true untuk Samsung A23
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
          forceLocationManager: true,
        ),
      );

      setState(() {
        _lat = position.latitude;
        _lng = position.longitude;
        _isGettingLocation = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Lokasi GPS Terkunci!')));
      }
    } catch (e) {
      setState(() => _isGettingLocation = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal GPS: $e')));
      }
    }
  }

  Future<void> _pickImages() async {
    if (_images.length >= 3) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Maksimal 3 foto')));
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () async {
                Navigator.pop(context);
                final List<XFile> pickedFiles = await _picker.pickMultiImage();
                setState(() {
                  for (var xf in pickedFiles) {
                    if (_images.length < 3) _images.add(File(xf.path));
                  }
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? pickedFile = await _picker.pickImage(
                  source: ImageSource.camera,
                );
                if (pickedFile != null) {
                  setState(() => _images.add(File(pickedFile.path)));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_images.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pilih minimal 1 foto')));
      return;
    }
    if (_lat == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ambil lokasi GPS dulu')));
      return;
    }

    final provider = Provider.of<KostProvider>(context, listen: false);

    Map<String, dynamic> data = {
      "name": _nameController.text,
      "description": _descriptionController.text,
      "address": _addressController.text,
      "city": _cityController.text,
      "province": _provinceController.text,
      "latitude": _lat,
      "longitude": _lng,
      "type": _selectedType,
    };

    final success = await provider.addKostComplex(
      kostData: data,
      price: _priceController.text,
      images: _images,
      facilities: _facilitiesController.text,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kost Berhasil Diupload!')));
      _clearForm();
    }
  }

  void _clearForm() {
    _nameController.clear();
    _addressController.clear();
    _cityController.clear();
    _provinceController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _facilitiesController.clear();
    setState(() {
      _images = [];
      _lat = null;
      _lng = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tambah Kost',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Foto Kost (Maksimal 3)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 100,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ..._images.map(
                      (img) => Stack(
                        children: [
                          Container(
                            margin: const EdgeInsets.only(right: 10),
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(img, fit: BoxFit.cover),
                            ),
                          ),
                          Positioned(
                            right: 5,
                            top: 0,
                            child: IconButton(
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              onPressed: () =>
                                  setState(() => _images.remove(img)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_images.length < 3)
                      GestureDetector(
                        onTap: _pickImages,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.add_a_photo,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      _lat != null
                          ? "GPS Siap ($_lat, $_lng)"
                          : "GPS Belum Diambil",
                      style: TextStyle(
                        color: _lat != null ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _isGettingLocation
                          ? null
                          : _getCurrentLocation,
                      icon: const Icon(Icons.my_location),
                      label: Text(
                        _isGettingLocation ? "Mencari..." : "Ambil Lokasi",
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              CustomTextField(
                label: 'Nama Kost',
                hint: 'Nama Kost',
                controller: _nameController,
                validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
              ),
              CustomTextField(
                label: 'Harga/Bulan',
                hint: 'Contoh: 1000000',
                controller: _priceController,
                keyboardType: TextInputType.number,
              ),
              CustomTextField(
                label: 'Fasilitas',
                hint: 'WiFi, AC, Dapur',
                controller: _facilitiesController,
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tipe Kost',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedType,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: Colors.grey[200]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: Colors.grey[200]!),
                            ),
                          ),
                          items: ['putra', 'putri', 'campur']
                              .map(
                                (t) =>
                                    DropdownMenuItem(value: t, child: Text(t)),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _selectedType = v!),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
              CustomTextField(
                label: 'Alamat Lengkap',
                hint: 'Jl. Merdeka No. 1',
                controller: _addressController,
              ),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      label: 'Kota',
                      hint: 'Jambi',
                      controller: _cityController,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CustomTextField(
                      label: 'Provinsi',
                      hint: 'Jambi',
                      controller: _provinceController,
                    ),
                  ),
                ],
              ),
              CustomTextField(
                label: 'Deskripsi',
                hint: 'Keterangan tambahan...',
                controller: _descriptionController,
              ),
              const SizedBox(height: 20),
              CustomButton(text: 'Posting Kost', onPressed: _submit),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }
}
