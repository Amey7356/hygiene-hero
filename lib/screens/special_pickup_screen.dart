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
import 'location_picker_screen.dart';
import 'login_screen.dart';

// TODO: Ensure the user’s image/GIF files exist at the referenced paths in assets/images/... before shipping.

class SpecialPickupScreen extends StatefulWidget {
  const SpecialPickupScreen({super.key});

  static const routeName = '/special-pickup';

  @override
  State<SpecialPickupScreen> createState() => _SpecialPickupScreenState();
}

class _SpecialPickupScreenState extends State<SpecialPickupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  final _locationService = const LocationService();
  final _firebaseService = FirebaseService.instance;
  
  String? _selectedImagePath;
  String? _selectedPickupType;
  bool _isSubmitting = false;
  LatLng? _requestLocation;
  String? _placeName;
  bool _isGettingLocation = false;
  bool _isResolvingAddress = false;

  final List<Map<String, dynamic>> _pickupTypes = [
    {'type': 'Event Waste', 'icon': Icons.event, 'description': 'Large gatherings, festivals'},
    {'type': 'Dead Animals', 'icon': Icons.pets, 'description': 'Animal carcass removal'},
    {'type': 'Bulk Waste', 'icon': Icons.inventory_2, 'description': 'Furniture, appliances'},
    {'type': 'Hazardous Items', 'icon': Icons.warning, 'description': 'Chemicals, batteries'},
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
            content: Text('Location permission is required to submit pickup request'),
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
        _requestLocation = latLng;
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
          initialLocation: _requestLocation,
        ),
      ),
    );

    if (selected == null) return;
    if (!mounted) return;

    setState(() {
      _requestLocation = selected;
      _placeName = null;
    });
    await _resolvePlaceName(selected);
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;
    if (FirebaseService.instance.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to submit a special pickup request'),
          duration: Duration(seconds: 3),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pushNamed(LoginScreen.routeName);
      return;
    }
    if (_selectedPickupType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a pickup type'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_requestLocation == null) {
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
      // Submit special pickup request to Firestore
      await _firebaseService.submitSpecialPickupRequest(
        pickupType: _selectedPickupType!,
        location: _requestLocation!,
        description: _descriptionController.text.trim(),
        imagePath: _selectedImagePath,
      );
      
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      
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
                  color: AppColors.accentBlue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.cleaning_services_rounded, color: AppColors.accentBlue, size: 64),
              ),
              const SizedBox(height: 24),
              const Text(
                'Request Received!',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: -0.5),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your special pickup request has been logged. We will schedule a truck for your location shortly.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Understood'),
                ),
              ),
            ],
          ),
        ),
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit request: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Special Pickup Request'),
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
              // Pickup type selection
              AnimatedCard(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pickup Type',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        ..._pickupTypes.map((pickup) {
                          final isSelected = _selectedPickupType == pickup['type'];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.md),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedPickupType = pickup['type'] as String;
                                });
                              },
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primaryGreen
                                        : AppColors.borderLight,
                                    width: isSelected ? 2 : 1.5,
                                  ),
                                  color: isSelected
                                      ? AppColors.primaryGreen.withOpacity(0.1)
                                      : Colors.transparent,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      pickup['icon'] as IconData,
                                      color: isSelected
                                          ? AppColors.primaryGreen
                                          : AppColors.textMuted,
                                      size: 32,
                                    ),
                                    const SizedBox(width: AppSpacing.lg),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                        Text(
                                          pickup['type'] as String,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                                color: isSelected
                                                    ? AppColors.primaryGreen
                                                    : AppColors.textPrimary,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          pickup['description'] as String,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        ],
                                      ),
                                    ),
                                    if (isSelected)
                                      Icon(
                                        Icons.check_circle,
                                        color: AppColors.primaryGreen,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ],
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
                              color: _requestLocation != null 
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
                        if (_requestLocation != null)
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
                                            'Lat: ${_requestLocation!.latitude.toStringAsFixed(6)}, '
                                                'Lng: ${_requestLocation!.longitude.toStringAsFixed(6)}',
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
                            'Location is required for pickup scheduling',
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
                                    : _requestLocation != null 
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
                                  _requestLocation != null ? 'Move Pin on Map' : 'Pick on Map',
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
              
              // Optional photo
              AnimatedCard(
                delay: const Duration(milliseconds: 100),
                child: Card(
                  child: InkWell(
                    onTap: _pickImage,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      height: 150,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        color: AppColors.background,
                      ),
                      child: _selectedImagePath == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 40,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Add photo (optional)',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
              
              // Description
              AnimatedCard(
                delay: const Duration(milliseconds: 200),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Additional Details',
                        hintText: 'Describe the pickup request...',
                        border: InputBorder.none,
                      ),
                      maxLines: 4,
                      maxLength: 500,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please provide details about your pickup request';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              
              // Submit button - full width, responsive
              SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  label: 'Submit Request',
                  icon: Icons.send_rounded,
                  isLoading: _isSubmitting,
                  onPressed: _submitRequest,
                ),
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

