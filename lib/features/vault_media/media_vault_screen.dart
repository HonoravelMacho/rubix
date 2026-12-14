import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'media_service.dart';

class MediaVaultScreen extends StatefulWidget {
  final Uint8List sessionKey;
  final MediaType mediaType;

  const MediaVaultScreen({
    Key? key,
    required this.sessionKey,
    required this.mediaType,
  }) : super(key: key);

  @override
  State<MediaVaultScreen> createState() => _MediaVaultScreenState();
}

class _MediaVaultScreenState extends State<MediaVaultScreen> {
  final MediaService _mediaService = MediaService();
  List<MediaItem> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedia();
  }

  Future<void> _loadMedia() async {
    setState(() => _isLoading = true);
    final allItems = await _mediaService.getMediaItems(widget.sessionKey);
    setState(() {
      _items = allItems.where((item) => item.type == widget.mediaType).toList();
      _isLoading = false;
    });
  }

  Future<void> _importFile() async {
    FileType fileType = FileType.any;
    if (widget.mediaType == MediaType.image) fileType = FileType.image;
    if (widget.mediaType == MediaType.video) fileType = FileType.video;
    if (widget.mediaType == MediaType.audio) fileType = FileType.audio;

    final result = await FilePicker.platform.pickFiles(type: fileType, withData: true);
    if (result != null && result.files.single.bytes != null) {
      final file = result.files.single;
      setState(() => _isLoading = true);
      await _mediaService.addMedia(file.bytes!, file.name, widget.mediaType, widget.sessionKey);
      await _loadMedia();
    }
  }

  Future<void> _viewItem(MediaItem item) async {
    setState(() => _isLoading = true);
    final decryptedBytes = await _mediaService.decryptMediaBytes(item.fileId, widget.sessionKey);
    setState(() => _isLoading = false);

    if (!mounted) return;

    if (widget.mediaType == MediaType.image) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  child: Image.memory(decryptedBytes),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // For video/audio, show info or playback dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: Text(item.name, style: const TextStyle(color: Colors.white)),
          content: Text(
            'Secure ${widget.mediaType.name} loaded successfully (${decryptedBytes.length} bytes).',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close', style: TextStyle(color: Color(0xFFE53935))),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _deleteItem(String id, String fileId) async {
    await _mediaService.deleteMedia(id, fileId, widget.sessionKey);
    _loadMedia();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)));
    }

    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.mediaType == MediaType.image
                  ? Icons.image_outlined
                  : widget.mediaType == MediaType.video
                      ? Icons.videocam_outlined
                      : Icons.audiotrack_outlined,
              size: 64,
              color: Colors.white24,
            ),
            const SizedBox(height: 16),
            Text('No secure ${widget.mediaType.name}s imported.', style: const TextStyle(color: Colors.white60, fontSize: 16)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white),
              onPressed: _importFile,
              icon: const Icon(Icons.add),
              label: Text('Import ${widget.mediaType.name.toUpperCase()}'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: widget.mediaType == MediaType.image
          ? GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return GestureDetector(
                  onTap: () => _viewItem(item),
                  onLongPress: () => _deleteItem(item.id, item.fileId),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Icon(Icons.image, color: Colors.white54, size: 40),
                    ),
                  ),
                );
              },
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return Card(
                  color: const Color(0xFF1E1E1E),
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: Icon(
                      widget.mediaType == MediaType.video ? Icons.videocam : Icons.audiotrack,
                      color: const Color(0xFFE53935),
                    ),
                    title: Text(item.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    onTap: () => _viewItem(item),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () => _deleteItem(item.id, item.fileId),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFE53935),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: _importFile,
      ),
    );
  }
}
