import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/type.dart';
import '../theme/wall_paint.dart';

/// Content never gets wider than a comfortable phone-sized column.
const maxContentWidth = 560.0;
const pagePadding = 20.0;

/// The strip a pad of paper hangs from.
Color bindingColor(Shades s) =>
    s.sheet.computeLuminance() > 0.4 ? s.ink : s.rule;

List<BoxShadow> get paperShadow => const [
  BoxShadow(color: Color(0x2E000000), blurRadius: 14, offset: Offset(0, 6)),
];

/// A plain sheet of paper on the wall.
class PaperSheet extends StatelessWidget {
  const PaperSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: sheetRadius,
      boxShadow: paperShadow,
    ),
    child: Material(
      color: context.shades.sheet,
      borderRadius: sheetRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// A condensed black numeral whose box hugs the digits, so spacing around it
/// is what the eye sees. Shrinks to fit narrow spaces.
class BigFigure extends StatelessWidget {
  const BigFigure(this.figure, {super.key, required this.size, this.color});

  final String figure;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.bottomLeft,
    child: Padding(
      // A thousands comma hangs below the digits.
      padding: EdgeInsets.only(bottom: figure.contains(',') ? size * 0.12 : 0),
      child: Text(
        figure,
        maxLines: 1,
        // Already display-sized; scaling it further would only shrink it
        // back through the FittedBox.
        textScaler: TextScaler.noScaling,
        style: figures(size, color: color ?? context.shades.ink).copyWith(
          height: 0.72,
          leadingDistribution: TextLeadingDistribution.even,
        ),
      ),
    ),
  );
}

/// A heading that sits directly on the wall.
class WallHeading extends StatelessWidget {
  const WallHeading(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: context.wallText.titleLarge),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A scrolling page on the wall, centred and width-limited.
class WallPage extends StatelessWidget {
  const WallPage({super.key, required this.children, this.controller});

  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: ListView(
      controller: controller,
      padding: EdgeInsets.zero,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                pagePadding,
                20,
                pagePadding,
                32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The large title at the top of a tab.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: context.wallText.headlineLarge),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Text for one part of a segmented control: shrinks rather than wraps.
class SegmentLabel extends StatelessWidget {
  const SegmentLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
}

/// Joins sections of one sheet with a hairline.
class SheetDivider extends StatelessWidget {
  const SheetDivider({super.key, this.space = 16});

  final double space;

  @override
  Widget build(BuildContext context) =>
      Divider(height: space * 2 + 1, color: context.shades.rule);
}
