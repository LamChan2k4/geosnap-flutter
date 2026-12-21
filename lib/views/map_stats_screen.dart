import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/sample_viewmodel.dart';
import 'sample_detail_screen.dart';

class MapStatsScreen extends StatefulWidget {
  const MapStatsScreen({super.key});

  @override
  State<MapStatsScreen> createState() => _MapStatsScreenState();
}

class _MapStatsScreenState extends State<MapStatsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SampleViewModel>().loadSamples();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SampleViewModel>();
    final samples = vm.savedSamples;
    final labReviewCount = samples
        .where((s) => s['needs_lab_review'] == true)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thống kê & Điểm khảo sát'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: vm.loadSamples,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: vm.loadSamples,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Tổng mẫu đã lưu',
                    value: '${samples.length}',
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    title: 'Cần gửi Lab',
                    value: '$labReviewCount',
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Danh sách điểm khảo sát thực địa:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (samples.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text('Chưa có mẫu đá nào được đồng bộ lên Supabase.'),
                ),
              )
            else
              ...samples.map((sample) {
                final rockType = (sample['rock_type'] ?? 'Unknown').toString();
                final conf = (((sample['confidence'] ?? 0.0) as num) * 100)
                    .toStringAsFixed(1);
                final lat = ((sample['latitude'] ?? 0.0) as num)
                    .toStringAsFixed(5);
                final lng = ((sample['longitude'] ?? 0.0) as num)
                    .toStringAsFixed(5);
                final needsReview = sample['needs_lab_review'] == true;
                final imageUrl = sample['image_url'] as String?;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SampleDetailScreen(sample: sample),
                        ),
                      );
                    },
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imageUrl != null && imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.broken_image, size: 40),
                            )
                          : const Icon(Icons.landscape, size: 40),
                    ),
                    title: Text(
                      '$rockType ($conf%)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('GPS: $lat, $lng'),
                    trailing: needsReview
                        ? const Chip(
                            label: Text(
                              'Lab',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            backgroundColor: Colors.red,
                          )
                        : const Icon(Icons.check_circle, color: Colors.green),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withValues(alpha: 0.1),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
