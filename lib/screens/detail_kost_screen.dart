import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/kost_model.dart';
import '../providers/kost_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';

class DetailKostScreen extends StatelessWidget {
  final Kost kost;

  const DetailKostScreen({super.key, required this.kost});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final isSeeker = user?.role == 'seeker';
    final isMyKost = user != null && user.role == 'owner' && user.id == kost.ownerId;

    Future<void> showDeleteDialog(BuildContext context) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hapus Kost', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Apakah Anda yakin ingin menghapus "${kost.nama}"?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (confirmed == true && context.mounted) {
        final provider = Provider.of<KostProvider>(context, listen: false);
        final success = await provider.deleteKost(kost.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success ? 'Kost berhasil dihapus' : 'Gagal menghapus kost'),
              backgroundColor: success ? Colors.green : Colors.red,
            ),
          );
          if (success) Navigator.pop(context);
        }
      }
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                CarouselSlider(
                  options: CarouselOptions(
                    height: 300,
                    viewportFraction: 1.0,
                    enlargeCenterPage: false,
                    autoPlay: (kost.images?.length ?? 0) > 1,
                  ),
                  items: (kost.images ?? [kost.image]).map((img) {
                    return CachedNetworkImage(
                      imageUrl: img,
                      width: MediaQuery.of(context).size.width,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(color: Colors.grey[200], child: const Center(child: CircularProgressIndicator())),
                      errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 50, color: Colors.grey),
                    );
                  }).toList(),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.white,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        if (isSeeker)
                          Consumer<KostProvider>(
                            builder: (context, provider, _) {
                              final isFav = provider.favorites.any((k) => k.id == kost.id);
                              return CircleAvatar(
                                backgroundColor: Colors.white,
                                child: IconButton(
                                  icon: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: isFav ? Colors.red : AppTheme.textPrimary),
                                  onPressed: () => provider.toggleFavorite(kost.id),
                                ),
                              );
                            },
                          ),
                        if (isMyKost)
                          CircleAvatar(
                            backgroundColor: Colors.white,
                            child: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => showDeleteDialog(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kost.nama, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: kost.tipe.toLowerCase() == 'putra' 
                            ? Colors.blue[50] 
                            : kost.tipe.toLowerCase() == 'putri' 
                              ? Colors.pink[50] 
                              : Colors.orange[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          kost.tipe.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: kost.tipe.toLowerCase() == 'putra' 
                              ? Colors.blue[700] 
                              : kost.tipe.toLowerCase() == 'putri' 
                                ? Colors.pink[700] 
                                : Colors.orange[700],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(currencyFormat.format(kost.harga), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(children: [const Icon(Icons.location_on, size: 16, color: Colors.green), const SizedBox(width: 5), Text(kost.lokasi)]),
                  const SizedBox(height: 25),
                  const Text('Fasilitas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (kost.fasilitas.isNotEmpty)
                    Wrap(
                      spacing: 8, runSpacing: 8,
                      children: kost.fasilitas.split(',').map((f) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(20)),
                        child: Text(f.trim(), style: const TextStyle(color: Colors.green, fontSize: 12)),
                      )).toList(),
                    )
                  else const Text('Tidak ada fasilitas spesifik'),
                  const SizedBox(height: 25),
                  const Text('Deskripsi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(kost.deskripsi),
                  const SizedBox(height: 25),
                  const Text('Pemilik Kost', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundImage: NetworkImage(kost.formattedOwnerPhoto),
                        backgroundColor: AppTheme.primary.withAlpha(26),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kost.ownerName ?? 'Pemilik Kost',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const Text(
                              'Aktif hari ini',
                              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomSheet: isSeeker ? Container(
        padding: const EdgeInsets.all(20),
        child: CustomButton(
          text: 'Hubungi via WhatsApp',
          onPressed: () async {
            String phone = kost.phone ?? '08123456789';
            // Ubah 08... menjadi 628... agar WhatsApp bisa terbuka
            if (phone.startsWith('0')) phone = '62${phone.substring(1)}';
            
            final url = Uri.parse('https://wa.me/$phone?text=Halo, saya tertarik dengan kost ${kost.nama}');
            try {
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aplikasi WhatsApp tidak ditemukan')));
              }
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak bisa membuka WhatsApp')));
            }
          },
        ),
      ) : null,
    );
  }
}
