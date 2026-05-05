import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../models/kost_model.dart';
import '../providers/kost_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/theme.dart';
import '../screens/detail_kost_screen.dart';

class KostCard extends StatelessWidget {
  final Kost kost;

  const KostCard({super.key, required this.kost});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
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
        }
      }
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => DetailKostScreen(kost: kost)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
                child: SizedBox(
                  width: 130,
                  height: 130,
                  child: CachedNetworkImage(
                    imageUrl: kost.image,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.grey[200], child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[300],
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_not_supported, color: Colors.grey),
                          Text('No Image', style: TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Info Section
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  kost.nama,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              isMyKost
                                  ? GestureDetector(
                                      onTap: () => showDeleteDialog(context),
                                      child: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                        size: 22,
                                      ),
                                    )
                                  : Consumer<KostProvider>(
                                      builder: (context, provider, _) {
                                        final isFav = provider.favorites.any((k) => k.id == kost.id);
                                        return GestureDetector(
                                          onTap: () => provider.toggleFavorite(kost.id),
                                          child: Icon(
                                            isFav ? Icons.favorite : Icons.favorite_border,
                                            color: isFav ? Colors.red : Colors.grey[400],
                                            size: 20,
                                          ),
                                        );
                                      },
                                    ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 14, color: Colors.green),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  kost.lokasi,
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // Facilities Icons (Mocking from string)
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: kost.fasilitas.split(',').take(3).map((f) {
                                IconData icon = Icons.check_circle_outline;
                                String text = f.trim().toLowerCase();
                                if (text.contains('wifi')) icon = Icons.wifi;
                                if (text.contains('ac')) icon = Icons.ac_unit;
                                if (text.contains('mandi')) icon = Icons.bathtub_outlined;
                                if (text.contains('parkir')) icon = Icons.local_parking;
                                
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: Row(
                                    children: [
                                      Icon(icon, size: 14, color: Colors.grey[500]),
                                      const SizedBox(width: 2),
                                      Text(f.trim(), style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            currencyFormat.format(kost.harga),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                          const Text(
                            ' /bulan',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
