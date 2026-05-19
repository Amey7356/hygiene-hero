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

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _reportNonCollection(dynamic request, bool isGarbage) async {
    try {
      await _firebaseService.reportNonCollection(
        request.id,
        isGarbage ? 'garbage' : 'pickup',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reported to municipal admin. We will look into it immediately.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to report: $e')),
        );
      }
    }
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
    return StreamBuilder<List<GarbageReport>>(
      stream: _firebaseService.getUserGarbageReports(),
      builder: (context, garbageSnapshot) {
        return StreamBuilder<List<SpecialPickupRequest>>(
          stream: _firebaseService.getUserSpecialPickupRequests(),
          builder: (context, pickupSnapshot) {
            if (garbageSnapshot.connectionState == ConnectionState.waiting ||
                pickupSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final garbageReports = garbageSnapshot.data ?? [];
            final pickupRequests = pickupSnapshot.data ?? [];

            final all = <dynamic>[];
            all.addAll(garbageReports.map((r) => {'type': 'garbage', 'data': r}));
            all.addAll(pickupRequests.map((r) => {'type': 'pickup', 'data': r}));
            all.sort((a, b) {
              final aDate = a['data'].createdAt ?? DateTime(0);
              final bDate = b['data'].createdAt ?? DateTime(0);
              return bDate.compareTo(aDate);
            });

            var filtered = all;
            if (_selectedFilter != 'all') {
              filtered = all.where((item) {
                final status = item['data'].status?.toLowerCase() ?? '';
                if (_selectedFilter == 'pending') return status == 'pending';
                if (_selectedFilter == 'in-progress') {
                  return status == 'in_progress' || status == 'in-progress' || status == 'scheduled';
                }
                if (_selectedFilter == 'completed') return status == 'completed' || status == 'resolved';
                return true;
              }).toList();
            }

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
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const Text(
                        'Your reports will appear here.',
                        textAlign: TextAlign.center,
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
                              labelStyle: const TextStyle(color: AppColors.primaryGreen, fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            isGarbage ? (request.description ?? 'No description') : request.description,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                          ),
                          if (request.createdAt != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Submitted: ${_formatDate(request.createdAt!)}',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                                ),
                                if ((request.status == 'pending' || request.status == 'in_progress') &&
                                    DateTime.now().difference(request.createdAt!).inHours >= 24)
                                  TextButton(
                                    onPressed: () => _reportNonCollection(request, isGarbage),
                                    child: const Text('Still not collected?', style: TextStyle(fontSize: 12, color: Colors.red)),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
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
