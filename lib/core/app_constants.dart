class AppConstants {
  static const String supabaseUrl = 'https://itkvnylhoesxeaisnari.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_zWIcLi1WdZruEGPtMva8Aw_-QVrBOtj';
  static const String storageBucket = 'rock-images';

  // Ngưỡng độ tự tin: dưới 60% sẽ tự động gắn cờ mẫu lạ cần gửi phòng lab
  static const double uncertaintyThreshold = 0.60;
  static const int modelInputSize = 224;
}
