import 'dart:io';
import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;

// IMPORTANT: Replace this with your Gemini API key.
const String kGeminiApiKey = "AIzaSyD-rkIhsvBf_U82dysFOFhzvEjFZeirn5E";
const String kGeminiApiUrl = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-05-20:generateContent";
// IMPORTANT: Replace this with your ngrok URL (without /api at the end)
const String kBackendUrl = "https://1a6fef2d87dc.ngrok-free.app";

class ImageProcessingScreen extends StatefulWidget {
  final String imagePath;

  const ImageProcessingScreen({super.key, required this.imagePath});

  @override
  ImageProcessingScreenState createState() => ImageProcessingScreenState();
}

class ImageProcessingScreenState extends State<ImageProcessingScreen> {
  bool _isProcessing = false;
  String? _statusMessage;
  Position? _currentPosition;
  Uint8List? _optimizedImageBytes;
  String? _jurisdiction;
  bool _isDetectingJurisdiction = false;
  
  final _categoryController = ValueNotifier<String>('Pothole');
  final _issueTitleController = TextEditingController();
  final _issueDescriptionController = TextEditingController();
  final _locationController = TextEditingController();

  final List<String> _issueCategories = [
    'Pothole',
    'Flood',
    'Garbage',
    'Broken Streetlight',
    'Road Hazard',
    'Illegal Dumping',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _initialSetup();
  }

