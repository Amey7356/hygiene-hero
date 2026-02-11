import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';

import '../config/app_colors.dart';
import '../config/app_sizes.dart';
import '../config/dimens.dart';

// TODO: Ensure the referenced Lottie/video assets exist under assets/animations/ and assets/videos/.

/// Animated hero widget that displays Lottie animation or video fallback.
/// 
/// Features:
/// - Lottie animation support (primary)
/// - Video fallback (if Lottie not available)
/// - Loading placeholder with shimmer effect
/// - Accessibility support
/// - Responsive aspect ratio
/// - Memory-aware fallback for low-end devices
class AnimatedHero extends StatefulWidget {
  const AnimatedHero({
    super.key,
    this.height,
    this.width,
  });

  final double? height;
  final double? width;

  @override
  State<AnimatedHero> createState() => _AnimatedHeroState();
}

class _AnimatedHeroState extends State<AnimatedHero> {
  bool _isLoading = true;
  bool _hasError = false;
  bool _useLottie = true;
  bool _useVideo = false;
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _isVideoPlaying = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
  }

  Future<void> _initializeAnimation() async {
    // Check device memory (simplified check)
    // TODO(performance): Implement actual device memory check if needed
    final shouldUseHeavyAnimation = true; // Default to true

    if (!shouldUseHeavyAnimation) {
      // Low memory device - skip to static fallback
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _useLottie = false;
          _useVideo = false;
        });
      }
      return;
    }

    // Try Lottie first
    try {
      // Check if Lottie file exists (will fail if placeholder)
      await Future.delayed(const Duration(milliseconds: 100));
      // Lottie will be loaded in build method, errorBuilder will catch failures
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Lottie initialization check failed: $e');
      // Will fall back to video or icon
    }
  }

  Future<void> _initializeVideo() async {
    if (_videoController != null) return;

    try {
      // TODO(assets): Replace with actual video file path
      // Video path: assets/videos/recycle_loop.mp4
      _videoController = VideoPlayerController.asset('assets/videos/recycle_loop.mp4');
      await _videoController!.initialize();
      
      if (mounted) {
        setState(() {
          _isVideoInitialized = true;
          _isLoading = false;
        });
        _videoController!.setLooping(true);
        _videoController!.setVolume(0); // Mute by default
        _videoController!.play();
        setState(() => _isVideoPlaying = true);
      }
    } catch (e) {
      debugPrint('Video initialization failed: $e');
      debugPrint('TODO: Add actual video file to assets/videos/recycle_loop.mp4');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _useVideo = false;
        });
      }
    }
  }

  void _toggleVideoPlayback() {
    if (_videoController == null || !_isVideoInitialized) return;
    
    setState(() {
      if (_isVideoPlaying) {
        _videoController!.pause();
        _isVideoPlaying = false;
      } else {
        _videoController!.play();
        _isVideoPlaying = true;
      }
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height ?? AppDimens.heroHeight(context);
    final width = widget.width ?? MediaQuery.of(context).size.width;

    return Semantics(
      label: 'Recycling and environment protection animation',
      child: AspectRatio(
        aspectRatio: 16 / 9, // Standard video/animation aspect ratio
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryGreen.withOpacity(0.1),
                AppColors.primaryBlue.withOpacity(0.1),
              ],
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: _buildContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return _buildLoadingPlaceholder();
    }

    if (_useLottie && !_hasError) {
      return _buildLottieAnimation();
    }

    if (_useVideo && _isVideoInitialized) {
      return _buildVideoPlayer();
    }

    // Final fallback: animated icon
    return _buildIconFallback();
  }

  Widget _buildLoadingPlaceholder() {
    return Container(
      color: AppColors.background,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Loading animation...',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLottieAnimation() {
    // Try to load Lottie animation
    // TODO(assets): Replace placeholder with actual Lottie JSON file
    // Source: LottieFiles (https://lottiefiles.com) - search "recycling", "environment"
    // License: Ensure commercial use license
    // File: assets/animations/recycle_hero.json
    return Lottie.asset(
      'assets/animations/recycle_hero.json',
      fit: BoxFit.contain,
      repeat: true,
      onLoaded: (composition) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _hasError = false;
          });
        }
      },
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Lottie animation not available: $error');
        debugPrint('TODO: Add actual Lottie JSON file to assets/animations/recycle_hero.json');
        if (mounted) {
          setState(() {
            _hasError = true;
            _useLottie = false;
          });
          // Try video fallback
          _useVideo = true;
          _initializeVideo();
        }
        return _buildIconFallback();
      },
    );
  }

  Widget _buildVideoPlayer() {
    if (_videoController == null || !_isVideoInitialized) {
      return _buildIconFallback();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        AspectRatio(
          aspectRatio: _videoController!.value.aspectRatio,
          child: VideoPlayer(_videoController!),
        ),
        // Play/pause overlay button
        Positioned(
          bottom: AppSpacing.md,
          right: AppSpacing.md,
          child: Material(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: InkWell(
              onTap: _toggleVideoPlayback,
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Icon(
                  _isVideoPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIconFallback() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(seconds: 2),
            curve: Curves.easeInOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.8 + (value * 0.2),
                child: Transform.rotate(
                  angle: value * 0.1,
                  child: Icon(
                    Icons.recycling_rounded,
                    size: 120,
                    color: AppColors.primaryGreen.withOpacity(0.6),
                  ),
                ),
              );
            },
            onEnd: () {
              // Restart animation
              if (mounted) {
                setState(() {});
              }
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              'TODO: Add Lottie animation or video file',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
