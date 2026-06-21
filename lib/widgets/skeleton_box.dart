import 'package:flutter/material.dart';

// ─── Base shimmer box ──────────────────────────────────────────────────────────

/// Widget persegi-panjang (atau lingkaran) dengan animasi shimmer.
/// Gunakan di dalam `AnimatedBuilder` atau langsung sebagai standalone.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
    this.isCircle = false,
  });

  final double width;
  final double height;
  final double borderRadius;
  final bool isCircle;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final color = Color.lerp(
          const Color(0xFF1E2530),
          const Color(0xFF2C3444),
          _anim.value,
        )!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: widget.isCircle
                ? BorderRadius.circular(widget.width / 2)
                : BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

// ─── Home Screen Skeleton ──────────────────────────────────────────────────────

class HomeScreenSkeleton extends StatelessWidget {
  const HomeScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        // Greeting
        const SkeletonBox(width: 210, height: 34, borderRadius: 8),
        const SizedBox(height: 10),
        const SkeletonBox(width: 280, height: 15, borderRadius: 6),
        const SizedBox(height: 22),

        // Balance card
        Center(
          child: Container(
            width: 342,
            height: 190,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2A1F40), Color(0xFF1C2026)],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonBox(width: 100, height: 12, borderRadius: 4),
                  const SizedBox(height: 16),
                  const SkeletonBox(width: 170, height: 40, borderRadius: 8),
                  const Spacer(),
                  const SkeletonBox(width: 130, height: 40, borderRadius: 999),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Active vehicle section title
        const SkeletonBox(width: 140, height: 14, borderRadius: 6),
        const SizedBox(height: 12),

        // Active vehicle card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF181C22),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const SkeletonBox(
                  width: 54, height: 54, borderRadius: 18),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonBox(width: 140, height: 18, borderRadius: 6),
                    SizedBox(height: 10),
                    SkeletonBox(width: 90, height: 30, borderRadius: 8),
                    SizedBox(height: 10),
                    SkeletonBox(width: 200, height: 12, borderRadius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // CTA card
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1C2026),
            borderRadius: BorderRadius.circular(32),
          ),
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: const [
              SkeletonBox(width: 220, height: 20, borderRadius: 8),
              SizedBox(height: 10),
              SkeletonBox(width: 280, height: 13, borderRadius: 5),
              SizedBox(height: 16),
              SkeletonBox(width: double.infinity, height: 38, borderRadius: 999),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── History Screen Skeleton ───────────────────────────────────────────────────

class HistoryScreenSkeleton extends StatelessWidget {
  const HistoryScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab bar skeleton
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: List.generate(3, (i) => Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: i == 0 ? 0 : 4,
                  right: i == 2 ? 0 : 4,
                ),
                child: const SkeletonBox(
                    width: double.infinity, height: 40, borderRadius: 10),
              ),
            )),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: ListView.builder(
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            itemBuilder: (_, __) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF161B22),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const SkeletonBox(
                        width: 42, height: 42, borderRadius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          SkeletonBox(width: 160, height: 14, borderRadius: 5),
                          SizedBox(height: 8),
                          SkeletonBox(width: 120, height: 11, borderRadius: 4),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: const [
                        SkeletonBox(width: 70, height: 13, borderRadius: 4),
                        SizedBox(height: 6),
                        SkeletonBox(width: 48, height: 11, borderRadius: 4),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Slots Screen Skeleton ─────────────────────────────────────────────────────

class SlotsScreenSkeleton extends StatelessWidget {
  const SlotsScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title
        const SkeletonBox(width: 240, height: 24, borderRadius: 8),
        const SizedBox(height: 12),
        const SkeletonBox(width: 200, height: 13, borderRadius: 5),
        const SizedBox(height: 14),

        // Stats row
        Row(
          children: [
            Expanded(
              child: Container(
                height: 64,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF141B2B),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonBox(width: 40, height: 18, borderRadius: 5),
                    SizedBox(height: 6),
                    SkeletonBox(width: 60, height: 11, borderRadius: 4),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 64,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF141B2B),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonBox(width: 40, height: 18, borderRadius: 5),
                    SizedBox(height: 6),
                    SkeletonBox(width: 60, height: 11, borderRadius: 4),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Slot map card
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A2338), Color(0xFF141B2B)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Zone A label
                const SkeletonBox(width: 60, height: 14, borderRadius: 5),
                const SizedBox(height: 10),
                // Slot row A
                _buildSlotRowSkeleton(7),
                const SizedBox(height: 22),
                // Zone B label
                const SkeletonBox(width: 60, height: 14, borderRadius: 5),
                const SizedBox(height: 10),
                // Slot row B
                _buildSlotRowSkeleton(7),
                const Spacer(),
                // Legend
                const SkeletonBox(width: 150, height: 28, borderRadius: 999),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotRowSkeleton(int count) {
    return Row(
      children: List.generate(count, (i) => Expanded(
        child: Container(
          height: 35,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF2C3444),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      )),
    );
  }
}

// ─── Top Up Screen Skeleton ────────────────────────────────────────────────────

class TopUpScreenSkeleton extends StatelessWidget {
  const TopUpScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF161D2F),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            children: [
              const SkeletonBox(width: 150, height: 16, borderRadius: 4),
              const SizedBox(height: 18),
              const SkeletonBox(width: 200, height: 40, borderRadius: 8),
              const SizedBox(height: 10),
              Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      const Color(0xFF00D4FF).withValues(alpha: 0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.35,
                ),
                itemCount: 6,
                itemBuilder: (context, index) {
                  return const SkeletonBox(
                    width: double.infinity,
                    height: double.infinity,
                    borderRadius: 16,
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SkeletonBox(width: double.infinity, height: 60, borderRadius: 18),
      ],
    );
  }
}
