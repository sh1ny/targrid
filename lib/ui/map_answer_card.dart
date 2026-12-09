part of 'map_workspace.dart';

const _answerInset = 14.0;
const _answerStackGap = 8.0;
const _cardGap = 12.0;
const _cardPadding = EdgeInsets.fromLTRB(8, 8, 10, 8);
const _noticePadding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
const _noticeGap = 10.0;
const _openScannerLabel = 'Open in Scanner';
const _reviewLabel = 'Scan needs review';
const _answerButton = 28.0;
const _pictureSize = 48.0;
final _mapNameStyle = EmberType.title.copyWith(inherit: false, fontSize: 15);
final _mapSourceStyle = EmberType.label.copyWith(inherit: false);
final _mapPriceStyle = EmberType.body.copyWith(
  inherit: false,
  fontSize: 14,
  fontWeight: FontWeight.w600,
);

final class _MapFloatText {
  _MapFloatText(BuildContext context)
    : direction = Directionality.of(context),
      scaler = MediaQuery.textScalerOf(context);

  final TextDirection direction;
  final TextScaler scaler;

  double width(String label, TextStyle style) {
    final p = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final result = p.width.ceilToDouble();
    p.dispose();
    return result;
  }

  double get openWidth => 20 + width(_openScannerLabel, EmberType.control);
  double get noticeWidth =>
      _noticePadding.horizontal +
      16 +
      width(_reviewLabel, EmberType.uiHeading) +
      openWidth +
      _answerButton +
      3 * _noticeGap;
}

