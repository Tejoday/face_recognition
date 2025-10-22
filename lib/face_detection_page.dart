import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:io' show Platform;
import 'dart:js' as js;
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:convert';
import 'dart:ui' as ui;

class FaceDetectionPage extends StatefulWidget {
  const FaceDetectionPage({Key? key}) : super(key: key);

  @override
  State<FaceDetectionPage> createState() => _FaceDetectionPageState();
}

class _FaceDetectionPageState extends State<FaceDetectionPage> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  List<dynamic> _faces = [];
  bool _isProcessing = false;
  bool _isWeb = false;
  html.VideoElement? _videoElement;
  html.CanvasElement? _canvasElement;

  @override
  void initState() {
    super.initState();
    _isWeb = html.window.navigator.userAgent.contains('Dart') || html.window.navigator.userAgent.contains('Flutter');
    if (_isWeb) {
      _initializeWebCamera();
    } else {
      _initializeCamera();
    }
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

      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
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

  Future<void> _initializeWebCamera() async {
    try {
      _videoElement = html.VideoElement();
      _canvasElement = html.CanvasElement();

      // For web, we don't need to register the view factory, just use the video element directly

      final stream = await html.window.navigator.getUserMedia(video: {'facingMode': 'user'});
      _videoElement!.srcObject = stream;
      _videoElement!.autoplay = true;
      _videoElement!.muted = true;
      await _videoElement!.play();

      // Load Face-API.js models
      await js.context.callMethod('loadFaceApiModels');

      setState(() {
        _isCameraInitialized = true;
      });

      // Start face detection loop
      _detectFacesWeb();
    } catch (e) {
      print('Web camera initialization error: $e');
      setState(() {
        _isCameraInitialized = true;
      });
    }
  }

  Future<void> _detectFacesWeb() async {
    if (_isProcessing || !_isWeb) return;

    _isProcessing = true;

    try {
      final detections = await js.context.callMethod('detectFaces', [_videoElement]);
      if (mounted) {
        setState(() {
          _faces = detections;
        });
      }
    } catch (e) {
      print('Face detection error: $e');
    }

    _isProcessing = false;

    // Continue detection
    Future.delayed(Duration(milliseconds: 100), _detectFacesWeb);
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
    if (_isProcessing) return;

    _isProcessing = true;

    try {
      // For mobile, we can't use Google ML Kit anymore, so we'll simulate face detection
      // In a real implementation, you'd integrate a mobile-compatible face detection library
      final faces = <dynamic>[]; // Placeholder

      if (mounted) {
        setState(() {
          _faces = faces;
        });
      }
    } catch (e) {
      // Handle error silently
    }

    _isProcessing = false;
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    if (_isWeb) {
      _videoElement?.srcObject?.getTracks().forEach((track) => track.stop());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Face Detection'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Detection'),
      ),
      body: Column(
        children: [
          if (_isWeb && _videoElement != null)
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.blue, width: 3),
                ),
                child: HtmlElementView(viewType: 'video-view'),
              ),
            )
          else if (_cameraController != null && _cameraController!.value.isInitialized)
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
            flex: 1,
            child: Container(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  'Faces detected: ${_faces.length}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


