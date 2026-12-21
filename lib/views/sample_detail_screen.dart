import 'package:flutter/material.dart';
import '../data/models/rock_sample.dart';

class SampleDetailScreen extends StatefulWidget {
  final RockSample sample;

  const SampleDetailScreen({super.key, required this.sample});

  @override
  State<SampleDetailScreen> createState() => _SampleDetailScreenState();
}

class _SampleDetailScreenState extends State<SampleDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  final List<String> _savedNotes = [];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _saveNote() {
    if (_formKey.currentState!.validate()) {
      final note = _noteController.text.trim();
      setState(() {
        _savedNotes.insert(0, note);
        _noteController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu ghi chú thực địa.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sample = widget.sample;
    final confidencePercent = (sample.confidence * 100).toStringAsFixed(1);
    final hasGps = sample.latitude != null && sample.longitude != null;

    return Scaffold(
      appBar: AppBar(title: Text('Chi tiết mẫu: ${sample.rockType}')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 700;

          final imageWidget = ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: (sample.imageUrl != null && sample.imageUrl!.isNotEmpty)
                ? Image.network(
                    sample.imageUrl!,
                    height: 260,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _imagePlaceholder(),
                  )
                : _imagePlaceholder(),
          );

          final infoAndForm = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thông tin phân loại chính
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            sample.rockType,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Chip(
                            label: Text('$confidencePercent%'),
                            backgroundColor: sample.needsLabReview
                                ? Colors.orange.shade100
                                : Colors.green.shade100,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              hasGps
                                  ? '${sample.latitude!.toStringAsFixed(5)}, '
                                        '${sample.longitude!.toStringAsFixed(5)}'
                                  : 'Chưa có tọa độ GPS',
                            ),
                          ),
                        ],
                      ),
                      if (sample.needsLabReview) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.shade300),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.orange,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Độ tin cậy thấp hoặc chênh lệch Top-1/Top-2 nhỏ. '
                                  'Khuyến nghị kiểm tra thêm tại phòng thí nghiệm.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Biểu mẫu ghi chú thực địa (có xác thực dữ liệu)
              Text(
                'Ghi chú thực địa',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _noteController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'Ví dụ: Mẫu đá nằm gần suối, bề mặt phong hóa nhẹ...',
                        border: OutlineInputBorder(),
                        labelText: 'Nội dung ghi chú',
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Vui lòng nhập nội dung ghi chú.';
                        }
                        if (text.length < 3) {
                          return 'Ghi chú phải có ít nhất 3 ký tự.';
                        }
                        if (text.length > 300) {
                          return 'Ghi chú không được vượt quá 300 ký tự.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _saveNote,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Lưu ghi chú'),
                    ),
                  ],
                ),
              ),

              if (_savedNotes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Ghi chú đã thêm',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                ..._savedNotes.map(
                  (note) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.notes_outlined),
                      title: Text(note),
                    ),
                  ),
                ),
              ],
            ],
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: imageWidget),
                      const SizedBox(width: 20),
                      Expanded(flex: 6, child: infoAndForm),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      imageWidget,
                      const SizedBox(height: 16),
                      infoAndForm,
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 220,
      width: double.infinity,
      color: Colors.grey.shade200,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.landscape_outlined, size: 48, color: Colors.grey),
          SizedBox(height: 8),
          Text('Không có ảnh mẫu', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
