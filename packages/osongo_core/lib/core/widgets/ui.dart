/// Barcha panellar uchun umumiy dizayn bo'laklari.
library;

import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_colors.dart';
import 'content_frame.dart';
import '../utils/money.dart';

/// Rasmlar osongo_core paketida turadi; ilovalarda shu nom bilan topiladi.
const kAssetPackage = 'osongo_core';

/// "assets/..." yo'li ilova ichidan, qolgani internetdan yuklanadi.
class AppImage extends StatelessWidget {
  const AppImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.fallbackIcon = Icons.image_outlined,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final src = url?.trim() ?? '';
    final fallback = Container(
      width: width,
      height: height,
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkSurfaceElevated
          : AppColors.primarySoft,
      alignment: Alignment.center,
      child: Icon(fallbackIcon, color: AppColors.primaryLight),
    );
    if (src.startsWith('assets/')) {
      return Image.asset(
        src,
        package: kAssetPackage,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    if (!src.startsWith('http')) return fallback;
    return CachedNetworkImage(
      imageUrl: src,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
}

/// Mayin soyali oq karta.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.radius = 16,
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shape = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: isDark ? null : AppColors.cardShadow,
      ),
      child: Material(
        color: color ?? (isDark ? AppColors.darkSurface : Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: isDark || color != null
              ? BorderSide.none
              : const BorderSide(color: AppColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;

  /// Sarlavha yonidagi urg'u belgisi.
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (icon != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(icon, size: 20, color: AppColors.warning),
                ),
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton.icon(
            onPressed: onAction,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
            label: Text(
              actionLabel!,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}

/// Gorizontal tanlov chiplari. null qiymat "Barchasi" uchun.
class ChipsBar<T> extends StatelessWidget {
  const ChipsBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final (value, label) in items)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: value == selected,
                onSelected: (_) => onSelected(value),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: value == selected
                      ? AppColors.onPrimary
                      : (isDark ? Colors.white : AppColors.dark),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Binafsha reklama bloki: sarlavha, tugma va o'ngda rasm.
class PromoBanner extends StatelessWidget {
  const PromoBanner({
    super.key,
    required this.title,
    required this.buttonLabel,
    this.image,
    this.onTap,
    this.gradient = AppColors.brandGradient,
    this.height = 132,
    this.compact = false,
  });

  final String title;
  final String buttonLabel;
  final String? image;
  final VoidCallback? onTap;
  final Gradient gradient;
  final double height;

  /// Yonma-yon turadigan tor kartalar: rasm pastki o'ng burchakda.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        height: height,
        decoration: BoxDecoration(gradient: gradient),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              if (image != null)
                Positioned(
                  top: compact ? height * 0.34 : 0,
                  right: 0,
                  bottom: 0,
                  width: compact ? height * 0.8 : height * 1.05,
                  child: FadedLeftImage(image!),
                ),
              Padding(
                padding: EdgeInsets.all(compact ? 11 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: FractionallySizedBox(
                        widthFactor: compact || image == null ? 1 : 0.66,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 13.5 : 16,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            shadows: const [
                              Shadow(blurRadius: 6, color: Colors.black54),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    PillButton(buttonLabel, small: compact),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient fonga qo'shilib ketadigan, chap cheti so'ngan rasm.
class FadedLeftImage extends StatelessWidget {
  const FadedLeftImage(this.url, {super.key, this.fadeStop = 0.45});

  final String url;
  final double fadeStop;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        colors: const [Colors.transparent, Colors.white],
        stops: [0, fadeStop],
      ).createShader(rect),
      child: AppImage(url, alignment: Alignment.topCenter),
    );
  }
}

/// Banner ichidagi oq tugmacha (bosishni ota widget bajaradi).
class PillButton extends StatelessWidget {
  const PillButton(
    this.label, {
    super.key,
    this.filled = false,
    this.small = false,
  });

  final String label;
  final bool filled;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : AppColors.primary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 12 : 16,
        vertical: small ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: filled ? AppColors.primaryLight : Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: small ? 11 : 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(width: small ? 4 : 6),
          Icon(Icons.arrow_forward_rounded, size: 15, color: fg),
        ],
      ),
    );
  }
}

/// 2100 -> "2.1K"
String compactCount(int n) =>
    n < 1000 ? '$n' : '${(n / 1000).toStringAsFixed(1)}K';

class RatingLine extends StatelessWidget {
  const RatingLine(this.rating, {super.key, this.count = 0});

  final double rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 17, color: AppColors.accentGold),
        const SizedBox(width: 3),
        Text(
          rating == 0 ? 'Yangi' : rating.toStringAsFixed(1),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
        ),
        if (count > 0)
          Text(
            ' (${compactCount(count)})',
            style: const TextStyle(fontSize: 11.5, color: AppColors.grey),
          ),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    required this.color,
    this.background,
  });

  final String label;
  final Color color;

  /// Fon rangi; berilmasa [color] ning 13% shaffof varianti.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Statistik ko'rsatkich kartasi.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.primary,
    this.hint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 21),
          ),
        ],
      ),
    );
  }
}

