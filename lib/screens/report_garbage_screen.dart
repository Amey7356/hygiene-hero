import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../widgets/animated_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/disposal_guide_sheet.dart';
import '../services/location_service.dart';
import '../services/firebase_service.dart';
import '../services/tflite_waste_classifier.dart';
import '../services/gemini_waste_classifier.dart';
import 'location_picker_screen.dart';
import 'login_screen.dart';

class ReportGarbageScreen extends StatefulWidget {
  const ReportGarbageScreen({super.key});

  static const routeName = '/report';

  @override
  State<ReportGarbageScreen> createState() => _ReportGarbageScreenState();
}

class _ReportGarbageScreenState extends State<ReportGarbageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  final _locationService = const LocationService();
  final _firebaseService = FirebaseService.instance;
  final _classifier = const TfliteWasteClassifier();
  
  String? _selectedImagePath;
  String? _selectedWasteCategory;
  bool _isSubmitting = false;
  LatLng? _reportLocation;
  String? _placeName;
  bool _isGettingLocation = false;
  bool _isResolvingAddress = false;

  final List<String> _wasteCategories = [
    'Plastic',
    'Paper',
    'Wet Waste',
    'Glass',
    'Medical',
    'E-waste',
    'Other',
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _selectedImagePath = image.path;
        });
        await _runClassification(image.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick image: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _runClassification(String imagePath) async {
    setState(() => _selectedWasteCategory = 'Analyzing...');
    try {
      final result = await GeminiWasteClassifier().classifyDetailed(imagePath);
      if (!mounted || result == null) return;
      setState(() {
        _selectedWasteCategory = result.category;
        _aiResult = result;
      });
    } catch (e) {
      debugPrint('Waste classification error: $e');
      if (mounted) setState(() => _selectedWasteCategory = null);
    }
  }

  WasteClassificationResult? _aiResult;

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    try {
      final serviceEnabled = await _locationService.isServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable location services')),
        );
        setState(() => _isGettingLocation = false);
        return;
      }

      final permissionGranted = await _locationService.ensurePermission();
      if (!permissionGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission is required')),
        );
        setState(() => _isGettingLocation = false);
        return;
      }

      final position = await _locationService.getCurrentPosition();
      final latLng = _locationService.positionToLatLng(position);
      
      setState(() {
        _reportLocation = latLng;
        _placeName = null;
        _isGettingLocation = false;
      });

      await _resolvePlaceName(latLng);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isGettingLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to get location: $e')),
      );
    }
  }

  Future<void> _resolvePlaceName(LatLng location) async {
    if (!mounted) return;
    setState(() {
      _isResolvingAddress = true;
      _placeName = null;
    });

    try {
      final placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );

      String? friendlyName;
      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        final parts = <String?>[
          placemark.name,
          placemark.street,
          placemark.subLocality,
          placemark.locality,
          placemark.administrativeArea,
        ]
            .where((part) => part != null && part!.trim().isNotEmpty)
            .map((part) => part!.trim())
            .toList();
        if (parts.isNotEmpty) {
          friendlyName = parts.take(3).join(', ');
        }
      }

      if (!mounted) return;
      setState(() {
        _placeName = friendlyName ??
            'Dropped pin near ${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}';
        _isResolvingAddress = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _placeName = 'Lat: ${location.latitude.toStringAsFixed(6)}, Lng: ${location.longitude.toStringAsFixed(6)}';
        _isResolvingAddress = false;
      });
    }
  }

  Future<void> _openLocationPicker() async {
    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialLocation: _reportLocation,
        ),
      ),
    );

    if (selected == null) return;
    if (!mounted) return;

    setState(() {
      _reportLocation = selected;
      _placeName = null;
    });
    await _resolvePlaceName(selected);
  }

  void _showDisposalGuide() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DisposalGuideSheet(
        category: _selectedWasteCategory,
      ),
    );
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    if (FirebaseService.instance.currentUser == null) {
      if (!mounted) return;
      Navigator.of(context).pushNamed(LoginScreen.routeName);
      return;
    }
    if (_selectedImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please take a photo')),
      );
      return;
    }
    if (_reportLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture location')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    
    try {
      await _firebaseService.submitGarbageReport(
        imagePath: _selectedImagePath!,
        location: _reportLocation!,
        category: _selectedWasteCategory,
        description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      );
      
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      // Show immediate notification
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report submitted successfully!'),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 2),
        ),
      );

      // Show success dialog
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 64),
              ),
              const SizedBox(height: 24),
              const Text(
                'Report Submitted!',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: -0.5),
              ),
              const SizedBox(height: 12),
              const Text(
                'Thank you for keeping Kolhapur clean. Municipal workers have been notified of this location.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop(); // Close dialog
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Great, thanks!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      );

      if (mounted) {
        // Ensure we navigate back to the previous screen
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report Garbage')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Photo
                AnimatedCard(
                  delay: const Duration(milliseconds: 0),
                  child: Card(
                    child: InkWell(
                      onTap: _pickImage,
                      child: Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          color: AppColors.background,
                        ),
                        child: _selectedImagePath == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.camera_alt_outlined, size: 48, color: AppColors.textMuted),
                                  SizedBox(height: AppSpacing.md),
                                  Text('Tap to take photo'),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(AppRadius.xl),
                                child: Image.file(File(_selectedImagePath!), fit: BoxFit.cover),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // AI Insight
                if (_selectedImagePath != null)
                  AnimatedCard(
                    delay: const Duration(milliseconds: 50),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryGreen.withOpacity(0.15),
                            AppColors.primaryBlue.withOpacity(0.08)
                          ],
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(color: AppColors.primaryGreen.withOpacity(0.3), width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_awesome_rounded, color: AppColors.primaryGreen, size: 22),
                              const SizedBox(width: 8),
                              const Text('Precision AI Analysis',
                                  style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryGreen, fontSize: 16)),
                              const Spacer(),
                              if (_aiResult != null)
                                Text('${(_aiResult!.confidence * 100).toStringAsFixed(0)}% Match',
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryGreen, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Detected Category:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(color: AppColors.primaryGreen, borderRadius: BorderRadius.circular(20)),
                                child: Text(_selectedWasteCategory ?? 'Analyzing...',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                              ),
                            ],
                          ),
                          if (_aiResult != null && _aiResult!.reasoning.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            const Text('AI Reasoning:',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(_aiResult!.reasoning,
                                style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4)),
                          ],
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),

                // Location
                AnimatedCard(
                  delay: const Duration(milliseconds: 100),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.location_on, color: _reportLocation != null ? AppColors.primaryGreen : AppColors.textMuted, size: 20),
                              const SizedBox(width: AppSpacing.sm),
                              const Text('Location', style: TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (_reportLocation != null)
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(color: AppColors.primaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(AppRadius.md)),
                              child: Text(_placeName ?? 'Captured Location', style: const TextStyle(fontSize: 12)),
                            ),
                          const SizedBox(height: AppSpacing.md),
                          Column(
                            children: [
                              SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _isGettingLocation ? null : _getCurrentLocation, icon: const Icon(Icons.my_location), label: Text(_isGettingLocation ? 'Getting location...' : 'Current Location'))),
                              const SizedBox(height: AppSpacing.sm),
                              SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _openLocationPicker, icon: const Icon(Icons.map), label: const Text('Pick on Map'))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Category
                AnimatedCard(
                  delay: const Duration(milliseconds: 150),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Waste Category', style: TextStyle(fontWeight: FontWeight.w600)),
                              IconButton(onPressed: _showDisposalGuide, icon: const Icon(Icons.info_outline_rounded, size: 20, color: AppColors.primaryGreen)),
                            ],
                          ),
                          Wrap(
                            spacing: AppSpacing.sm,
                            children: _wasteCategories.map((cat) => FilterChip(
                              label: Text(cat),
                              selected: _selectedWasteCategory == cat,
                              onSelected: (val) => setState(() => _selectedWasteCategory = val ? cat : null),
                            )).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Description
                AnimatedCard(
                  delay: const Duration(milliseconds: 200),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(labelText: 'Description (optional)', border: InputBorder.none),
                        maxLines: 3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                PrimaryButton(label: 'Submit Report', icon: Icons.send_rounded, isLoading: _isSubmitting, onPressed: _submitReport),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
