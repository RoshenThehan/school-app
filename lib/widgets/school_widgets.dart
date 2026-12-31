import 'package:material_ui/material_ui.dart';

import '../theme/school_theme.dart';

/// Shared, reusable building blocks for every Bandagiriya National School
/// screen. Components read colours from the active [ThemeData] so light and
/// dark mode stay consistent without per-screen branching.

// ---------------------------------------------------------------------------
// Brand
// ---------------------------------------------------------------------------

/// Circular navy/gold school crest used in the app bar, splash and dialogs.
class SchoolCrest extends StatelessWidget {
  const SchoolCrest({super.key, this.size = 40, this.glow = false});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SchoolColors.heroGradient,
        border: Border.all(
          color: isDark ? SchoolColors.gold : SchoolColors.gold,
          width: size >= 60 ? 2 : 1.4,
        ),
        boxShadow: glow
            ? [BoxShadow(color: SchoolColors.gold.withValues(alpha: 0.35), blurRadius: 28)]
            : null,
      ),
      child: Icon(Icons.school_rounded, size: size * 0.55, color: SchoolColors.goldLight),
    );
  }
}

/// Gold pill used for tags such as "AI ASSISTANT" or "ADMIN".
class SchoolTag extends StatelessWidget {
  const SchoolTag(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? SchoolColors.gold;
    final onTint = color == null
        ? (Theme.of(context).brightness == Brightness.dark
            ? SchoolColors.navyDeep
            : SchoolColors.navyDeep)
        : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tint.withValues(alpha: 0.55)),
      ),
      child: Text(
        label.toUpperCase(),
        style: SchoolText.overline.copyWith(color: onTint == Colors.white ? tint : onTint, fontSize: 9.5),
      ),
    );
  }
}

/// Section heading with the gold accent bar.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.secondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              gradient: SchoolColors.goldGradient,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: SchoolText.overline.copyWith(color: accent, fontSize: 11.5),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

/// Rounded card with a hairline border and optional tap behaviour.
class SchoolCard extends StatelessWidget {
  const SchoolCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(SchoolSpace.card),
    this.color,
    this.border,
    this.radius = SchoolSpace.radius,
    this.margin = EdgeInsets.zero,
    this.shadow = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? border;
  final double radius;
  final EdgeInsetsGeometry margin;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: border ?? theme.dividerColor),
    );
    final content = Padding(padding: padding, child: child);
    return Padding(
      padding: margin,
      child: Material(
        color: color ?? theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: shadow && !isDark ? 3 : 0,
        shadowColor: SchoolColors.navy.withValues(alpha: 0.12),
        shape: shape,
        child: onTap == null
            ? content
            : InkWell(
                customBorder: shape,
                onTap: onTap,
                child: content,
              ),
      ),
    );
  }
}

/// Dashboard tile: icon tile + title + subtitle (+ optional tag).
class ServiceTile extends StatelessWidget {
  const ServiceTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.tag,
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? tag;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = highlight
        ? theme.colorScheme.secondary
        : (isDark ? const Color(0xFF7FB3FF) : SchoolColors.navy);
    final iconTint = highlight ? SchoolColors.navyDeep : Colors.white;

    return SchoolCard(
      onTap: onTap,
      shadow: !isDark,
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: highlight ? SchoolColors.goldGradient : SchoolColors.heroGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Icon(icon, size: 23, color: iconTint),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SchoolText.title.copyWith(fontSize: 15.5)),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SchoolText.bodySmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (tag != null) ...[
            const SizedBox(width: 8),
            SchoolTag(tag!),
          ],
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

/// Statistic card used on dashboards (students count, average, etc.).
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = tint ?? theme.colorScheme.secondary;
    return SchoolCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 10),
          Text(value, style: SchoolText.headline.copyWith(fontSize: 20)),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Status & feedback
// ---------------------------------------------------------------------------

/// Small status pill (Active / Inactive / Published / Absent …).
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final lower = label.toLowerCase();
    final Color resolved = color ??
        (lower.contains('inactive') || lower.contains('unpublished') || lower.contains('absent')
            ? SchoolColors.danger
            : lower.contains('late') || lower.contains('leave') || lower.contains('pending')
                ? SchoolColors.warning
                : SchoolColors.success);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: resolved.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: SchoolText.caption.copyWith(color: resolved, fontWeight: FontWeight.w700, fontSize: 10.5),
      ),
    );
  }
}

