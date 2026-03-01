// lib/utils/animations/page_animations.dart
import 'package:flutter/material.dart';

/// ✅ Reusable animation configurations for PixelPost app
class PageAnimations {
  // ✅ Singleton instance (for non-static methods if needed)
  static final PageAnimations _instance = PageAnimations._internal();
  factory PageAnimations() => _instance;
  static PageAnimations get instance => _instance;

  PageAnimations._internal();

  // 🎨 Animation Constants - ✅ PUBLIC STATIC
  static const Duration shortDuration = Duration(milliseconds: 200);
  static const Duration mediumDuration = Duration(milliseconds: 300);
  static const Duration longDuration = Duration(milliseconds: 400);

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve elasticCurve = Curves.elasticOut;
  static const Curve bounceCurve = Curves.bounceOut;

  // ─────────────────────────────────────────────────────────────
  // 🚪 PAGE TRANSITIONS - ✅ NOW STATIC
  // ─────────────────────────────────────────────────────────────

  /// ✅ Slide + Fade page transition - ✅ STATIC
  static PageRouteBuilder<T> createSlideFadeRoute<T>(
    Widget page, {
    Duration? duration,
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 0.1);
        const end = Offset.zero;

        final tween = Tween(
          begin: begin,
          end: end,
        ).chain(CurveTween(curve: standardCurve));
        final offsetAnimation = animation.drive(tween);

        return SlideTransition(
          position: offsetAnimation,
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      transitionDuration: duration ?? longDuration,
    );
  }

  /// ✅ Fade-only page transition - ✅ STATIC
  static PageRouteBuilder<T> createFadeRoute<T>(
    Widget page, {
    Duration? duration,
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: duration ?? mediumDuration,
    );
  }

