import 'package:flutter/material.dart';

class ParkEasyBottomNav extends StatelessWidget {
  const ParkEasyBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const items = [
      _BottomNavItem(icon: Icons.home_rounded, label: 'Beranda'),
      _BottomNavItem(icon: Icons.history_rounded, label: 'Riwayat'),
      _BottomNavItem(icon: Icons.grid_view_rounded, label: 'Slot'),
      _BottomNavItem(icon: Icons.person, label: 'Profil'),
    ];

    return Container(
      height: 86,
      decoration: BoxDecoration(
        color: const Color(0xFF10141A).withValues(alpha: 0.7),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF31353C).withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00D4FF).withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, -10),
          )
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isActive = index == currentIndex;
          final color = isActive
              ? const Color(0xFF00D4FF)
              : const Color(0xFFDFE2EB).withValues(alpha: 0.5);

          return InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => onTap(index),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 14),
              child: Column(
                children: [
                  Icon(
                    item.icon,
                    color: color,
                    size: 26,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.label.toUpperCase(),
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _BottomNavItem {
  const _BottomNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

