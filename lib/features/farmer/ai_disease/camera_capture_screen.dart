// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '/services/translation/translation_mixin.dart';

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});
  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen>
    with TranslationMixin {
  CameraController? _controller;
  Future<void>? _initF;
  List<CameraDescription> _cameras = const [];
  final bool _muted = true;

  @override
  void initState() {
    super.initState();
    _preloadCameraCaptureTranslations();
    _init();
  }

  /// Preload all translations for camera capture screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadCameraCaptureTranslations() {
    // Screen navigation
    tr('Camera Capture');
    tr('Back');
    tr('Close');
    tr('Exit');

    // Camera controls
    tr('Capture');
    tr('Take Photo');
    tr('Take Picture');
    tr('Retake');
    tr('Shutter');

    // Instructions
    tr('Fit the crop damage\nwithin the frame');
    tr('Focus on the damaged area');
    tr('Position the crop within the frame');
    tr('Center the crop damage');
    tr('Align the crop properly');

    // Tip messages
    tr('AgroAi Pro works best with crops 😎');
    tr('Best results with clear crop images');
    tr('Good lighting improves detection');
    tr('Keep camera steady');
    tr('Focus on affected area');

    // Dialog elements
    tr('Diagnose Tips');
    tr('Camera Tips');
    tr('How to Capture');
    tr('Got it');
    tr('OK');
    tr('Understood');
    tr('Close');

    // Detailed tips
    tr(
      '1. Get close to the crop and make sure to fit the crop damage within the frame.',
    );
    tr('2. Make sure the camera is properly focused on the crop damage.');
    tr(
      "3. Make sure the crop is clearly visible and it's not too dark or bright.",
    );

    // Additional instructions
    tr('Get close to the crop');
    tr('Fit the damage within frame');
    tr('Ensure proper focus');
    tr('Check lighting conditions');
    tr('Avoid shadows');
    tr('Use natural light');
    tr('Hold camera steady');
    tr('Clear visibility required');

    // Audio controls
    tr('Sound On');
    tr('Sound Off');
    tr('Mute');
    tr('Unmute');
    tr('Audio enabled');
    tr('Audio disabled');

    // Gallery/Library access
    tr('Photo Library');
    tr('Gallery');
    tr('Choose from Library');
    tr('Select Photo');
    tr('Browse Photos');

    // Help and support
    tr('Help');
    tr('Tips');
    tr('Guide');
    tr('Instructions');
    tr('How to use');
    tr('Tutorial');

    // Error messages
    tr('Camera not available');
    tr('Failed to initialize camera');
    tr('Camera permission required');
    tr('No camera detected');
    tr('Failed to capture image');
    tr('Camera error');

    // Status messages
    tr('Initializing camera...');
    tr('Camera ready');
    tr('Loading...');
    tr('Please wait');
    tr('Processing');

    // Quality tips
    tr('Ensure good lighting');
    tr('Avoid blurry images');
    tr('Keep distance optimal');
    tr('Frame the entire leaf');
    tr('Capture full damage area');

    debugPrint('✅ Camera Capture Screen: All translations preloaded');
  }

  Future<void> _init() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;
      _controller = CameraController(
        _cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _initF = _controller!.initialize();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: _controller == null
                  ? const SizedBox()
                  : FutureBuilder(
                      future: _initF,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          );
                        }
                        return CameraPreview(_controller!);
                      },
                    ),
            ),
            // Focus frame + tip bubble + controls
            Positioned.fill(
              child: Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          color: Colors.white,
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const Spacer(),
                        Icon(
                          _muted ? Icons.volume_off : Icons.volume_up,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                  // Center frame with instruction (takes remaining space)
                  Expanded(child: Center(child: _FrameOverlay())),
                  // Bottom section (tip + controls) with SafeArea padding
                  Padding(
                    padding: EdgeInsets.only(
                      left: 24,
                      right: 24,
                      bottom: MediaQuery.of(context).padding.bottom + 12,
                      top: 8,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Tip bubble
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            tr('AgroAi Pro works best with crops 😎'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _RoundBtn(
                              icon: Icons.photo_library_outlined,
                              onTap: () => Navigator.pop(context, null),
                            ),
                            _Shutter(
                              onTap: () async {
                                if (_controller == null ||
                                    !_controller!.value.isInitialized) {
                                  return;
                                }
                                try {
                                  final file = await _controller!.takePicture();
                                  if (!mounted) return;
                                  // ignore: use_build_context_synchronously
                                  Navigator.pop(context, file);
                                } catch (_) {}
                              },
                            ),
                            _RoundBtn(
                              icon: Icons.help_outline,
                              onTap: () => _showTips(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTips(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Diagnose Tips')),
        content: Text(
          '${tr('1. Get close to the crop and make sure to fit the crop damage within the frame.')}\n\n'
          '${tr('2. Make sure the camera is properly focused on the crop damage.')}\n\n'
          '${tr("3. Make sure the crop is clearly visible and it's not too dark or bright.")}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Got it')),
          ),
        ],
      ),
    );
  }
}

class _FrameOverlay extends StatelessWidget {
  String tr(String text) => text; // Placeholder for StatelessWidget

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        // Keep the frame square, capped by both width and height to avoid overflow on short screens.
        final size = math.min(maxW * 0.8, maxH * 0.6);
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              Text(
                tr('Fit the crop damage\nwithin the frame'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: const BoxDecoration(
          color: Colors.white24,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  final VoidCallback onTap;
  const _Shutter({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
      ),
    );
  }
}