final class _MapStateNote {
  const _MapStateNote(
    this.title,
    this.message, {
    this.actionLabel,
    this.onAction,
    this.actionFocus,
    this.tone = EmberBannerTone.neutral,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final FocusNode? actionFocus;
  final EmberBannerTone tone;

  double minimumWidth(_MapFloatText measure) =>
      2 * EmberSpace.md +
      math.max(
        measure.width(title, EmberType.uiHeading),
        onAction == null
            ? 0
            : 32 + measure.width(actionLabel!, EmberType.control),
      );

  Widget build(String key) => Theme(
    data: _mapNoticeTheme,
    child: EmberStateBanner(
      key: Key(key),
      title: title,
      message: message,
      tone: tone,
      action: onAction == null
          ? null
          : OutlinedButton(
              focusNode: actionFocus,
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
    ),
  );
}

String _offMarkerTitle(
  Set<String> keys,
  List<String> applicable,
  Map<String, bool> visibility,
) {
  final labels = <String>[];
  for (final (label, groupKeys) in markerCategoryGroups) {
    if (!groupKeys.any(keys.contains)) continue;
    final otherCategoryOn = groupKeys.any(
      (key) =>
          applicable.contains(key) &&
          !keys.contains(key) &&
          visibility[key] != false,
    );
    if (otherCategoryOn) {
      labels.addAll(groupKeys.where(keys.contains).map(markerCategoryLabel));
    } else {
      labels.add(groupKeys.singleOrNull == 'CustomPins' ? 'Saved pins' : label);
    }
  }
  return switch (labels) {
    [] => 'Marker switches are off',
    [final only]
        when const {'Danger', 'Loot', 'Loose loot', 'Utility'}.contains(only) =>
      '$only is off',
    [final only] => '$only are off',
    [...final first, final last] => '${first.join(', ')} and $last are off',
  };
}

final class _MapAnswerData {
  _MapAnswerData(
    this.item,
    this.decision,
    this.provenance,
    this.now,
    _MapFloatText measure,
  ) : price = _MapAnswerPrice(item, decision, now),
      nameWidth = math.max(120, measure.width(provenance, _mapSourceStyle)),
      openWidth = measure.openWidth,
      verdictWidth =
          measure.width(
            recommendationLabel(decision.recommendation),
            VerdictPlate.compactStyle,
          ) +
          16,
      _measure = measure;

  final CatalogItem item;
  final ItemDecision decision;
  final String provenance;
  final DateTime now;
  final _MapAnswerPrice price;
  final double nameWidth;
  final double openWidth;
  final double verdictWidth;
  final _MapFloatText _measure;

  late final double priceWidth = price.width(_measure);
  double get oneRow =>
      _cardPadding.horizontal +
      _pictureSize +
      nameWidth +
      verdictWidth +
      priceWidth +
      openWidth +
      _answerButton +
      5 * _cardGap;
  double get twoRows =>
      _cardPadding.horizontal +
      math.max(
        _pictureSize + 120 + _answerButton + 2 * _cardGap,
        verdictWidth + priceWidth + openWidth + 2 * _cardGap,
      );
}

final class _MapAnswerPrice {
  _MapAnswerPrice(CatalogItem item, ItemDecision decision, this.now)
    : quoteAt = item.quoteAt,
      _quote = _project(decision);

  final DateTime? quoteAt;
  final DateTime now;
  final ({num? amount, String? source, bool flea, bool excluded}) _quote;
  num? get amount => _quote.amount;
  String? get source => _quote.source;
  bool get flea => _quote.flea;
  bool get excluded => _quote.excluded;

  static ({num? amount, String? source, bool flea, bool excluded}) _project(
    ItemDecision decision,
  ) {
    if (decision.recommendation == Recommendation.priceUnavailable) {
      return (amount: null, source: null, flea: false, excluded: false);
    }
    final useFlea = switch (decision.recommendation) {
      Recommendation.flea => true,
      Recommendation.keep ||
      Recommendation.keepForLater ||
      Recommendation.check =>
        decision.fleaEligible != false && decision.fleaGross != null,
      _ => false,
    };
    if (useFlea) {
      return (
        amount: decision.fleaGross,
        source: 'Flea',
        flea: true,
        excluded: false,
      );
    }
    final trader = decision.traderGross;
    return (
      amount: trader,
      source: trader == null ? null : decision.traderName ?? 'Trader',
      flea: false,
      excluded: trader != null && decision.fleaEligible == false,
    );
  }

  String get label => amount == null ? 'No price' : rub(amount);

  double width(_MapFloatText measure) {
    final base = measure.width(label, _mapPriceStyle);
    final source = this.source;
    if (source == null) return base;
    var sourceWidth = measure.width(source, _mapSourceStyle);
    if (flea) {
      final freshness = priceFreshness(quoteAt, now, fleaEligible: true);
      final label = freshnessLabel(freshness, now: now)!;
      sourceWidth +=
          6 +
          measure.width(label, BlackgridType.label) +
          (freshness is PriceFresh ? 0 : 16);
    }
    if (excluded) {
      sourceWidth = math.max(
        sourceWidth,
        measure.width('Not on the Flea', _mapSourceStyle),
      );
    }
    return math.max(base, sourceWidth);
  }

  Widget build(BuildContext context) {
    final ember = context.ember;
    final labelStyle = _mapSourceStyle.copyWith(color: ember.inkTertiary);
    return Column(
      key: const Key('map-answer-price'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _mapPriceStyle.copyWith(
            color: amount == null ? ember.inkTertiary : ember.ink,
          ),
        ),
        if (source case final name?)
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(name, style: labelStyle),
              if (flea)
                FreshnessTag(quoteAt: quoteAt, now: now, fleaEligible: true),
            ],
          ),
        if (excluded) Text('Not on the Flea', style: labelStyle),
      ],
    );
  }
}

class _MapItemCard extends StatelessWidget {
  const _MapItemCard({
    required this.data,
    required this.services,
    required this.focus,
    required this.onOpen,
    required this.dismiss,
  });
  final _MapAnswerData data;
  final AppServices services;
  final FocusNode focus;
  final VoidCallback? onOpen;
  final VoidCallback dismiss;

