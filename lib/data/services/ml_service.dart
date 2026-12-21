import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../../core/app_constants.dart';
import '../models/rock_sample.dart';

class MlService {
  Interpreter? _interpreter;
  List<String> _labels = [];
  Map<String, RockInfo> _knowledgeBase = {};

  /// Bước 1: Nạp nhãn, từ điển địa chất và khởi tạo TFLite Interpreter
  Future<void> init() async {
    final rawLabels = await rootBundle.loadString('assets/ml/labels.txt');
    _labels = rawLabels
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final rawJson = await rootBundle.loadString(
      'assets/data/rock_knowledge.json',
    );
    final Map<String, dynamic> decoded = jsonDecode(rawJson);
    _knowledgeBase = decoded.map(
      (key, val) => MapEntry(key, RockInfo.fromJson(key, val)),
    );

    _interpreter = await Interpreter.fromAsset('assets/ml/rock_model.tflite');
  }

  /// Bước 2 (TODO - Bạn tự code): Tiền xử lý ảnh thành Tensor đầu vào [1, 224, 224, 3]
  /// Gợi ý:
  /// - Resize ảnh về AppConstants.modelInputSize (224x224)
  /// - Duyệt từng pixel (y từ 0..223, x từ 0..223), lấy kênh R, G, B
  /// - Chuẩn hóa giá trị pixel về [0.0, 1.0] (hoặc [-1.0, 1.0] tùy lúc bạn train Python)
  Float32List preprocessImage(img.Image decodedImage) {
    const size = AppConstants.modelInputSize;
    final input = Float32List(1 * size * size * 3);
    int idx = 0;
    final resized = img.copyResize(
      decodedImage,
      width: AppConstants.modelInputSize,
      height: AppConstants.modelInputSize,
    );

    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final pixel = resized.getPixel(x, y);
        double newR = pixel.r / 255.0;
        double newG = pixel.g / 255.0;
        double newB = pixel.b / 255.0;
        input[idx++] = newR;
        input[idx++] = newG;
        input[idx++] = newB;
      }
    }

    ///throw UnimplementedError();
    return input;
  }

  /// Chạy suy luận AI trên ảnh thực địa và trả về Top-3 loại đá có xác suất cao nhất
  Future<List<PredictionItem>> classifyImage(File imageFile) async {
    // 1. Guard clause: Chặn lỗi sớm nếu model chưa sẵn sàng
    if (_interpreter == null || _labels.isEmpty) {
      throw StateError(
        'MLService chưa được khởi tạo model hoặc danh sách nhãn.',
      );
    }

    // 2. Đọc file từ bộ nhớ và giải mã thành đối tượng ảnh
    final bytes = await imageFile.readAsBytes();
    final decodedImage = img.decodeImage(bytes);
    if (decodedImage == null) {
      throw FormatException('Không thể giải mã tệp ảnh đầu vào.');
    }

    // 3. Tiền xử lý & định hình Tensor đầu vào: [1, 224, 224, 3]
    final Float32List flatInput = preprocessImage(decodedImage);
    final inputTensor = flatInput.reshape([
      1,
      AppConstants.modelInputSize,
      AppConstants.modelInputSize,
      3,
    ]);

    // 4. Cấp phát bộ nhớ đầu ra [1, 6] và chạy suy luận
    final outputBuffer = List.generate(
      1,
      (_) => List<double>.filled(_labels.length, 0.0),
    );
    _interpreter!.run(inputTensor, outputBuffer);

    // 5. Hậu xử lý: Ghép nhãn với xác suất, sắp xếp giảm dần và lấy Top-3
    final probabilities = outputBuffer[0];
    final predictions = <PredictionItem>[];

    for (int i = 0; i < _labels.length; i++) {
      predictions.add(
        PredictionItem(label: _labels[i], confidence: probabilities[i]),
      );
    }

    predictions.sort((a, b) => b.confidence.compareTo(a.confidence));
    return predictions.take(3).toList();
  }

  /// Đánh giá độ bất định (Uncertainty) để quyết định có cần gửi mẫu về phòng Lab không
  bool checkNeedsLabReview(List<PredictionItem> topPredictions) {
    if (topPredictions.isEmpty) return true;

    final double top1 = topPredictions[0].confidence;
    final double top2 = topPredictions.length >= 2
        ? topPredictions[1].confidence
        : 0.0;

    final bool isLowConfidence = top1 < AppConstants.uncertaintyThreshold;
    final bool isAmbiguousMargin = (top1 - top2) < 0.15;

    return isLowConfidence || isAmbiguousMargin;
  }

  RockInfo? getRockInfo(String label) => _knowledgeBase[label];
}
