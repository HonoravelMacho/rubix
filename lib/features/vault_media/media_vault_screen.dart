import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';
import 'media_service.dart';
import '../vault_auth/vault_auth_controller.dart';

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
    VaultAuthController.isExternalIntentActive = true;
    try {
      if (widget.mediaType == MediaType.image) {
        final picker = ImagePicker();
        final pickedFile = await picker.pickImage(source: ImageSource.gallery);
        if (pickedFile != null) {
          final bytes = await pickedFile.readAsBytes();
          setState(() => _isLoading = true);
          await _mediaService.addMedia(bytes, pickedFile.name, MediaType.image, widget.sessionKey, originalPath: pickedFile.path);
          await _loadMedia();
        }
      } else if (widget.mediaType == MediaType.video) {
        final picker = ImagePicker();
        final pickedFile = await picker.pickVideo(source: ImageSource.gallery);
        if (pickedFile != null) {
          final bytes = await pickedFile.readAsBytes();
          setState(() => _isLoading = true);
          await _mediaService.addMedia(bytes, pickedFile.name, MediaType.video, widget.sessionKey, originalPath: pickedFile.path);
          await _loadMedia();
        }
      } else {
        FileType fileType = FileType.audio;
        final result = await FilePicker.platform.pickFiles(type: fileType, withData: true);
        if (result != null && result.files.single.path != null) {
          final file = result.files.single;
          Uint8List? bytes = file.bytes;
          if (bytes == null && file.path != null) {
            bytes = await File(file.path!).readAsBytes();
          }
          if (bytes != null) {
            setState(() => _isLoading = true);
            await _mediaService.addMedia(bytes, file.name, MediaType.audio, widget.sessionKey, originalPath: file.path);
            await _loadMedia();
          }
        }
      }
    } finally {
      VaultAuthController.isExternalIntentActive = false;
    }
  }

  void _showRenameDialog(MediaItem item) {
    final controller = TextEditingController(text: item.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Rename Item', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF1744))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5A000A)),
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await _mediaService.renameMedia(item.id, newName, widget.sessionKey);
                Navigator.pop(context);
                _loadMedia();
              }
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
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
                  icon: const Icon(Icons.close, color: Colors.redAccent, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (widget.mediaType == MediaType.video) {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/${item.id}_${item.name}');
      await tempFile.writeAsBytes(decryptedBytes);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => _VideoPlayerDialog(file: tempFile, title: item.name),
      );
    } else if (widget.mediaType == MediaType.audio) {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/${item.id}_${item.name}');
      await tempFile.writeAsBytes(decryptedBytes);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => _AudioPlayerDialog(file: tempFile, title: item.name),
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
      return const Center(child: CircularProgressIndicator(color: Color(0xFFFF1744)));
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
              color: Colors.red[900],
            ),
            const SizedBox(height: 16),
            Text(
              'No secure ${widget.mediaType.name}s imported.',
              style: TextStyle(color: Colors.red[300], fontSize: 16, fontFamily: 'monospace'),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B0005),
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent, width: 1),
              ),
              onPressed: _importFile,
              icon: const Icon(Icons.add),
              label: Text('IMPORT ${widget.mediaType.name.toUpperCase()}'),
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
                  onLongPress: () => _showRenameDialog(item),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A0002),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red[900]!, width: 1.5),
                    ),
                    child: Stack(
                      children: [
                        const Center(child: Icon(Icons.image, color: Colors.redAccent, size: 36)),
                        Positioned(
                          bottom: 4,
                          left: 4,
                          right: 4,
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10, color: Colors.white70, fontFamily: 'monospace'),
                          ),
                        ),
                      ],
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
                  color: const Color(0xFF1A0002),
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Colors.red[900]!, width: 1),
                  ),
                  child: ListTile(
                    leading: Icon(
                      widget.mediaType == MediaType.video ? Icons.videocam : Icons.audiotrack,
                      color: const Color(0xFFFF1744),
                    ),
                    title: Text(
                      item.name,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                    ),
                    onTap: () => _viewItem(item),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, color: Colors.white70, size: 20),
                          onPressed: () => _showRenameDialog(item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                          onPressed: () => _deleteItem(item.id, item.fileId),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF5A000A),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
        onPressed: _importFile,
      ),
    );
  }
}

class _VideoPlayerDialog extends StatefulWidget {
  final File file;
  final String title;

  const _VideoPlayerDialog({Key? key, required this.file, required this.title}) : super(key: key);

  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.file)
      ..initialize().then((_) {
        setState(() {
          _isInitialized = true;
          _controller.play();
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0D0002),
      title: Text(widget.title, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 16)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 400),
        child: _isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const Center(child: CircularProgressIndicator(color: Color(0xFFFF1744))),
      ),
      actions: [
        IconButton(
          icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.redAccent),
          onPressed: () {
            setState(() {
              _controller.value.isPlaying ? _controller.pause() : _controller.play();
            });
          },
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    );
  }
}

class _AudioPlayerDialog extends StatefulWidget {
  final File file;
  final String title;

  const _AudioPlayerDialog({Key? key, required this.file, required this.title}) : super(key: key);

  @override
  State<_AudioPlayerDialog> createState() => _AudioPlayerDialogState();
}

class _AudioPlayerDialogState extends State<_AudioPlayerDialog> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _playAudio();
  }

  Future<void> _playAudio() async {
    await _audioPlayer.play(DeviceFileSource(widget.file.path));
    setState(() => _isPlaying = true);
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0D0002),
      title: Text(widget.title, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.audiotrack, size: 64, color: Color(0xFFFF1744)),
          const SizedBox(height: 16),
          Text(_isPlaying ? 'Playing Audio...' : 'Audio Paused', style: const TextStyle(color: Colors.white70)),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.redAccent),
          onPressed: () async {
            if (_isPlaying) {
              await _audioPlayer.pause();
              setState(() => _isPlaying = false);
            } else {
              await _audioPlayer.resume();
              setState(() => _isPlaying = true);
            }
          },
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    );
  }
}