  @override
  Widget build(BuildContext context) => _MapFloatSurface(
    key: const Key('map-answer-card'),
    focus: focus,
    padding: _cardPadding,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth + _cardPadding.horizontal;
        final ember = context.ember;
        final picture = DecoratedBox(
          decoration: BoxDecoration(
            color: ember.press,
            borderRadius: BorderRadius.circular(EmberRadius.m),
          ),
          child: ItemIcon(
            key: ValueKey(data.item.id),
            cache: services.itemIcons,
            itemId: data.item.id,
            iconLink: data.item.iconLink,
            size: _pictureSize,
            color: ember.inkTertiary,
          ),
        );
        final who = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data.item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _mapNameStyle.copyWith(color: ember.ink),
            ),
            Text(
              data.provenance,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _mapSourceStyle.copyWith(color: ember.inkTertiary),
            ),
          ],
        );
        final verdict = VerdictPlate(decision: data.decision, compact: true);
        final price = data.price.build(context);
        final open = _openScannerButton('map-answer-open', onOpen);
        final close = _dismissButton(
          'map-answer-dismiss',
          'Dismiss item answer',
          dismiss,
        );
        const gap = SizedBox(width: _cardGap);
        if (fullWidth >= data.oneRow) {
          return Row(
            children: [
              picture,
              gap,
              Expanded(child: who),
              gap,
              verdict,
              gap,
              price,
              gap,
              open,
              gap,
              close,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                picture,
                gap,
                Expanded(child: who),
                gap,
                close,
              ],
            ),
            const SizedBox(height: _answerStackGap),
            Wrap(
              spacing: _cardGap,
              runSpacing: _answerStackGap,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [verdict, price, if (fullWidth >= data.twoRows) open],
            ),
            if (fullWidth < data.twoRows) ...[
              const SizedBox(height: _answerStackGap),
              open,
            ],
          ],
        );
      },
    ),
  );
}

class _MapReviewNotice extends StatelessWidget {
  const _MapReviewNotice({
    required this.widthNeeded,
    required this.focus,
    required this.onOpen,
    required this.dismiss,
  });
  final double widthNeeded;
  final FocusNode focus;
  final VoidCallback? onOpen;
  final VoidCallback dismiss;

  @override
  Widget build(BuildContext context) => _MapFloatSurface(
    key: const Key('map-review-notice'),
    focus: focus,
    padding: _noticePadding,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final icon = Icon(
          Icons.warning_amber_outlined,
          size: 16,
          color: context.ember.warnInk,
        );
        final label = Text(
          _reviewLabel,
          style: EmberType.uiHeading.copyWith(
            inherit: false,
            color: context.ember.ink,
          ),
        );
        final open = _openScannerButton('map-review-open', onOpen);
        final close = _dismissButton(
          'map-review-dismiss',
          'Dismiss scan review notice',
          dismiss,
        );
        const gap = SizedBox(width: _noticeGap);
        if (constraints.maxWidth + _noticePadding.horizontal >= widthNeeded) {
          return Row(
            children: [
              icon,
              gap,
              Expanded(child: label),
              gap,
              open,
              gap,
              close,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                icon,
                gap,
                Expanded(child: label),
                gap,
                close,
              ],
            ),
            const SizedBox(height: _answerStackGap),
            open,
          ],
        );
      },
    ),
  );
}

Widget _openScannerButton(String key, VoidCallback? onOpen) => OutlinedButton(
  key: Key(key),
  onPressed: onOpen,
  style: OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    minimumSize: const Size(0, _answerButton),
    textStyle: EmberType.control,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.standard,
  ),
  child: const Text(_openScannerLabel),
);

Widget _dismissButton(String key, String tooltip, VoidCallback dismiss) =>
    SizedBox.square(
      dimension: _answerButton,
      child: IconButton(
        key: Key(key),
        tooltip: tooltip,
        onPressed: dismiss,
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.close, size: 16),
      ),
    );

class _MapFloatSurface extends StatelessWidget {
  const _MapFloatSurface({
    super.key,
    required this.focus,
    required this.padding,
    required this.child,
  });
  final FocusNode focus;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    const radius = BorderRadius.all(Radius.circular(EmberRadius.l));
    final shadows = Theme.of(context).brightness == Brightness.dark
        ? EmberShadows.floatDark
        : EmberShadows.floatLight;
    return Focus(
      focusNode: focus,
      canRequestFocus: false,
      child: FocusTraversalGroup(
        policy: WidgetOrderTraversalPolicy(),
        child: DecoratedBox(
          decoration: const BoxDecoration(borderRadius: radius)
              .copyWith(boxShadow: shadows),
          child: Material(
            color: ember.raised,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: ember.hairlineStrong),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
