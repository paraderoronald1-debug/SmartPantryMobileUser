import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  StorageService();

  /// Uploads image bytes to Supabase Storage and returns public URL.
  Future<String> uploadPantryImage(
    Uint8List bytes,
    String path, {
    String? contentType,
  }) async {
    final client = Supabase.instance.client;
    const bucket = 'pantry-images';

    try {
      await client.storage
          .from(bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              contentType: contentType ?? _contentTypeFor(path),
              upsert: true,
            ),
          );

      return client.storage.from(bucket).getPublicUrl(path);
    } on StorageException catch (e) {
      throw Exception('Storage error: ${e.message}');
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  String _contentTypeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    if (lower.endsWith('.gif')) {
      return 'image/gif';
    }
    return 'image/jpeg';
  }
}