  @override
  void dispose() {
    _issueTitleController.dispose();
    _issueDescriptionController.dispose();
    _locationController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  // Initial setup: gets location and optimizes image
  Future<void> _initialSetup() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = "Getting location and optimizing image...";
    });

    try {
      final locationFuture = Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 20),
      );

      final imageFuture = File(widget.imagePath).readAsBytes();

      final results = await Future.wait([locationFuture, imageFuture]);
      _currentPosition = results[0] as Position;
      final imageBytes = results[1] as List<int>;

      final originalImage = img.decodeImage(Uint8List.fromList(imageBytes))!;
      final resizedImage = img.copyResize(originalImage, width: 400);
      _optimizedImageBytes = Uint8List.fromList(img.encodeJpg(resizedImage, quality: 40));

      _updateLocationDisplay();

      setState(() {
        _statusMessage = "Ready to create report.";
      });

      // Detect jurisdiction after getting location
      _detectJurisdiction();
    } on TimeoutException {
      setState(() {
        _statusMessage = "Error: Unable to get a precise location.";
      });
    } on Exception catch (e) {
      setState(() {
        _statusMessage = "Error during setup: $e";
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _updateLocationDisplay() {
    if (_currentPosition != null) {
      String locationText = "Lat: ${_currentPosition!.latitude.toStringAsFixed(6)}, "
          "Lon: ${_currentPosition!.longitude.toStringAsFixed(6)}";
      
      if (_jurisdiction != null && _jurisdiction!.isNotEmpty) {
        locationText += "\nJurisdiction: $_jurisdiction";
      } else if (_isDetectingJurisdiction) {
        locationText += "\nJurisdiction: Detecting...";
      } else {
        locationText += "\nJurisdiction: Unknown";
      }
      
      _locationController.text = locationText;
    }
  }

  // Detect jurisdiction using the backend
  Future<void> _detectJurisdiction() async {
    if (_currentPosition == null) return;

    setState(() {
      _isDetectingJurisdiction = true;
    });
    _updateLocationDisplay();

    try {
      final url = Uri.parse('$kBackendUrl/api/detect-jurisdiction');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({
          'latitude': _currentPosition!.latitude,
          'longitude': _currentPosition!.longitude,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          setState(() {
            _jurisdiction = responseData['jurisdiction'] ?? 'Unknown';
          });
          debugPrint('Jurisdiction detected: $_jurisdiction');
        } else {
          setState(() {
            _jurisdiction = 'Detection failed';
          });
          debugPrint('Jurisdiction detection failed: ${responseData['message']}');
        }
      } else {
        setState(() {
          _jurisdiction = 'Service unavailable';
        });
        debugPrint('Jurisdiction service error: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _jurisdiction = 'Detection error';
      });
      debugPrint('Error detecting jurisdiction: $e');
    } finally {
      setState(() {
        _isDetectingJurisdiction = false;
      });
      _updateLocationDisplay();
    }
  }

  // AI call to generate ISSUE description
  Future<void> _generateIssueDescription() async {
    if (_isProcessing || _optimizedImageBytes == null) return;
    setState(() {
      _isProcessing = true;
      _statusMessage = "Generating issue description with AI...";
    });

    final promptText = 
      "You are an AI assistant that analyzes an image of a civic issue. "
      "Provide a brief and factual description of the issue visible in the image. "
      "Do not include any location information or solutions. "
      "Respond in a single paragraph.";

    try {
      final base64Image = base64Encode(_optimizedImageBytes!);

      final payload = {
        'contents': [
          {
            'parts': [
              {'text': promptText},
              {
                'inlineData': {
                  'mimeType': 'image/jpeg',
                  'data': base64Image,
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'responseMimeType': 'text/plain',
        }
      };

      final response = await http.post(
        Uri.parse('$kGeminiApiUrl?key=$kGeminiApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final generatedText = jsonResponse['candidates'][0]['content']['parts'][0]['text'];
        _issueDescriptionController.text = generatedText.trim();
        setState(() {
          _statusMessage = "AI description generated successfully!";
        });
      } else {
        debugPrint('Gemini API error. Status: ${response.statusCode}, Response: ${response.body}');
        setState(() {
          _statusMessage = "Failed to generate AI response. Please try again.";
        });
      }
    } on Exception catch (e) {
      debugPrint('Error calling Gemini API: $e');
      setState(() {
        _statusMessage = "Error calling AI: $e";
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _submitReport() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _statusMessage = "Submitting report...";
    });
    
    try {
      final url = Uri.parse('$kBackendUrl/api/issues');
      
      debugPrint('Submitting to: $url');
      debugPrint('Data: ${json.encode({
        'category': _categoryController.value,
        'title': _issueTitleController.text,
        'description': _issueDescriptionController.text,
        'latitude': _currentPosition?.latitude,
        'longitude': _currentPosition?.longitude,
        'jurisdiction': _jurisdiction, // Include jurisdiction in the report
      })}');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({
          'category': _categoryController.value,
          'title': _issueTitleController.text,
          'description': _issueDescriptionController.text,
          'latitude': _currentPosition?.latitude,
          'longitude': _currentPosition?.longitude,
          'jurisdiction': _jurisdiction, // Include jurisdiction in the report
        }),
      );

      debugPrint('Response status: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (response.statusCode == 201) {
        debugPrint('Report submitted successfully!');
        setState(() {
          _statusMessage = "Report submitted successfully!";
        });
        if (context.mounted) {
          // Wait a bit to show success message
          await Future.delayed(const Duration(seconds: 2));
          context.go('/citizen');
        }
      } else {
        debugPrint('Backend error. Status: ${response.statusCode}, Response: ${response.body}');
        setState(() {
          _statusMessage = "Submission failed: ${response.body}";
        });
      }
    } on Exception catch (e) {
      debugPrint('Error during submission: $e');
      setState(() {
        _statusMessage = "Submission failed: $e";
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _showConfirmationDialog() {
    if (_issueTitleController.text.isEmpty || _issueDescriptionController.text.isEmpty) {
      setState(() {
        _statusMessage = "Please fill in the Title and Description.";
      });
      return;
    }
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Confirm Report"),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Image.file(File(widget.imagePath), height: 150, fit: BoxFit.cover),
                const SizedBox(height: 16),
                Text('Category: ${_categoryController.value}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Title: ${_issueTitleController.text}'),
                const SizedBox(height: 8),
                Text('Description: ${_issueDescriptionController.text}'),
                const SizedBox(height: 8),
                Text('Location: ${_locationController.text}'),
                if (_jurisdiction != null) ...[
                  const SizedBox(height: 8),
                  Text('Jurisdiction: $_jurisdiction', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Confirm & Post'),
              onPressed: () {
                Navigator.of(context).pop();
                _submitReport();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Process Report'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            context.go('/citizen/report-issue');
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: Image.file(
                    File(widget.imagePath),
                    fit: BoxFit.cover,
                    height: 200,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (_isProcessing || _isDetectingJurisdiction)
                const LinearProgressIndicator(
                  backgroundColor: Colors.blueGrey,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                )
              else if (_statusMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16, 
                      color: _statusMessage!.contains('Error') || _statusMessage!.contains('failed')
                          ? Colors.red 
                          : Colors.green
                    ),
                  ),
                ),
              
              const SizedBox(height: 16),
              _buildDropdownField(
                label: "Category",
                valueNotifier: _categoryController,
                items: _issueCategories,
              ),
              const SizedBox(height: 16),
              _buildEditableField(
                controller: _issueTitleController, 
                labelText: "Issue Title",
              ),
              const SizedBox(height: 16),
              _buildEditableField(
                controller: _issueDescriptionController, 
                labelText: "Issue Description", 
                maxLines: 3,
                onPressed: _generateIssueDescription,
              ),
              const SizedBox(height: 16),
              _buildLocationField(),

              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: (_isProcessing || _isDetectingJurisdiction) ? null : _showConfirmationDialog,
                icon: const Icon(Icons.send),
                label: const Text('Post Report'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: (_isProcessing || _isDetectingJurisdiction) ? null : () => context.go('/citizen/report-issue'),
                icon: const Icon(Icons.replay),
                label: const Text('Retake Photo'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationField() {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: _locationController,
            maxLines: 3,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: "Location & Jurisdiction",
              border: OutlineInputBorder(),
            ),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Column(
            children: [
              IconButton(
                onPressed: (_isProcessing || _isDetectingJurisdiction) ? null : _detectJurisdiction,
                icon: _isDetectingJurisdiction 
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                tooltip: 'Detect Jurisdiction',
                color: Colors.blueAccent,
              ),
              if (_jurisdiction != null)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _jurisdiction == 'Unknown' || _jurisdiction!.contains('error') 
                        ? Colors.red.shade100
                        : Colors.green.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _jurisdiction == 'Unknown' || _jurisdiction!.contains('error')
                          ? Colors.red.shade300
                          : Colors.green.shade300,
                    ),
                  ),
                  child: Icon(
                    _jurisdiction == 'Unknown' || _jurisdiction!.contains('error')
                        ? Icons.location_off
                        : Icons.location_on,
                    size: 16,
                    color: _jurisdiction == 'Unknown' || _jurisdiction!.contains('error')
                        ? Colors.red.shade600
                        : Colors.green.shade600,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditableField({
    required TextEditingController controller,
    required String labelText,
    int maxLines = 1,
    VoidCallback? onPressed,
    bool readOnly = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            maxLines: maxLines,
            readOnly: readOnly,
            decoration: InputDecoration(
              labelText: labelText,
              border: const OutlineInputBorder(),
            ),
            style: const TextStyle(fontSize: 16),
          ),
        ),
        if (onPressed != null)
          Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: IconButton(
              onPressed: _isProcessing ? null : onPressed,
              icon: const Icon(Icons.auto_awesome),
              tooltip: 'Auto-generate with AI',
              color: Colors.blueAccent,
            ),
          ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required ValueNotifier<String> valueNotifier,
    required List<String> items,
  }) {
    return ValueListenableBuilder<String>(
      valueListenable: valueNotifier,
      builder: (context, value, child) {
        return DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              valueNotifier.value = newValue;
            }
          },
        );
      },
    );
  }
}