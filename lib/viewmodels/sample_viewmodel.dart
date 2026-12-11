import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../data/models/rock_sample.dart';
import '../data/services/gps_service.dart';
import '../data/services/ml_service.dart';
import '../data/services/supabase_service.dart';

class SampleViewModel extends ChangeNotifier {
  final MlService _mlService;
  final GpsService _gpsService;
  final SupabaseService _supabaseService;

  SampleViewModel({
    required MlService mlService,
    required GpsService gpsService,
    required SupabaseService supabaseService,
  })  : _mlService = mlService,
        _gpsService = gpsService,
        _supabaseService = supabaseService;

  // Các biến trạng thái để UI lắng nghe
  bool _isProcessing = false;
  File? _selectedImage;
  List<PredictionItem> _topPredictions = [];
  bool _needsLabReview = false;
  Position? _currentPosition;
  bool _isSynced = false;
  String? _errorMessage;
  List<JsonMap> _savedSamples = [];

  bool get isProcessing => _isProcessing;
  File? get selectedImage => _selectedImage;
  List<PredictionItem> get topPredictions => _topPredictions;
  bool get needsLabReview => _needsLabReview;
  Position? get currentPosition => _currentPosition;
  bool get isSynced => _isSynced;
  String? get errorMessage => _errorMessage;
  List<JsonMap> get savedSamples => _savedSamples;

  /// Luồng xử lý chính khi người dùng chụp hoặc chọn 1 ảnh mẫu đá
  Future<void> analyzeAndSyncSample(File imageFile) async {
    _isProcessing = true;
    _selectedImage = imageFile;
    _topPredictions = [];
    _isSynced = false;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Chạy suy luận Offline lấy Top-3 & kiểm tra ngưỡng bất định
      final predictions = await _mlService.classifyImage(imageFile);
      final reviewFlag = _mlService.checkNeedsLabReview(predictions);

      _topPredictions = predictions;
      _needsLabReview = reviewFlag;
      notifyListeners(); // Cập nhật kết quả AI lên màn hình ngay lập tức

      // 2. Lấy tọa độ GPS thực địa
      final position = await _gpsService.getCurrentLocation();
      _currentPosition = position;
      notifyListeners();

      // 3. Upload ảnh và lưu bản ghi lên Supabase
      if (predictions.isNotEmpty) {
        final imageUrl = await _supabaseService.uploadRockImage(imageFile);
        await _supabaseService.saveRockSample({
          'rock_type': predictions.first.label,
          'confidence': predictions.first.confidence,
          'needs_lab_review': reviewFlag,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'image_url': imageUrl,
          'created_at': DateTime.now().toIso8601String(),
        });
        _isSynced = true;
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Tải danh sách toàn bộ mẫu đá đã lưu cho màn hình Map & Thống kê
  Future<void> loadSamples() async {
    try {
      _savedSamples = await _supabaseService.fetchAllSamples();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  /// Đặt lại trạng thái để quét mẫu mới
  void resetScan() {
    _selectedImage = null;
    _topPredictions = [];
    _needsLabReview = false;
    _currentPosition = null;
    _isSynced = false;
    _errorMessage = null;
    notifyListeners();
  }
}