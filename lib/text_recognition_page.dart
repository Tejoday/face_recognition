import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

class TextRecognitionPage extends StatefulWidget {
  const TextRecognitionPage({Key? key}) : super(key: key);

  @override
  State<TextRecognitionPage> createState() => _TextRecognitionPageState();
}

class _TextRecognitionPageState extends State<TextRecognitionPage> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  String _text = '';
  // Text recognition removed due to Google ML Kit dependency

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _isCameraInitialized = true;
        });
        return;
      }

      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });

        // Add camera health check
        _cameraController!.addListener(_onCameraStateChanged);

        _cameraController!.startImageStream(_processCameraImage);
      }
    } catch (e) {
      print('Camera initialization error: $e');
      setState(() {
        _isCameraInitialized = true;
      });
    }
  }

  void _onCameraStateChanged() {
    if (_cameraController != null && mounted) {
      if (_cameraController!.value.hasError) {
        print('Camera error: ${_cameraController!.value.errorDescription}');
        // Attempt to reinitialize camera on error
        _reinitializeCamera();
      }
    }
  }

  Future<void> _reinitializeCamera() async {
    try {
      await _cameraController?.dispose();
      await _initializeCamera();
    } catch (e) {
      print('Camera reinitialization failed: $e');
    }
  }

  Future<void> _processCameraImage(CameraImage image) async {
    // Text recognition functionality removed due to Google ML Kit dependency
    // In a real implementation, you'd integrate a mobile-compatible text recognition library
    if (mounted) {
      setState(() {
        _text = 'Text recognition not available on this platform';
      });
    }
  }



  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('ML Kit Text Recognition'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('ML Kit Text Recognition'),
      ),
      body: Column(
        children: [
          if (_cameraController != null && _cameraController!.value.isInitialized)
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.blue, width: 3),
                ),
                child: CameraPreview(_cameraController!),
              ),
            )
          else
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey, width: 3),
                  color: Colors.grey[200],
                ),
                child: const Center(
                  child: Text(
                    'Camera not available',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ),
              ),
            ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: _text.isNotEmpty
                    ? Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(_text),
                      )
                    : const Center(
                        child: Text(
                          'Point camera at text to recognize',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}