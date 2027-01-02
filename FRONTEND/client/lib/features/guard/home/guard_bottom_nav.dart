import 'package:flutter/material.dart';

class GuardBottomNavigationBar extends StatelessWidget {
  final int selectedTab;
  final VoidCallback onHome;
  final VoidCallback onScan;
  final VoidCallback onProfile;
  final bool scanEnabled;

  const GuardBottomNavigationBar({
    super.key,
    required this.selectedTab,
    required this.onHome,
    required this.onScan,
    required this.onProfile,
    this.scanEnabled = true,
  });

  static const Color _primary = Color(0xFF5125D5);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 85,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _item(
                icon: Icons.home_filled,
                title: 'Home',
                selected: selectedTab == 0,
                onTap: onHome,
              ),
              const SizedBox(width: 70),
              _item(
                icon: Icons.person_outline,
                title: 'Profile',
                selected: selectedTab == 2,
                onTap: onProfile,
              ),
            ],
          ),
          Positioned(
            top: -22,
            child: GestureDetector(
              onTap: scanEnabled ? onScan : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 72,
                    width: 72,
                    decoration: BoxDecoration(
                      color: scanEnabled ? _primary : Colors.blueGrey,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 6),
                      boxShadow: [
                        BoxShadow(
                          color: _primary.withValues(alpha: 0.2),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Scan',
                    style: TextStyle(
                      fontSize: 14,
                      color: scanEnabled ? Colors.black54 : Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _item({
    required IconData icon,
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? _primary : Colors.blueGrey;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 29, color: color),
            const SizedBox(height: 3),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            if (selected)
              Container(
                height: 4,
                width: 45,
                decoration: BoxDecoration(
                  color: _primary,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
