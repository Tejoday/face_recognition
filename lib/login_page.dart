import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'home_page.dart';
import 'dart:io' show Platform;
import 'dart:js' as js;
import 'dart:html' as html;
import 'dart:ui' as ui;

// Change this to your PC's IP address when deploying, e.g., 'http://192.168.1.100:3000'
const String baseUrl = 'http://localhost:3000';

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  bool _isRegistering = false;
  String _statusMessage = "Initializing camera...";
  String _userName = "";
  final TextEditingController _nameController = TextEditingController();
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
          _statusMessage = "No cameras found";
          _isCameraInitialized = true;
        });
        return;
      }

      // Use front camera for face detection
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
          _statusMessage = "Camera ready. Look at the camera to begin.";
        });

        // Add camera health check
        _cameraController!.addListener(_onCameraStateChanged);

        _cameraController!.startImageStream(_processCameraImage);
      }
    } catch (e) {
      print('Camera initialization error: $e');
      setState(() {
        _statusMessage = "Error initializing camera: $e";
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
        _statusMessage = "Camera ready. Look at the camera to begin.";
      });

      // Start face detection loop
      _detectFacesWeb();
    } catch (e) {
      print('Web camera initialization error: $e');
      setState(() {
        _statusMessage = "Error initializing camera: $e";
        _isCameraInitialized = true;
      });
    }
  }

  Future<void> _detectFacesWeb() async {
    if (_isProcessing || !_isWeb) return;

    _isProcessing = true;

    try {
      final detections = await js.context.callMethod('detectFaces', [_videoElement]);
      if (detections.length > 0) {
        if (mounted) {
          setState(() {
            _statusMessage = "Face detected! ${_isRegistering ? 'Registering...' : 'Verifying...'}";
          });
        }

        // Simulate face data extraction for web
        final faceData = {
          'boundingBox': {'left': 0, 'top': 0, 'right': 100, 'bottom': 100},
          'landmarks': {},
          'contours': {},
        };

        if (_isRegistering) {
          await _registerUser(faceData);
        } else {
          await _verifyUser(faceData);
        }
      } else {
        if (mounted) {
          setState(() {
            _statusMessage = "No face detected. Please look at the camera.";
          });
        }
      }
    } catch (e) {
      print('Face detection error: $e');
      if (mounted) {
        setState(() {
          _statusMessage = "Error processing image: $e";
        });
      }
    }

    _isProcessing = false;

    // Continue detection
    Future.delayed(Duration(milliseconds: 100), _detectFacesWeb);
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessing) return;

    _isProcessing = true;

    try {
      // For mobile, simulate face detection since Google ML Kit is removed
      final faces = <dynamic>[]; // Placeholder

      if (faces.isNotEmpty) {
        final face = faces.first;

        if (mounted) {
          setState(() {
            _statusMessage = "Face detected! ${_isRegistering ? 'Registering...' : 'Verifying...'}";
          });
        }

        // Extract face data for recognition/storage
        final faceData = _extractFaceData(face);

        if (_isRegistering) {
          await _registerUser(faceData);
        } else {
          await _verifyUser(faceData);
        }
      } else {
        if (mounted) {
          setState(() {
            _statusMessage = "No face detected. Please look at the camera.";
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = "Error processing image: $e";
        });
      }
    }

    _isProcessing = false;
  }

  Map<String, dynamic> _extractFaceData(dynamic face) {
    // Extract face contours and landmarks for recognition
    final Map<String, dynamic> faceData = {
      'boundingBox': {
        'left': face.boundingBox.left,
        'top': face.boundingBox.top,
        'right': face.boundingBox.right,
        'bottom': face.boundingBox.bottom,
      },
      'landmarks': {},
      'contours': {},
    };
    
    // Extract face landmarks
    if (face.landmarks.isNotEmpty) {
      face.landmarks.forEach((type, landmark) {
        if (landmark != null) {
          faceData['landmarks'][type.toString()] = {
            'x': landmark.position.x,
            'y': landmark.position.y,
          };
        }
      });
    }
    
    // Extract face contours
    if (face.contours.isNotEmpty) {
      face.contours.forEach((type, contour) {
        if (contour != null && contour.points.isNotEmpty) {
          faceData['contours'][type.toString()] = contour.points.map((point) {
            return {
              'x': point.x,
              'y': point.y,
            };
          }).toList();
        }
      });
    }
    
    return faceData;
  }
  
  Future<void> _registerUser(Map<String, dynamic> faceData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': _userName,
          'faceData': faceData,
        }),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          setState(() {
            _statusMessage = "Registration successful!";
            _isRegistering = false;
          });
        }
        
        // Navigate to home page after successful registration
        await Future.delayed(const Duration(seconds: 1));
        _navigateToHome();
      } else {
        if (mounted) {
          setState(() {
            _statusMessage = "Registration failed: ${response.body}";
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = "Error during registration: $e";
        });
      }
    }
  }
  
  Future<void> _verifyUser(Map<String, dynamic> faceData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'faceData': faceData,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _statusMessage = "Welcome back, ${data['name']}!";
          });
        }

        // Navigate to home page after successful verification
        await Future.delayed(const Duration(seconds: 1));
        _navigateToHome();
      } else {
        if (mounted) {
          setState(() {
            _statusMessage = "Verification failed: Face not recognized";
          });
        }
      }
    } catch (e) {
      print('Login verification error: $e');
      if (mounted) {
        setState(() {
          _statusMessage = "Error during verification: $e";
        });
      }
    }
  }

  void _onCameraStateChanged() {
    if (_cameraController != null && mounted) {
      if (_cameraController!.value.hasError) {
        print('Camera error: ${_cameraController!.value.errorDescription}');
        setState(() {
          _statusMessage = "Camera error detected. Attempting to recover...";
        });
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
      if (mounted) {
        setState(() {
          _statusMessage = "Camera recovery failed. Please restart the app.";
        });
      }
    }
  }
  
  void _navigateToHome() {
    if (_cameraController != null) {
      _cameraController!.stopImageStream();
      _cameraController!.dispose();
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const HomePage()),
    );
  }
  
  void _showRegistrationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Register New User'),
        content: TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Your Name',
            hintText: 'Enter your name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _userName = _nameController.text;
                _isRegistering = true;
                _statusMessage = "Look at the camera to register your face";
              });
              Navigator.of(context).pop();
            },
            child: const Text('Register'),
          ),
        ],
      ),
    );
  }
  
  @override
  void dispose() {
    _cameraController?.dispose();
    if (_isWeb) {
      _videoElement?.srcObject?.getTracks().forEach((track) => track.stop());
    }
    _nameController.dispose();
    super.dispose();
  }



  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Face Recognition Login'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(_statusMessage),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Recognition Login'),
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
                child: HtmlElementView(viewType: 'login-video-view'),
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
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _statusMessage,
                    style: const TextStyle(fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: _cameraController != null && _cameraController!.value.isInitialized ? () {
                          setState(() {
                            _isRegistering = false;
                            _statusMessage = "Looking for your face...";
                          });
                        } : null,
                        child: const Text('Login'),
                      ),
                      ElevatedButton(
                        onPressed: _cameraController != null && _cameraController!.value.isInitialized ? _showRegistrationDialog : null,
                        child: const Text('Register New User'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}