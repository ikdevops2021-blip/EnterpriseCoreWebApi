import 'package:flutter/material.dart';

/// ============================================================================
/// DQMS RESPONSIVE BREAKPOINT UTILITIES
/// Enterprise hybrid layout system for Web First, Desktop, Tablet, and Mobile.
/// ============================================================================
class AppBreakpoints {
  AppBreakpoints._();

  static const double mobileMax = 599.0;
  static const double tabletMin = 600.0;
  static const double tabletMax = 1023.0;
  static const double desktopMin = 1024.0;
  static const double wideDesktopMin = 1440.0;
  static const double ultraWideMin = 1920.0;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tabletMin;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= tabletMin && width <= tabletMax;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopMin;

  static bool isWideDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideDesktopMin;

  static bool isUltraWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= ultraWideMin;
}

/// Helper Responsive Layout Widget
class DqmsResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget desktop;
  final Widget? wideDesktop;

  const DqmsResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    required this.desktop,
    this.wideDesktop,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppBreakpoints.wideDesktopMin && wideDesktop != null) {
          return wideDesktop!;
        } else if (constraints.maxWidth >= AppBreakpoints.desktopMin) {
          return desktop;
        } else if (constraints.maxWidth >= AppBreakpoints.tabletMin) {
          return tablet ?? mobile;
        } else {
          return mobile;
        }
      },
    );
  }
}

/// Responsive BuildContext Extension for Clean Declarative UI Code
extension DqmsResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;
  bool get isMobile => AppBreakpoints.isMobile(this);
  bool get isTablet => AppBreakpoints.isTablet(this);
  bool get isDesktop => AppBreakpoints.isDesktop(this);
  bool get isWideDesktop => AppBreakpoints.isWideDesktop(this);
  bool get isUltraWide => AppBreakpoints.isUltraWide(this);

  /// Select a value dynamically based on screen category
  T responsive<T>({
    required T mobile,
    T? tablet,
    required T desktop,
    T? wideDesktop,
  }) {
    if (isWideDesktop && wideDesktop != null) return wideDesktop;
    if (isDesktop) return desktop;
    if (isTablet && tablet != null) return tablet;
    return mobile;
  }
}

/// Max-width Centered Container to Prevent Form & Content Stretching on Ultrawide Displays
class DqmsAdaptiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry? padding;

  const DqmsAdaptiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 1600.0,
    this.alignment = Alignment.topCenter,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}

/// Responsive Auto-Fitting Grid Builder
class DqmsResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final double runSpacing;
  final int mobileColumns;
  final int tabletColumns;
  final int desktopColumns;
  final int? wideDesktopColumns;

  const DqmsResponsiveGrid({
    super.key,
    required this.children,
    this.spacing = 16.0,
    this.runSpacing = 16.0,
    this.mobileColumns = 1,
    this.tabletColumns = 2,
    this.desktopColumns = 3,
    this.wideDesktopColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int columns;
        if (constraints.maxWidth >= AppBreakpoints.wideDesktopMin && wideDesktopColumns != null) {
          columns = wideDesktopColumns!;
        } else if (constraints.maxWidth >= AppBreakpoints.desktopMin) {
          columns = desktopColumns;
        } else if (constraints.maxWidth >= AppBreakpoints.tabletMin) {
          columns = tabletColumns;
        } else {
          columns = mobileColumns;
        }

        final itemWidth = (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: children.map((child) => SizedBox(width: itemWidth, child: child)).toList(),
        );
      },
    );
  }
}
