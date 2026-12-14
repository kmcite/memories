import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/utils/theme.dart';

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: GlassContainer.card(
          useOwnLayer: true,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (action != null) ...[const SizedBox(height: 24), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class AppSearchBar extends StatefulWidget {
  const AppSearchBar({
    super.key,
    required this.hintText,
    required this.onChanged,
    required this.text,
    this.onClear,
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final String text;
  final VoidCallback? onClear;

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.text);
  }

  @override
  void didUpdateWidget(covariant AppSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text && _controller.text != widget.text) {
      _controller.value = TextEditingValue(
        text: widget.text,
        selection: TextSelection.collapsed(offset: widget.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    widget.onChanged(value);
    if (value.isEmpty) {
      widget.onClear?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassSearchBar(
      controller: _controller,
      placeholder: widget.hintText,
      onChanged: _handleChanged,
      useOwnLayer: true,
    );
  }
}

/// Auth / onboarding hero panel with glass surface.
class AppPanel extends StatelessWidget {
  const AppPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(28),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return GlassContainer.card(
      useOwnLayer: true,
      padding: padding,
      child: child,
    );
  }
}

/// Standard tappable surface: glass card with press feedback.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.elevated = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  /// Kept for API compatibility — glass surfaces manage their own elevation.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: child,
    );

    if (onTap == null) {
      return GlassContainer.card(
        useOwnLayer: true,
        padding: EdgeInsets.zero,
        child: content,
      );
    }

    return GlassButton.custom(
      onTap: onTap!,
      useOwnLayer: true,
      shape: const LiquidRoundedRectangle(borderRadius: 16),
      child: content,
    );
  }
}

/// List row tile using shared card chrome.
class AppListTileCard extends StatelessWidget {
  const AppListTileCard({
    super.key,
    required this.child,
    this.onTap,
    this.margin = const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: child,
      ),
    );
  }
}

class AppTagChip extends StatelessWidget {
  const AppTagChip({super.key, required this.label, this.icon = Icons.tag_rounded});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;

    return GlassContainer(
      useOwnLayer: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      shape: const LiquidRoundedRectangle(borderRadius: 100),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: scheme.onSecondaryContainer),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: scheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class AppThumbnailFrame extends StatelessWidget {
  const AppThumbnailFrame({
    super.key,
    required this.child,
    this.size = 52,
  });

  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      useOwnLayer: true,
      width: size,
      height: size,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: const LiquidRoundedRectangle(borderRadius: AppTheme.radiusSm),
      child: child,
    );
  }
}

/// Small circular control on top of photos (delete, close).
class AppOverlayIconButton extends StatelessWidget {
  const AppOverlayIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 30,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      icon: Icon(icon),
      onPressed: onPressed,
      size: size,
      iconSize: size * 0.55,
      semanticLabel: tooltip,
      useOwnLayer: true,
    );
  }
}

/// Bottom gradient caption for media grid tiles.
class AppMediaCaptionBar extends StatelessWidget {
  const AppMediaCaptionBar({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            scheme.scrim.withValues(alpha: 0.72),
            scheme.scrim.withValues(alpha: 0),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: scheme.surface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Rounded media grid cell with hover highlight.
class AppMediaTileFrame extends StatefulWidget {
  const AppMediaTileFrame({super.key, required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<AppMediaTileFrame> createState() => _AppMediaTileFrameState();
}

class _AppMediaTileFrameState extends State<AppMediaTileFrame> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            border: Border.all(
              color: _hovered
                  ? scheme.primary.withValues(alpha: 0.4)
                  : scheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Glass text field with [initialValue] semantics matching [TextFormField].
///
/// Owns its [TextEditingController] so callers can keep using signal-backed
/// `initialValue` / `onChanged` pairs without managing controllers.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.initialValue,
    this.onChanged,
    this.placeholder,
    this.prefixIcon,
    this.maxLines = 1,
    this.textStyle,
  });

  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final String? placeholder;
  final Widget? prefixIcon;
  final int maxLines;
  final TextStyle? textStyle;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassTextField(
      controller: _controller,
      placeholder: widget.placeholder,
      prefixIcon: widget.prefixIcon,
      maxLines: widget.maxLines,
      onChanged: widget.onChanged,
      textStyle: widget.textStyle,
      useOwnLayer: true,
    );
  }
}
