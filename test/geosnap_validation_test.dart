import 'package:flutter_test/flutter_test.dart';
import 'package:geosnap_ai/data/models/rock_sample.dart';
import 'package:geosnap_ai/data/services/ml_service.dart';

String? validateFieldNote(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Ghi chú không được để trống';
  if (text.length < 3) return 'Ghi chú phải có ít nhất 3 ký tự';
  if (text.length > 300) return 'Ghi chú tối đa 300 ký tự';
  return null;
}

void main() {
  group('GeoSnap AI - Unit Tests', () {
    test('Cảnh báo phòng Lab khi độ tin cậy Top-1 thấp', () {
      final mlService = MlService();
      final predictions = [
        PredictionItem(label: 'Basalt', confidence: 0.50),
        PredictionItem(label: 'Sandstone', confidence: 0.25),
      ];
      expect(mlService.checkNeedsLabReview(predictions), isTrue);
    });

    test('Không cảnh báo Lab khi độ tin cậy cao và cách biệt rõ', () {
      final mlService = MlService();
      final predictions = [
        PredictionItem(label: 'Granite', confidence: 0.90),
        PredictionItem(label: 'Basalt', confidence: 0.05),
      ];
      expect(mlService.checkNeedsLabReview(predictions), isFalse);
    });

    test('Xác thực biểu mẫu ghi chú thực địa (rỗng, quá ngắn, hợp lệ)', () {
      expect(validateFieldNote(''), isNotNull);
      expect(validateFieldNote('ab'), isNotNull);
      expect(validateFieldNote('Mẫu đá bazan ẩm, gần suối'), isNull);
    });
  });
}