import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

/// 宿主设计系统的间距常量，与 `AppSpacing` 保持一致。
abstract final class RoseSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// 宿主设计系统的圆角常量，与 `AppRadii` 保持一致。
abstract final class RoseRadii {
  static const BorderRadius badge = BorderRadius.all(Radius.circular(8));
  static const BorderRadius control = BorderRadius.all(Radius.circular(12));
  static const BorderRadius card = BorderRadius.all(Radius.circular(16));
  static const BorderRadius sheet = BorderRadius.all(Radius.circular(24));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));
}

/// Material 3 语义色板快照（用于向扩展统一暴露主题色，规避 `flutter_eval` 空桩限制）。
final class RoseColors {
  const RoseColors({
    required this.isDark,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.surface,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.error,
    required this.errorContainer,
    required this.onErrorContainer,
  });

  factory RoseColors.fromColorScheme(ColorScheme cs) => RoseColors(
        isDark: cs.brightness == Brightness.dark,
        primary: cs.primary,
        onPrimary: cs.onPrimary,
        primaryContainer: cs.primaryContainer,
        onPrimaryContainer: cs.onPrimaryContainer,
        secondary: cs.secondary,
        secondaryContainer: cs.secondaryContainer,
        onSecondaryContainer: cs.onSecondaryContainer,
        tertiary: cs.tertiary,
        tertiaryContainer: cs.tertiaryContainer,
        onTertiaryContainer: cs.onTertiaryContainer,
        surface: cs.surface,
        surfaceContainerLow: cs.surfaceContainerLow,
        surfaceContainer: cs.surfaceContainer,
        surfaceContainerHigh: cs.surfaceContainerHigh,
        surfaceContainerHighest: cs.surfaceContainerHighest,
        onSurface: cs.onSurface,
        onSurfaceVariant: cs.onSurfaceVariant,
        outline: cs.outline,
        outlineVariant: cs.outlineVariant,
        error: cs.error,
        errorContainer: cs.errorContainer,
        onErrorContainer: cs.onErrorContainer,
      );

  final bool isDark;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color surface;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color error;
  final Color errorContainer;
  final Color onErrorContainer;
}

/// 扩展读取宿主 Material 3 色板与字号的便捷入口。
abstract final class RoseTheme {
  static RoseColors colorsOf(BuildContext context) =>
      RoseColors.fromColorScheme(Theme.of(context).colorScheme);

  static TextTheme textOf(BuildContext context) => Theme.of(context).textTheme;
}

/// 带标题与可选副标题的分区卡片，与宿主 `RoseSectionCard` 风格一致。
class RoseSectionCard extends StatelessWidget {
  const RoseSectionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: RoseRadii.card,
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// 通用设置行（标题 + 可选副标题 + 右侧控件），与宿主 `RoseSettingRow` 风格一致。
class RoseSettingRow extends StatelessWidget {
  const RoseSettingRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: RoseRadii.control,
      child: row,
    );
  }
}

/// 胶囊风格搜索框，与宿主 `RoseSearchField` 风格一致。
class RoseSearchField extends StatelessWidget {
  const RoseSearchField({
    super.key,
    required this.controller,
    this.hintText = '搜索…',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: cs.surfaceContainerHigh,
            hintText: hintText,
            prefixIcon: const Icon(Icons.search_rounded, size: 19),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '清除',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                      onClear?.call();
                    },
                  ),
            border: OutlineInputBorder(
              borderRadius: RoseRadii.control,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        );
      },
    );
  }
}

/// 空状态占位视图，与宿主 `RoseEmptyState` 风格一致。
class RoseEmptyState extends StatelessWidget {
  const RoseEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: cs.onSurfaceVariant.withValues(alpha: 0.7)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 分段标签项。
final class RoseTabItem {
  const RoseTabItem({
    required this.label,
    this.icon,
    this.badge,
  });