/// Teng enli ustunlarga joylashadigan, balandligi o'zi moslashadigan to'r.
class AdaptiveGrid extends StatelessWidget {
  const AdaptiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 160,
    this.spacing = 12,
  });

  final List<Widget> children;
  final double minItemWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = ((c.maxWidth + spacing) / (minItemWidth + spacing))
            .floor()
            .clamp(1, 6);
        final width = (c.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// Qiymatlarni solishtiruvchi sodda ustunli diagramma.
class MiniBarChart extends StatelessWidget {
  const MiniBarChart({
    super.key,
    required this.data,
    required this.format,
    this.height = 150,
  });

  /// (o'q yozuvi, qiymat)
  final List<(String, int)> data;
  final String Function(int) format;
  final double height;

  @override
  Widget build(BuildContext context) {
    final max = data.fold<int>(0, (m, e) => e.$2 > m ? e.$2 : m);
    // Yozuvlar siqilib qolmasligi uchun har nechanchisi ko'rsatiladi.
    final every = (data.length / 8).ceil().clamp(1, 100);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Eng yuqori: ${format(max)}',
          style: const TextStyle(fontSize: 11.5, color: AppColors.grey),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < data.length; i++)
                Expanded(
                  child: Tooltip(
                    message: '${data[i].$1}: ${format(data[i].$2)}',
                    triggerMode: TooltipTriggerMode.tap,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: max == 0
                              ? 3
                              : 3 + (height - 23) * data[i].$2 / max,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == data.length - 1
                                ? AppColors.primary
                                : AppColors.primaryLight.withValues(
                                    alpha: 0.45,
                                  ),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        SizedBox(
                          height: 20,
                          child: (data.length - 1 - i) % every == 0
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    data[i].$1,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.grey,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ----- Figma dizayn tizimi bo'laklari -----

/// Kichik bosh harfli yozuv: "YETKAZIB BERISH", "BUGUNGI DAROMAD".
class CapsLabel extends StatelessWidget {
  const CapsLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: color ?? AppColors.grey,
      ),
    );
  }
}

/// Yashil nuqtali holat yozuvi: "Online", "Ishda", "Tizim faol".
class LiveBadge extends StatelessWidget {
  const LiveBadge(this.label, {super.key, this.active = true});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.success : AppColors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

enum PillTone { primary, soft, danger }

/// Kartalar ichidagi kichik dumaloq tugma: "Qabul qilish", "Rad etish".
class PillAction extends StatelessWidget {
  const PillAction(
    this.label, {
    super.key,
    required this.onPressed,
    this.tone = PillTone.primary,
    this.trailingArrow = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillTone tone;
  final bool trailingArrow;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      PillTone.primary => (AppColors.primary, AppColors.onPrimary),
      PillTone.soft => (AppColors.primarySoft, AppColors.primary),
      PillTone.danger => (
        AppColors.error.withValues(alpha: 0.1),
        AppColors.error,
      ),
    };
    final enabled = onPressed != null && !busy;
    // Ko'rinishi 40 px, bosish maydoni 48x48.
    return MinTapTarget(
      child: Material(
        color: enabled ? bg : bg.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(999),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (busy) ...[
                    SizedBox.square(
                      dimension: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: fg,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (trailingArrow) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: fg),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kichik ko'rinishdagi tugmaning bosish maydonini kamida 48x48
/// ([kMinInteractiveDimension]) qiladi, ko'rinishini o'zgartirmaydi.
///
/// Bola markazga qo'yiladi; atrofdagi bo'sh joyga bosilsa, eng yaqin
/// nuqtasiga (bir xil x yoki y bo'yicha) uzatiladi. Shu sabab stepper kabi
/// bir necha tugmali qatorda ham to'g'ri tugma ishlaydi.
class MinTapTarget extends SingleChildRenderObjectWidget {
  const MinTapTarget({
    super.key,
    this.minSize = const Size.square(kMinInteractiveDimension),
    required Widget super.child,
  });

  final Size minSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMinTapTarget(minSize);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMinTapTarget).minSize = minSize;
  }
}

class _RenderMinTapTarget extends RenderShiftedBox {
  _RenderMinTapTarget(this._minSize) : super(null);

  Size _minSize;
  set minSize(Size value) {
    if (_minSize == value) return;
    _minSize = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(child?.getMinIntrinsicWidth(height) ?? 0, _minSize.width);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(child?.getMaxIntrinsicWidth(height) ?? 0, _minSize.width);

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(child?.getMinIntrinsicHeight(width) ?? 0, _minSize.height);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(child?.getMaxIntrinsicHeight(width) ?? 0, _minSize.height);

  Size _sizeFor(BoxConstraints constraints, Size childSize) =>
      constraints.constrain(
        Size(
          math.max(childSize.width, _minSize.width),
          math.max(childSize.height, _minSize.height),
        ),
      );

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.constrain(_minSize);
    return _sizeFor(constraints, child.getDryLayout(constraints.loosen()));
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(_minSize);
      return;
    }
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = _sizeFor(constraints, child.size);
    (child.parentData! as BoxParentData).offset = Alignment.center.alongOffset(
      size - child.size as Offset,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final child = this.child;
    if (child == null || !size.contains(position)) return false;
    final offset = (child.parentData! as BoxParentData).offset;
    final local = position - offset;
    // Bola ichidagi eng yaqin nuqta (chegaradan sal ichkarida).
    final inside = Offset(
      local.dx.clamp(0.5, math.max(0.5, child.size.width - 0.5)),
      local.dy.clamp(0.5, math.max(0.5, child.size.height - 0.5)),
    );
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(inside),
      position: inside,
      hitTest: (result, position) => child.hitTest(result, position: inside),
    );
  }
}

/// Och binafsha yorliq: bo'limlar, filtr va tezkor havolalar uchun.
class SoftTag extends StatelessWidget {
  const SoftTag(this.label, {super.key, this.onTap, this.selected = false});

  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected
        ? AppColors.primaryLight
        : (isDark ? AppColors.darkSurfaceElevated : AppColors.primarySoft);
    final fg = selected
        ? Colors.white
        : (isDark ? Colors.white : AppColors.dark);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// To'q binafsha ko'rsatkich kartasi (bosh banner, bugungi daromad).
class InkCard extends StatelessWidget {
  const InkCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Raqamli ko'rsatkich: "Yangi buyurtmalar 12 / +4 bugun".
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.hintColor = AppColors.success,
    this.onTap,
  });

  final String label;
  final String value;
  final String? hint;
  final Color hintColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.grey),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          if (hint != null)
            Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: hintColor,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

/// Sarlavha va o'ng tomonda son yorlig'i: "Yangi buyurtmalar  12 ta".
class TitleWithCount extends StatelessWidget {
  const TitleWithCount(this.title, {super.key, this.count, this.trailing});

  final String title;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        if (count != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count ta',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ?trailing,
      ],
    );
  }
}

/// 2 400 000 -> "2.4 mln", 186 000 -> "186 000".
String compactSom(num amount) {
  if (amount.abs() >= 1000000) {
    final v = amount / 1000000;
    return '${v.toStringAsFixed(v >= 100 ? 0 : 1)} mln';
  }
  return formatSom(amount).replaceAll(" so'm", '');
}

/// Ikki davr farqi: "+12%". Oldingi davr bo'sh bo'lsa null.
String? growthText(num current, num previous) {
  if (previous <= 0) return null;
  final p = (current - previous) / previous * 100;
  final digits = p.abs() >= 10 ? 0 : 1;
  return '${p >= 0 ? '+' : ''}${p.toStringAsFixed(digits)}%';
}

/// Rasm ustidagi kichik yorliq: "30–40 daq", "Tez yetkazish".
class ImagePill extends StatelessWidget {
  const ImagePill({
    super.key,
    required this.label,
    this.icon,
    this.color = Colors.white,
    this.textColor = AppColors.dark,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Binafsha fondagi reyting: "★ 4.8 (12.5K)". Baho bo'lmasa "Yangi".
class RatingPill extends StatelessWidget {
  const RatingPill(this.rating, {super.key, this.count = 0});

  final double rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 14, color: AppColors.accentGold),
          const SizedBox(width: 2),
          Text(
            rating == 0 ? 'Yangi' : rating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.primaryOnDark : AppColors.primary,
            ),
          ),
          if (count > 0)
            Text(
              ' (${compactCount(count)})',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Ekran pastidagi asosiy amal paneli: oq fon, yuqorida ingichka chiziq va
/// soya. `bottomNavigationBar` ga qo'yiladi; [header] — summa qatori kabi
/// tugma ustidagi qo'shimcha.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child, this.header});

  final Widget child;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark
                ? AppColors.darkSurfaceElevated
                : AppColors.cardBorder,
          ),
        ),
        boxShadow: isDark ? null : AppColors.overlayShadow,
      ),
      child: SafeArea(
        top: false,
        child: ContentFrame.bar(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (header != null) ...[header!, const SizedBox(height: 10)],
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hisob qatori: "Yetkazib berish ........ 10 000 so'm".
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)
        : TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          );
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}

/// Bosqichlar: "✓ Savat ── 2 Manzil ── 3 Tasdiq". [current] — 0 dan.
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < steps.length; i++) {
      if (i > 0) {
        children.add(
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: i <= current ? AppColors.primary : AppColors.borderLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        );
      }
      final done = i < current;
      final active = i == current;
      children.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? AppColors.success
                    : active
                    ? AppColors.primary
                    : AppColors.greyLight,
              ),
              child: done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: active ? Colors.white : AppColors.grey,
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Text(
              steps[i],
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.primary : AppColors.greyMuted,
              ),
            ),
          ],
        ),
      );
    }
    return Semantics(
      label: 'Bosqich ${current + 1} / ${steps.length}: ${steps[current]}',
      child: ExcludeSemantics(child: Row(children: children)),
    );
  }
}
