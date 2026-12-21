import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef JsonMap = Map<String, dynamic>;

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  static const String _bucketName = 'rock-images';
  static const String _tableName = 'rock_samples';

  Future<String> uploadRockImage(File imageFile) async {
    final String fileExt = imageFile.path.split('.').last;
    final String fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final String storagePath = 'field_samples/$fileName';

    await _client.storage
        .from(_bucketName)
        .upload(
          storagePath,
          imageFile,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );

    return _client.storage.from(_bucketName).getPublicUrl(storagePath);
  }

  Future<void> saveRockSample(JsonMap sampleData) async {
    await _client.from(_tableName).insert(sampleData);
  }

  Future<List<JsonMap>> fetchAllSamples() async {
    final response = await _client
        .from(_tableName)
        .select()
        .order('created_at', ascending: false);

    return List<JsonMap>.from(response);
  }
}
