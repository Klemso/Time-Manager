import 'package:flutter/material.dart';

/// Wrapper responsive qui adapte le layout selon la taille d'écran
/// Desktop (>900px) : DashboardLayout avec sidebar
/// Mobile (<900px) : MobileLayout avec BottomNavigationBar
class ResponsiveWrapper extends StatelessWidget {
  final Widget desktop;
  final Widget? tablet;
  final Widget mobile;
  
  const ResponsiveWrapper({
    super.key,
    required this.desktop,
    this.tablet,
    required this.mobile,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = MediaQuery.of(context).size.width;
        
        if (width >= 900) {
          return desktop;
        } else if (width >= 600 && tablet != null) {
          return tablet!;
        } else {
          return mobile;
        }
      },
    );
  }

  static bool isDesktop(BuildContext context) => 
      MediaQuery.of(context).size.width >= 900;
      
  static bool isTablet(BuildContext context) => 
      MediaQuery.of(context).size.width >= 600 && 
      MediaQuery.of(context).size.width < 900;
      
  static bool isMobile(BuildContext context) => 
      MediaQuery.of(context).size.width < 600;
}