  final String label;
  final IconData? icon;
  final String? badge;
}

/// 胶囊分段标签条，与宿主 `RoseTabBar` 风格一致。
class RoseTabBar extends StatelessWidget {
  const RoseTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<RoseTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: RoseRadii.control,
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => onChanged(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? cs.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (items[i].icon != null) ...[
                        Icon(
                          items[i].icon,
                          size: 16,
                          color: i == selectedIndex
                              ? cs.primary
                              : cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(
                          items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.labelLarge?.copyWith(
                            fontWeight: i == selectedIndex
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: i == selectedIndex
                                ? cs.onSurface
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (items[i].badge != null &&
                          items[i].badge!.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: RoseRadii.pill,
                          ),
                          child: Text(
                            items[i].badge!,
                            style: tt.labelSmall?.copyWith(
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 带内联操作按钮的输入框，与宿主 `RoseInlineActionField` 风格一致。
class RoseInlineActionField extends StatelessWidget {
  const RoseInlineActionField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.actionLabel,
    required this.onAction,
    this.busy = false,
    this.autofocus = false,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hintText;
  final String actionLabel;
  final VoidCallback onAction;
  final bool busy;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: autofocus,
            onSubmitted: (_) {
              if (!busy) onAction();
            },
            decoration: InputDecoration(
              isDense: true,
              hintText: hintText,
              border: OutlineInputBorder(
                borderRadius: RoseRadii.control,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: busy ? null : onAction,
          child: busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(actionLabel),
        ),
      ],
    );
  }
}

/// 扩展使用的网络图片组件；宿主可在启动时注入 [hostImageBuilder] 接入磁盘缓存。
class RoseCachedImage extends StatelessWidget {
  const RoseCachedImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  static const Map<String, String> _defaultImageHeaders = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
  };

  /// 可选宿主注入的缓存图片构建器（如接入 L1+L2 磁盘缓存）。
  static Widget Function(
    BuildContext context,
    String url,
    double? width,
    double? height,
    BoxFit fit,
  )? hostImageBuilder;

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final clean = url.trim();
    Widget content;
    if (clean.isEmpty) {
      content = Container(
        width: width,
        height: height,
        color: cs.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(
          Icons.image_outlined,
          size: 20,
          color: cs.onSurfaceVariant,
        ),
      );
    } else if (hostImageBuilder != null) {
      content = hostImageBuilder!(context, clean, width, height, fit);
    } else {
      content = Image.network(
        clean,
        width: width,
        height: height,
        fit: fit,
        headers: _defaultImageHeaders,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: cs.surfaceContainerHighest,
          alignment: Alignment.center,
          child: Icon(
            Icons.broken_image_outlined,
            size: 20,
            color: cs.onSurfaceVariant,
          ),
        ),
      );
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }
}

/// 纯 Dart 二维码渲染组件（基于 `package:qr/qr.dart`），供扫码登录等扩展界面使用。
class RoseQrCode extends StatelessWidget {
  const RoseQrCode({
    super.key,
    required this.data,
    this.size = 180,
    this.padding = 12,
    this.foregroundColor = Colors.black,
    this.backgroundColor = Colors.white,
    this.errorCorrectLevel = QrErrorCorrectLevel.medium,
  });

  final String data;
  final double size;
  final double padding;
  final Color foregroundColor;
  final Color backgroundColor;
  final QrErrorCorrectLevel errorCorrectLevel;

  @override
  Widget build(BuildContext context) {
    final qrCode = QrCode(
      payload: QrPayload.fromString(data),
      errorCorrectLevel: errorCorrectLevel,
    );
    final qrImage = QrImage(qrCode);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: RoseRadii.control,
      ),
      child: CustomPaint(
        painter: _RoseQrPainter(
          qrImage: qrImage,
          foregroundColor: foregroundColor,
        ),
      ),
    );
  }
}

class _RoseQrPainter extends CustomPainter {
  const _RoseQrPainter({
    required this.qrImage,
    required this.foregroundColor,
  });

  final QrImage qrImage;
  final Color foregroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final count = qrImage.moduleCount;
    if (count <= 0) return;
    final cellW = size.width / count;
    final cellH = size.height / count;
    final paint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill;

    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (qrImage.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(x * cellW, y * cellH, cellW + 0.25, cellH + 0.25),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RoseQrPainter oldDelegate) =>
      oldDelegate.qrImage != qrImage ||
      oldDelegate.foregroundColor != foregroundColor;
}