  /// ✅ Scale + Fade page transition - ✅ STATIC
  static PageRouteBuilder<T> createScaleFadeRoute<T>(
    Widget page, {
    Duration? duration,
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: Tween<double>(
            begin: 0.95,
            end: 1.0,
          ).animate(CurvedAnimation(parent: animation, curve: standardCurve)),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      transitionDuration: duration ?? mediumDuration,
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 📋 LIST ITEM ANIMATIONS - ✅ NOW STATIC
  // ─────────────────────────────────────────────────────────────

  /// ✅ Animate list item with slide + fade + size - ✅ STATIC
  /// ✅ Animate list item - ✅ FIXED: Named parameters
  static Widget animateListItem({
    required Animation<double> animation, // ✅ Now named required
    required Widget child, // ✅ Now named required
    Offset beginOffset = const Offset(0.3, 0),
    Curve curve = standardCurve,
    bool enableSizeTransition = true,
  }) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: beginOffset,
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: curve)),
      child: FadeTransition(
        opacity: animation,
        child: enableSizeTransition
            ? SizeTransition(sizeFactor: animation, child: child)
            : child,
      ),
    );
  }

  /// ✅ Staggered animation for grid items - ✅ FIXED: Named parameters
  static Widget animateGridItem({
    required Widget child, // ✅ Now named required
    required int index, // ✅ Now named required
    Duration baseDuration = mediumDuration,
    Duration staggerDelay = const Duration(milliseconds: 100),
    Curve curve = standardCurve,
  }) {
    return TweenAnimationBuilder<double>(
      duration: baseDuration + (staggerDelay * index),
      tween: Tween(begin: 0.0, end: 1.0),
      curve: curve,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(opacity: value, child: child),
        );
      },
      child: child,
    );
  }

  /// ✅ AnimatedList item builder wrapper - ✅ STATIC
  static Widget buildAnimatedListItem({
    required Animation<double> animation,
    required Widget child,
    required int index,
    Duration? staggerDelay,
  }) {
    final delay = staggerDelay ?? const Duration(milliseconds: 50);
    final delayedAnimation = CurvedAnimation(
      parent: animation,
      curve: Interval((index * 0.1).clamp(0.0, 0.9), 1.0, curve: standardCurve),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.2, 0),
        end: Offset.zero,
      ).animate(delayedAnimation),
      child: FadeTransition(
        opacity: delayedAnimation,
        child: SizeTransition(sizeFactor: delayedAnimation, child: child),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 🖼️ HERO ANIMATIONS - ✅ STATIC
  // ─────────────────────────────────────────────────────────────

  /// ✅ Create Hero tag for article cover images - ✅ STATIC
  static String createArticleHeroTag(String articleId) =>
      'article_cover_$articleId';

  /// ✅ Hero configuration - ✅ STATIC (simplified)
  static Hero createArticleHero({
    required String articleId,
    required Widget child,
  }) {
    return Hero(tag: createArticleHeroTag(articleId), child: child);
  }

  // ─────────────────────────────────────────────────────────────
  // ⏳ LOADING ANIMATIONS - ✅ STATIC
  // ─────────────────────────────────────────────────────────────

  /// ✅ Animated loading spinner - ✅ STATIC
  static Widget createLoadingSpinner({
    Color? color,
    double strokeWidth = 3.0,
    Duration duration = longDuration,
  }) {
    return TweenAnimationBuilder<double>(
      duration: duration,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return CircularProgressIndicator(
          value: null,
          strokeWidth: strokeWidth,
          valueColor: AlwaysStoppedAnimation<Color>(
            (color ?? Colors.blue).withOpacity(0.5 + (0.5 * value)),
          ),
        );
      },
    );
  }

  /// ✅ Animated loading text - ✅ STATIC
  static Widget createLoadingText({
    required String text,
    TextStyle? style,
    Duration duration = mediumDuration,
  }) {
    return AnimatedDefaultTextStyle(
      duration: duration,
      style:
          style ??
          TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
      child: Text(text),
    );
  }

  /// ✅ Complete loading state - ✅ STATIC (requires context)
  static Widget createLoadingState({
    required BuildContext context,
    required String message,
    double topSpacing = 0.3,
    Color? spinnerColor,
    TextStyle? textStyle,
  }) {
    final height = MediaQuery.sizeOf(context).height;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: height * topSpacing),
          createLoadingSpinner(color: spinnerColor),
          const SizedBox(height: 16),
          createLoadingText(text: message, style: textStyle),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 💬 DIALOG ANIMATIONS - ✅ STATIC
  // ─────────────────────────────────────────────────────────────

  /// ✅ Animated confirmation dialog - ✅ STATIC
  static Future<T?> showAnimatedDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    Duration enterDuration = mediumDuration,
    Duration exitDuration = shortDuration,
    Curve enterCurve = elasticCurve,
    Curve exitCurve = standardCurve,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (ctx) => AnimatedScale(
        scale: 1.0,
        duration: enterDuration,
        curve: enterCurve,
        child: AnimatedOpacity(
          opacity: 1.0,
          duration: enterDuration,
          child: builder(ctx),
        ),
      ),
    );
  }

  /// ✅ Animated unsave confirmation dialog - ✅ STATIC
  static Future<bool> showUnsaveConfirmation({
    required BuildContext context,
    String title = 'Remove from saved?',
    String content = 'This will unsave the article.',
    String cancelText = 'Cancel',
    String confirmText = 'Remove',
    Color confirmColor = Colors.red,
  }) async {
    return await showAnimatedDialog<bool>(
          context: context,
          builder: (ctx) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    duration: longDuration,
                    tween: Tween(begin: 0.0, end: 1.0),
                    curve: elasticCurve,
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: confirmColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.bookmark_remove,
                            color: confirmColor,
                            size: 32,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    content,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(cancelText),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: confirmColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(confirmText),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ) ??
        false;
  }

  // ─────────────────────────────────────────────────────────────
  // ✨ UTILITY ANIMATIONS - ✅ STATIC
  // ─────────────────────────────────────────────────────────────

  /// ✅ Animated container wrapper - ✅ STATIC
  static Widget animateContainer({
    required Widget child,
    Duration duration = shortDuration,
    Curve curve = standardCurve,
    Color? color,
    double? elevation,
    BorderRadius? borderRadius,
    BoxBorder? border,
    List<BoxShadow>? boxShadow,
  }) {
    return AnimatedContainer(
      duration: duration,
      curve: curve,
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
        border: border,
        boxShadow: boxShadow,
      ),
      child: child,
    );
  }

  /// ✅ Animated opacity wrapper - ✅ STATIC
  static Widget animateOpacity({
    required Widget child,
    required bool visible,
    Duration duration = mediumDuration,
    Curve curve = standardCurve,
  }) {
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: duration,
      curve: curve,
      child: visible ? child : const SizedBox.shrink(),
    );
  }

  /// ✅ Animated scale wrapper - ✅ STATIC
  static Widget animateScale({
    required Widget child,
    required bool active,
    double scale = 1.05,
    Duration duration = shortDuration,
    Curve curve = standardCurve,
  }) {
    return AnimatedScale(
      scale: active ? scale : 1.0,
      duration: duration,
      curve: curve,
      child: child,
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 🎨 PRESET STYLES - ✅ STATIC GETTERS
  // ─────────────────────────────────────────────────────────────

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.05),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static BorderRadius get cardBorderRadius => BorderRadius.circular(12);
  static Curve get entranceCurve => standardCurve;
  static Duration get microDuration => shortDuration;
}