/// Animated three-dot loader used on loading states.
class DotLoader extends StatefulWidget {
  const DotLoader({super.key, this.color, this.size = 9});

  final Color? color;
  final double size;

  @override
  State<DotLoader> createState() => _DotLoaderState();
}

class _DotLoaderState extends State<DotLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _dot(int index, Color color) {
    final curve = Interval(index * 0.18, index * 0.18 + 0.55, curve: Curves.easeInOut);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = curve.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, -4 * t),
          child: Opacity(
            opacity: 0.3 + 0.7 * t,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.secondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dot(0, color),
        const SizedBox(width: 5),
        _dot(1, color),
        const SizedBox(width: 5),
        _dot(2, color),
      ],
    );
  }
}

/// Full-screen loading state with the crest and a label.
class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.message = 'Loading…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SchoolCrest(size: 56),
          const SizedBox(height: 22),
          const DotLoader(),
          const SizedBox(height: 14),
          Text(
            message,
            style: SchoolText.bodySmall.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Empty state with icon, title and hint.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SchoolColors.navy.withValues(alpha: 0.06),
                border: Border.all(color: accent.withValues(alpha: 0.45)),
              ),
              child: Icon(icon, size: 38, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: SchoolText.headline.copyWith(fontSize: 19)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: SchoolText.body.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Error state with a retry action.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'Something went wrong',
      message: message,
      action: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: const Text('Try again'),
      ),
    );
  }
}

/// Shows a consistent floating snackbar.
void showMessage(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              size: 18,
              color: error ? const Color(0xFFFFB4B4) : SchoolColors.goldLight,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

/// Confirmation dialog with Cancel / confirm buttons.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  IconData icon = Icons.help_outline_rounded,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(icon, color: destructive ? SchoolColors.danger : SchoolColors.gold),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: SchoolColors.danger, foregroundColor: SchoolColors.white)
              : null,
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

// ---------------------------------------------------------------------------
// Layout helpers
// ---------------------------------------------------------------------------

/// Constrains content to a readable width on tablets / large phones.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Grid of [ServiceTile]s that adapts 1 → 2 columns on wider screens.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({super.key, required this.children, this.maxCrossAxis = 2});

  final List<Widget> children;
  final int maxCrossAxis;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? maxCrossAxis : 1;
        return Wrap(
          spacing: 12,
          runSpacing: 0,
          children: [
            for (final child in children)
              SizedBox(
                width: (constraints.maxWidth - 12 * (columns - 1)) / columns,
                child: child,
              ),
          ],
        );
      },
    );
  }
}

/// Gradient hero banner used at the top of dashboards.
class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
  });

  final String title;
  final String subtitle;
  final IconData? icon;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF122A4E), Color(0xFF0E2140), Color(0xFF173A4A)],
              )
            : SchoolColors.heroGradient,
        borderRadius: BorderRadius.circular(SchoolSpace.radiusLg),
        border: Border.all(color: SchoolColors.gold.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: SchoolColors.navy.withValues(alpha: isDark ? 0.35 : 0.18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: SchoolColors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SchoolColors.gold.withValues(alpha: 0.4)),
                  ),
                  child: Icon(icon, size: 28, color: SchoolColors.goldLight),
                ),
                const SizedBox(width: 12),
              ],
              const Expanded(child: SchoolTag('School Portal')),
              ?trailing,
            ],
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: SchoolText.display.copyWith(color: SchoolColors.white, fontSize: 26),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: SchoolText.bodySmall.copyWith(
              color: SchoolColors.white.withValues(alpha: 0.78),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar with initials (navy background, gold text) for people lists.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.size = 42, this.inactive = false});

  final String name;
  final double size;
  final bool inactive;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.isEmpty
        ? '?'
        : parts.map((p) => p[0].toUpperCase()).take(2).join();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: inactive ? SchoolColors.grey300 : SchoolColors.navy,
      child: Text(
        initials,
        style: TextStyle(
          color: inactive ? SchoolColors.grey700 : SchoolColors.goldLight,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.38,
        ),
      ),
    );
  }
}

/// Page title + subtitle header used inside scrolling bodies.
class PageHeading extends StatelessWidget {
  const PageHeading({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: SchoolText.headline.copyWith(fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: SchoolText.bodySmall.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Search field with clear button used in record lists.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search_rounded),
        isDense: true,
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.clear_rounded),
                  onPressed: () {
                    _controller.clear();
                    widget.onChanged('');
                  },
                ),
        ),
      ),
    );
  }
}
