import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../widgets/animated_card.dart';
import '../widgets/primary_button.dart';
import '../services/location_service.dart';
import '../services/firebase_service.dart';
import '../services/tflite_waste_classifier.dart';
import 'location_picker_screen.dart';

// TODO: Ensure the user’s image/GIF files exist at the referenced paths in assets/images/... before shipping.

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
    try {
      final suggestion = await _classifier.classify(imagePath);
      if (!mounted || suggestion == null) return;
      setState(() => _selectedWasteCategory = suggestion);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Suggested category: $suggestion'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Waste classification stub failed: $e');
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    try {
      // Check if location service is enabled
      final serviceEnabled = await _locationService.isServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enable location services'),
            duration: Duration(seconds: 3),
          ),
        );
        setState(() => _isGettingLocation = false);
        return;
      }

      // Request permission
      final permissionGranted = await _locationService.ensurePermission();
      if (!permissionGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission is required to report garbage location'),
            duration: Duration(seconds: 3),
          ),
        );
        setState(() => _isGettingLocation = false);
        return;
      }

      // Get current position
      final position = await _locationService.getCurrentPosition();
      final latLng = _locationService.positionToLatLng(position);
      
      setState(() {
        _reportLocation = latLng;
        _placeName = null;
        _isGettingLocation = false;
      });

      await _resolvePlaceName(latLng);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location captured successfully'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isGettingLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to get location: $e'),
          duration: const Duration(seconds: 3),
        ),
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
            'Dropped pin near ${location.latitude.toStringAsFixed(4)}, '
                '${location.longitude.toStringAsFixed(4)}';
        _isResolvingAddress = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _placeName = 'Lat: ${location.latitude.toStringAsFixed(6)}, '
            'Lng: ${location.longitude.toStringAsFixed(6)}';
        _isResolvingAddress = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not fetch address details ($e).'),
        ),
      );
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

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please take a photo of the waste'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_reportLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please capture your location first'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    
    try {
      // Submit report to Firestore with location
      await _firebaseService.submitGarbageReport(
        imagePath: _selectedImagePath!,
        location: _reportLocation!,
        category: _selectedWasteCategory,
        description: _descriptionController.text.trim().isEmpty 
            ? null 
            : _descriptionController.text.trim(),
      );
      
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report submitted successfully! Truck cleaners can now see the location.'),
          duration: Duration(seconds: 3),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit report: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Garbage'),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              // Photo section
              AnimatedCard(
                child: Card(
                  child: InkWell(
                    onTap: _pickImage,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        color: AppColors.background,
                      ),
                      child: _selectedImagePath == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.camera_alt_outlined,
                                  size: 48,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  'Tap to take photo',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                              child: Image.file(
                                File(_selectedImagePath!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Center(
                                    child: Icon(Icons.error_outline),
                                  );
                                },
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              
              // Location section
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
                            Icon(
                              Icons.location_on,
                              color: _reportLocation != null 
                                  ? AppColors.primaryGreen 
                                  : AppColors.textMuted,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Location',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (_reportLocation != null)
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      color: AppColors.primaryGreen,
                                      size: 20,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        _placeName ??
                                            'Lat: ${_reportLocation!.latitude.toStringAsFixed(6)}, '
                                                'Lng: ${_reportLocation!.longitude.toStringAsFixed(6)}',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_isResolvingAddress) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    children: [
                                      const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Text(
                                        'Fetching address details...',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          )
                        else
                          Text(
                            'Location is required so truck cleaners can find the garbage',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _isGettingLocation ? null : _getCurrentLocation,
                                icon: _isGettingLocation
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.my_location),
                                label: Text(_isGettingLocation 
                                    ? 'Getting location...' 
                                    : _reportLocation != null 
                                        ? 'Update Current Location' 
                                        : 'Use Current Location'),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _openLocationPicker,
                                icon: const Icon(Icons.map),
                                label: Text(
                                  _reportLocation != null ? 'Move Pin on Map' : 'Pick on Map',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              
              // Waste category
              AnimatedCard(
                delay: const Duration(milliseconds: 100),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Waste Category',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: _wasteCategories.map((category) {
                            final isSelected = _selectedWasteCategory == category;
                            return FilterChip(
                              label: Text(category),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() {
                                  _selectedWasteCategory = selected ? category : null;
                                });
                              },
                              selectedColor: AppColors.primaryGreen.withOpacity(0.2),
                              checkmarkColor: AppColors.primaryGreen,
                            );
                          }).toList(),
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
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        hintText: 'Add any additional details about the waste...',
                        border: InputBorder.none,
                      ),
                      maxLines: 4,
                      maxLength: 500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              
              // Submit button
                PrimaryButton(
                  label: 'Submit Report',
                  icon: Icons.send_rounded,
                  isLoading: _isSubmitting,
                  onPressed: _submitReport,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

