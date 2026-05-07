import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/constants/app_theme.dart';

class MainShell extends ConsumerWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final l = L(lang);
    final String location = GoRouterState.of(context).uri.toString();
    final int currentIndex = _calculateSelectedIndex(location);

    final items = [
      _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: l.t('Home', 'முகப்பு')),
      _NavItem(icon: Icons.health_and_safety_outlined, activeIcon: Icons.health_and_safety_rounded, label: l.t('Triage', 'பரிசோதனை')),
      _NavItem(icon: Icons.bloodtype_outlined, activeIcon: Icons.bloodtype_rounded, label: l.t('Blood', 'ரத்தம்')),
      _NavItem(icon: Icons.restaurant_outlined, activeIcon: Icons.restaurant_rounded, label: l.t('Diet', 'உணவு')),
    ];

    return Scaffold(
      backgroundColor: context.bgPrimary,
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.navBarColor,
          border: Border(
            top: BorderSide(color: context.borderSubtle, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(items.length, (i) {
                final isActive = currentIndex == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _onItemTapped(i, context),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isActive ? items[i].activeIcon : items[i].icon,
                            size: isActive ? 22 : 21,
                            color: isActive
                                ? context.accentActive
                                : context.accentInactive,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            items[i].label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                              color: isActive
                                  ? context.accentActive
                                  : context.accentInactive,
                              letterSpacing: isActive ? 0.1 : 0,
                              height: 1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          // Active dot indicator
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: isActive ? 4 : 0,
                            height: isActive ? 4 : 0,
                            decoration: BoxDecoration(
                              color: context.accentActive,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  static int _calculateSelectedIndex(String location) {
    if (location.startsWith('/triage')) return 1;
    if (location.startsWith('/blood')) return 2;
    if (location.startsWith('/nutrition')) return 3;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/triage-chat');
        break;
      case 2:
        context.go('/blood');
        break;
      case 3:
        context.go('/nutrition');
        break;
    }
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({required this.icon, required this.activeIcon, required this.label});
}
