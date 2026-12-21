import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SampleDetailScreen extends StatefulWidget {
  final Map<String, dynamic> sample;

  const SampleDetailScreen({super.key, required this.sample});

  @override
  State<SampleDetailScreen> createState() => _SampleDetailScreenState();
}

class _SampleDetailScreenState extends State<SampleDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  final List<String> _savedNotes = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final oldNote = (widget.sample['notes'] ?? '').toString().trim();
    if (oldNote.isNotEmpty) {
      _savedNotes.add(oldNote);
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final note = _noteController.text.trim();
    final sampleId = widget.sample['id'];

    if (sampleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy ID mẫu để lưu ghi chú.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client
          .from('rock_samples')
          .update({'notes': note})
          .eq('id', sampleId);

      if (!mounted) return;
      setState(() {
        widget.sample['notes'] = note;
        _savedNotes
          ..clear()
          ..add(note);
        _noteController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu ghi chú lên Supabase.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi lưu ghi chú: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sample = widget.sample;
    final rockType = (sample['rock_type'] ?? 'Unknown').toString();
    final conf = (((sample['confidence'] ?? 0.0) as num) * 100).toStringAsFixed(
      1,
    );
    final rawLat = sample['latitude'] as num?;
    final rawLng = sample['longitude'] as num?;
    final hasGps = rawLat != null && rawLng != null;
    final needsReview = sample['needs_lab_review'] == true;
    final imageUrl = sample['image_url'] as String?;

    return Scaffold(
      appBar: AppBar(title: Text('Chi tiết: $rockType')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 700;

          final imageWidget = ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: (imageUrl != null && imageUrl.isNotEmpty)
                ? Image.network(
                    imageUrl,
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
                            rockType,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Chip(
                            label: Text('$conf%'),
                            backgroundColor: needsReview
                                ? Colors.red.withValues(alpha: 0.15)
                                : Colors.green.withValues(alpha: 0.15),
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
                                  ? 'GPS: ${rawLat.toStringAsFixed(5)}, ${rawLng.toStringAsFixed(5)}'
                                  : 'Chưa có tọa độ GPS',
                            ),
                          ),
                        ],
                      ),
                      if (needsReview) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange),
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
                                  'Khuyến nghị gửi mẫu kiểm tra tại phòng thí nghiệm.',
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
                        labelText: 'Nội dung ghi chú',
                        hintText:
                            'Ví dụ: Mẫu đá nằm gần suối, bề mặt phong hóa nhẹ...',
                        border: OutlineInputBorder(),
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
