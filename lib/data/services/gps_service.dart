import 'package:geolocator/geolocator.dart';

class GpsService {
  /// Lấy tọa độ GPS hiện tại (có cơ chế dự phòng vị trí gần nhất khi ở trong nhà)
  Future<Position> getCurrentLocation() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Dịch vụ định vị (GPS) đang tắt. Vui lòng bật GPS.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Quyền truy cập vị trí bị từ chối.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Quyền vị trí bị khóa vĩnh viễn. Vui lòng cấp quyền trong Cài đặt.',
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      final Position? lastPosition = await Geolocator.getLastKnownPosition();
      if (lastPosition != null) {
        return lastPosition;
      }
      throw Exception(
        'Không thể định vị GPS. Hãy thử di chuyển ra gần cửa sổ hoặc ngoài trời.',
      );
    }
  }
}
