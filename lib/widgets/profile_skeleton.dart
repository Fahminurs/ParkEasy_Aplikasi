import 'package:flutter/material.dart';

/// Shimmer/skeleton loading widget for the Profile screen.
/// Displayed while profile data is being fetched from Supabase.
class ProfileSkeleton extends StatefulWidget {
  const ProfileSkeleton({super.key});

  @override
  State<ProfileSkeleton> createState() => _ProfileSkeletonState();
}

class _ProfileSkeletonState extends State<ProfileSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shimmerAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _shimmerAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmerAnim,
      builder: (context, _) {
        return Column(
          children: [
            const SizedBox(height: 54),
            _buildHeroSkeleton(),
            const SizedBox(height: 18),
            _buildStatsCardSkeleton(),
            const SizedBox(height: 18),
            _buildMenuSkeleton(),
          ],
        );
      },
    );
  }

  // ---------- Hero (avatar + name + email + phone) ----------

  Widget _buildHeroSkeleton() {
    return Column(
      children: [
        // Avatar circle
        _shimmerBox(
          width: 128,
          height: 128,
          borderRadius: 64,
        ),
        const SizedBox(height: 14),
        // Name
        _shimmerBox(width: 160, height: 20, borderRadius: 8),
        const SizedBox(height: 10),
        // Email
        _shimmerBox(width: 200, height: 14, borderRadius: 6),
        const SizedBox(height: 10),
        // Phone badge
        _shimmerBox(width: 120, height: 28, borderRadius: 999),
      ],
    );
  }

  // ---------- Stats card ----------

  Widget _buildStatsCardSkeleton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C2026).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF3C494E).withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          // Icon box
          _shimmerBox(width: 54, height: 54, borderRadius: 14),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _shimmerBox(width: 110, height: 18, borderRadius: 6),
                const SizedBox(height: 8),
                _shimmerBox(width: 80, height: 12, borderRadius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Menu list ----------

  Widget _buildMenuSkeleton() {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF181C22),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              _buildMenuItemSkeleton(),
              Divider(
                color: const Color(0xFF3C494E).withValues(alpha: 0.25),
                height: 1,
              ),
              _buildMenuItemSkeleton(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF181C22),
            borderRadius: BorderRadius.circular(20),
          ),
          child: _buildMenuItemSkeleton(),
        ),
      ],
    );
  }

  Widget _buildMenuItemSkeleton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: Row(
        children: [
          _shimmerBox(width: 22, height: 22, borderRadius: 6),
          const SizedBox(width: 14),
          _shimmerBox(width: 120, height: 16, borderRadius: 6),
          const Spacer(),
          _shimmerBox(width: 20, height: 20, borderRadius: 6),
        ],
      ),
    );
  }

  // ---------- Base shimmer box ----------

  Widget _shimmerBox({
    required double width,
    required double height,
    required double borderRadius,
  }) {
    // interpolate between two muted dark colors to create subtle shimmer
    final Color baseColor = Color.lerp(
      const Color(0xFF23282F),
      const Color(0xFF2E3540),
      _shimmerAnim.value,
    )!;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}
