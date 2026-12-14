import 'dart:convert';
import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import '../../core/storage/secure_storage_service.dart';

enum MediaType { image, video, audio }

class MediaItem {
  final String id;
  final String fileId;
  final String name;
  final MediaType type;
  final int createdAt;

  MediaItem({
    required this.id,
    required this.fileId,
    required this.name,
    required this.type,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileId': fileId,
        'name': name,
        'type': type.index,
        'createdAt': createdAt,
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'],
        fileId: json['fileId'],
        name: json['name'],
        type: MediaType.values[json['type']],
        createdAt: json['createdAt'],
      );
}

class MediaService {
  final SecureStorageService _storageService = SecureStorageService();
  final Uuid _uuid = Uuid();

  Future<List<MediaItem>> getMediaItems(Uint8List sessionKey) async {
    final jsonStr = await _storageService.readMetadata(sessionKey);
    if (jsonStr == null) return [];
    try {
      final data = jsonDecode(jsonStr);
      if (data is Map && data['media'] is List) {
        return (data['media'] as List)
            .map((m) => MediaItem.fromJson(m))
            .toList();
      }
    } catch (e) {
      // ignore
    }
    return [];
  }

  Future<void> addMedia(Uint8List bytes, String fileName, MediaType type, Uint8List sessionKey) async {
    final extension = fileName.split('.').last;
    final fileId = await _storageService.saveEncryptedBlob(bytes, sessionKey, extension);
    
    final items = await getMediaItems(sessionKey);
    items.add(MediaItem(
      id: _uuid.v4(),
      fileId: fileId,
      name: fileName,
      type: type,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));

    await _saveAllMedia(items, sessionKey);
  }

  Future<void> deleteMedia(String id, String fileId, Uint8List sessionKey) async {
    await _storageService.deleteEncryptedBlob(fileId);
    final items = await getMediaItems(sessionKey);
    items.removeWhere((m) => m.id == id);
    await _saveAllMedia(items, sessionKey);
  }

  Future<Uint8List> decryptMediaBytes(String fileId, Uint8List sessionKey) async {
    return await _storageService.readEncryptedBlob(fileId, sessionKey);
  }

  Future<void> _saveAllMedia(List<MediaItem> items, Uint8List sessionKey) async {
    final jsonStr = await _storageService.readMetadata(sessionKey);
    Map<String, dynamic> rootData = {};
    if (jsonStr != null) {
      try {
        rootData = jsonDecode(jsonStr);
      } catch (_) {}
    }
    rootData['media'] = items.map((m) => m.toJson()).toList();
    await _storageService.saveMetadata(jsonEncode(rootData), sessionKey);
  }
}
