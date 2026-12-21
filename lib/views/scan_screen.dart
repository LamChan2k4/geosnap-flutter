import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../viewmodels/sample_viewmodel.dart';

class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key});

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 75,
    );
    if (pickedFile == null || !context.mounted) return;

    await context.read<SampleViewModel>().analyzeAndSyncSample(
      File(pickedFile.path),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SampleViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('GeoSnap AI - Khảo sát đá'),
        actions: [
          if (vm.selectedImage != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Quét mẫu mới',
              onPressed: vm.resetScan,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Khung hiển thị ảnh mẫu đá
            Container(
              height: 240,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade400),
              ),
              clipBehavior: Clip.antiAlias,
              child: vm.selectedImage != null
                  ? Image.file(vm.selectedImage!, fit: BoxFit.cover)
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.landscape, size: 56, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Chụp hoặc chọn ảnh mẫu đá để phân tích'),
                      ],
                    ),
            ),
            const SizedBox(height: 16),

            // Nút chụp ảnh / chọn từ thư viện
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: vm.isProcessing
                        ? null
                        : () => _pickImage(context, ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Chụp ảnh'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: vm.isProcessing
                        ? null
                        : () => _pickImage(context, ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Thư viện'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            if (vm.isProcessing) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text(
                'Đang phân tích AI, định vị GPS & đồng bộ Supabase...',
                textAlign: TextAlign.center,
              ),
            ],

            if (vm.errorMessage != null)
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Lưu ý: ${vm.errorMessage}',
                    style: TextStyle(color: Colors.orange.shade900),
                  ),
                ),
              ),

            // Kết quả phân loại Top-3 & Cảnh báo phòng Lab
            if (vm.topPredictions.isNotEmpty) ...[
              if (vm.needsLabReview)
                Card(
                  color: Colors.red.shade50,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: const ListTile(
                    leading: Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.red,
                      size: 32,
                    ),
                    title: Text(
                      'CẦN GỬI PHÒNG LAB KIỂM TRA',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Độ tin cậy thấp hoặc 2 loại đá có xác suất quá sát nhau.',
                    ),
                  ),
                ),
              const Text(
                'Kết quả dự đoán (Top-3):',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...vm.topPredictions.map((item) {
                final percent = (item.confidence * 100).toStringAsFixed(1);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item.label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text('$percent%'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: item.confidence,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),
                );
              }),
              const Divider(height: 24),
              if (vm.currentPosition != null)
                Text(
                  'Tọa độ GPS: ${vm.currentPosition!.latitude.toStringAsFixed(5)}, '
                  '${vm.currentPosition!.longitude.toStringAsFixed(5)}',
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    vm.isSynced ? Icons.cloud_done : Icons.cloud_off,
                    size: 18,
                    color: vm.isSynced ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    vm.isSynced
                        ? 'Đã lưu ảnh & dữ liệu lên Supabase'
                        : 'Chưa đồng bộ lên cloud',
                    style: TextStyle(
                      color: vm.isSynced ? Colors.green.shade700 : Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
