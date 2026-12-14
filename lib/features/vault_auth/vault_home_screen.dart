import 'package:flutter/material.dart';
import 'vault_auth_controller.dart';
import '../vault_media/media_vault_screen.dart';
import '../vault_media/media_service.dart';
import '../vault_notes/notes_vault_screen.dart';

class VaultHomeScreen extends StatefulWidget {
  final VaultAuthController authController;
  final VoidCallback onLock;

  const VaultHomeScreen({
    Key? key,
    required this.authController,
    required this.onLock,
  }) : super(key: key);

  @override
  State<VaultHomeScreen> createState() => _VaultHomeScreenState();
}

class _VaultHomeScreenState extends State<VaultHomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final sessionKey = widget.authController.sessionKey;
    if (sessionKey == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onLock());
      return const Scaffold(backgroundColor: Colors.black);
    }

    final screens = [
      MediaVaultScreen(key: const ValueKey('media_image'), sessionKey: sessionKey, mediaType: MediaType.image),
      MediaVaultScreen(key: const ValueKey('media_video'), sessionKey: sessionKey, mediaType: MediaType.video),
      MediaVaultScreen(key: const ValueKey('media_audio'), sessionKey: sessionKey, mediaType: MediaType.audio),
      NotesVaultScreen(key: const ValueKey('notes_screen'), sessionKey: sessionKey),
    ];

    const titles = ['Images', 'Videos', 'Audios', 'Notes'];

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text('Rubix Vault - ${titles[_currentIndex]}', style: const TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.lock, color: Color(0xFFE53935)),
          onPressed: () {
            widget.authController.lockVault();
            widget.onLock();
          },
          tooltip: 'Lock Vault',
        ),
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF1E1E1E),
        selectedItemColor: const Color(0xFFE53935),
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.image), label: 'Images'),
          BottomNavigationBarItem(icon: Icon(Icons.videocam), label: 'Videos'),
          BottomNavigationBarItem(icon: Icon(Icons.audiotrack), label: 'Audios'),
          BottomNavigationBarItem(icon: Icon(Icons.note), label: 'Notes'),
        ],
      ),
    );
  }
}
