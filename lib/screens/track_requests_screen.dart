import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../services/firebase_service.dart';
import '../widgets/feedback_dialog.dart';

class TrackRequestsScreen extends StatefulWidget {
  const TrackRequestsScreen({super.key});

  static const routeName = '/track-requests';

  @override
  State<TrackRequestsScreen> createState() => _TrackRequestsScreenState();
}

class _TrackRequestsScreenState extends State<TrackRequestsScreen> {
  final _firebaseService = FirebaseService.instance;
  String _selectedFilter = 'all'; // all, pending, in-progress, completed

  StreamSubscription<List<GarbageReport>>? _garbageReportsSubscription;
  StreamSubscription<List<SpecialPickupRequest>>? _pickupRequestsSubscription;

  List<GarbageReport> _garbageReports = [];
  List<SpecialPickupRequest> _pickupRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  void _loadRequests() {
    setState(() => _isLoading = true);

    _garbageReportsSubscription = _firebaseService.getUserGarbageReports().listen(
      (reports) {
        if (mounted) {
          setState(() {
            _garbageReports = reports;
            _isLoading = false;
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => _isLoading = false);
          // Show error to user
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error loading requests: $error'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
    );

    _pickupRequestsSubscription = _firebaseService.getUserSpecialPickupRequests().listen(
      (requests) {
        if (mounted) {
          setState(() {
            _pickupRequests = requests;
            _isLoading = false;
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => _isLoading = false);
          // Show error to user
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error loading requests: $error'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _garbageReportsSubscription?.cancel();
    _pickupRequestsSubscription?.cancel();
    super.dispose();
  }

  List<dynamic> get _allRequests {
    final all = <dynamic>[];
    all.addAll(_garbageReports.map((r) => {'type': 'garbage', 'data': r}));
    all.addAll(_pickupRequests.map((r) => {'type': 'pickup', 'data': r}));
    all.sort((a, b) {
      final aDate = a['data'].createdAt ?? DateTime(0);
      final bDate = b['data'].createdAt ?? DateTime(0);
      return bDate.compareTo(aDate);
    });
    return all;
  }

  List<dynamic> get _filteredRequests {
    if (_selectedFilter == 'all') return _allRequests;
    return _allRequests.where((item) {
      final status = item['data'].status?.toLowerCase() ?? '';
      if (_selectedFilter == 'pending') return status == 'pending';
      if (_selectedFilter == 'in-progress') {
        return status == 'in_progress' || status == 'in-progress' || status == 'scheduled';
      }
      if (_selectedFilter == 'completed') return status == 'completed';
      return true;
    }).toList();
  }

  Future<void> _showFeedbackDialog(dynamic requestItem) async {
    final request = requestItem['data'];
    final requestType = requestItem['type'] == 'garbage' ? 'garbage_report' : 'special_pickup';
    final requestId = request.id;

    await showDialog(
      context: context,
      builder: (context) => FeedbackDialog(
        initialRating: request.rating,
        initialComment: request.feedbackComment,
        onSubmit: (rating, comment) async {
          await _firebaseService.submitFeedback(
            requestId: requestId,
            requestType: requestType,
            rating: rating,
            comment: comment,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Requests'),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter chips
            Container(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    _buildFilterChip('all', 'All'),
                    const SizedBox(width: AppSpacing.sm),
                    _buildFilterChip('pending', 'Pending'),
                    const SizedBox(width: AppSpacing.sm),
                    _buildFilterChip('in-progress', 'In Progress'),
                    const SizedBox(width: AppSpacing.sm),
                    _buildFilterChip('completed', 'Completed'),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            // Requests list
            Expanded(
              child: _buildRequestsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      selected: isSelected,
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      selectedColor: AppColors.primaryGreen.withOpacity(0.2),
      checkmarkColor: AppColors.primaryGreen,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primaryGreen : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildRequestsList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    final filtered = _filteredRequests;

    if (filtered.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 80,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'No requests found',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Text(
                  'Your garbage reports and special pickup requests will appear here.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final item = filtered[index];
        final request = item['data'];
        final isGarbage = item['type'] == 'garbage';
        
        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          child: InkWell(
            onTap: () {
              // Show details or feedback if completed
              if (request.status == 'completed' && !request.hasFeedback) {
                _showFeedbackDialog(item);
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isGarbage ? Icons.delete_sweep : Icons.cleaning_services,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          isGarbage
                              ? 'Garbage Report'
                              : 'Special Pickup: ${request.pickupType}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      _buildStatusChip(request.status ?? 'pending'),
                    ],
                  ),
                  if (isGarbage && request.category != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Chip(
                      label: Text(request.category!),
                      backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
                      labelStyle: TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    isGarbage
                        ? (request.description ?? 'No description')
                        : request.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (request.createdAt != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Submitted: ${_formatDate(request.createdAt!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                    ),
                  ],
                  if (request.status == 'completed') ...[
                    const SizedBox(height: AppSpacing.md),
                    if (request.hasFeedback)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: AppColors.success,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: List.generate(
                                      5,
                                      (i) => Icon(
                                        Icons.star,
                                        size: 16,
                                        color: i < (request.rating ?? 0)
                                            ? AppColors.accentYellow
                                            : AppColors.textMuted,
                                        fill: i < (request.rating ?? 0) ? 1.0 : 0.0,
                                      ),
                                    ),
                                  ),
                                  if (request.feedbackComment != null) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      request.feedbackComment!,
                                      style: Theme.of(context).textTheme.bodySmall,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _showFeedbackDialog(item),
                          icon: const Icon(Icons.rate_review),
                          label: const Text('Add Feedback'),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    IconData icon;
    
    switch (status.toLowerCase()) {
      case 'pending':
        color = AppColors.warning;
        icon = Icons.pending;
        break;
      case 'in_progress':
      case 'in-progress':
      case 'scheduled':
        color = AppColors.primaryBlue;
        icon = Icons.autorenew;
        break;
      case 'completed':
        color = AppColors.success;
        icon = Icons.check_circle;
        break;
      case 'cancelled':
        color = AppColors.error;
        icon = Icons.cancel;
        break;
      default:
        color = AppColors.textMuted;
        icon = Icons.help_outline;
    }

    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: color.withOpacity(0.1),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} minutes ago';
      }
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
