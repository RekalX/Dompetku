import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../formatters.dart';
import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';

class ExpenseDonutPanel extends StatelessWidget {
  const ExpenseDonutPanel({
    super.key,
    required this.shares,
    required this.controller,
  });

  final List<CategoryShare> shares;
  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final brightness = Theme.of(context).brightness;
    final topShares = shares.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(LedgerSpace.md),
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: LedgerRadius.borderMd,
        border: Border.all(color: c.rule, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ke mana pengeluaran bulan ini pergi?',
            style: LedgerType.sectionHead(c),
          ),
          const SizedBox(height: LedgerSpace.md),
          if (shares.isEmpty)
            Text(
              'Belum ada pengeluaran tercatat pada bulan ini.',
              style: LedgerType.label(c),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 420;
                final chartBox = SizedBox(
                  width: 132,
                  height: 132,
                  child: Semantics(
                    label: 'Grafik proporsi pengeluaran per kategori',
                    child: CustomPaint(
                      painter: _DonutPainter(
                        shares: shares,
                        brightness: brightness,
                        gapColor: c.paper,
                      ),
                    ),
                  ),
                );

                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final item in topShares)
                      Padding(
                        padding: const EdgeInsets.only(bottom: LedgerSpace.xs),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: LedgerSwatches.resolve(
                                  item.category.colorHex,
                                ).fg(brightness),
                                borderRadius: LedgerRadius.borderXs,
                              ),
                            ),
                            const SizedBox(width: LedgerSpace.xs),
                            Expanded(
                              child: Text(
                                item.category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LedgerType.label(c, color: c.ink),
                              ),
                            ),
                            const SizedBox(width: LedgerSpace.xs),
                            Text(
                              LedgerFormat.percentTenthsLabel(
                                item.percentTenths,
                              ),
                              style: LedgerType.caption(c),
                            ),
                            const SizedBox(width: LedgerSpace.xs),
                            Text(
                              controller.formatMoney(item.amount),
                              style: LedgerType.labelStrong(c),
                            ),
                          ],
                        ),
                      ),
                  ],
                );

                if (wide) {
                  return Row(
                    children: [
                      chartBox,
                      const SizedBox(width: LedgerSpace.lg),
                      Expanded(child: legend),
                    ],
                  );
                }
                return Column(
                  children: [
                    Center(child: chartBox),
                    const SizedBox(height: LedgerSpace.md),
                    legend,
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.shares,
    required this.brightness,
    required this.gapColor,
  });

  final List<CategoryShare> shares;
  final Brightness brightness;
  final Color gapColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = shares.fold<int>(0, (acc, s) => acc + s.amount);
    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    const strokeWidth = 22.0;
    final rect = Rect.fromCircle(
      center: center,
      radius: radius - strokeWidth / 2,
    );

    var startAngle = -math.pi / 2;
    final gapRadians = shares.length > 1 ? 0.035 : 0.0;

    for (final item in shares) {
      final sweep = (item.amount / total) * (2 * math.pi);
      final visibleSweep = math.max(0.01, sweep - gapRadians);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = LedgerSwatches.resolve(item.category.colorHex).fg(brightness);
      canvas.drawArc(rect, startAngle, visibleSweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.shares != shares || oldDelegate.brightness != brightness;
  }
}

class CashflowBarPanel extends StatelessWidget {
  const CashflowBarPanel({
    super.key,
    required this.points,
  });

  final List<CashflowPoint> points;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final hasAny = points.any((p) => p.income > 0 || p.expense > 0);

    return Container(
      padding: const EdgeInsets.all(LedgerSpace.md),
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: LedgerRadius.borderMd,
        border: Border.all(color: c.rule, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Perbandingan pemasukan dan pengeluaran 6 bulan',
            style: LedgerType.sectionHead(c),
          ),
          const SizedBox(height: LedgerSpace.xs),
          Row(
            children: [
              _LegendKey(color: c.income, label: 'Pemasukan'),
              const SizedBox(width: LedgerSpace.md),
              _LegendKey(color: c.expense, label: 'Pengeluaran'),
            ],
          ),
          const SizedBox(height: LedgerSpace.md),
          if (!hasAny)
            Text(
              'Grafik arus kas akan terisi setelah ada pemasukan atau pengeluaran.',
              style: LedgerType.label(c),
            )
          else ...[
            SizedBox(
              height: 140,
              width: double.infinity,
              child: Semantics(
                label: 'Grafik batang arus kas 6 bulan terakhir',
                child: CustomPaint(
                  painter: _CashflowBarPainter(
                    points: points,
                    incomeColor: c.income,
                    expenseColor: c.expense,
                    ruleColor: c.rule,
                  ),
                ),
              ),
            ),
            const SizedBox(height: LedgerSpace.xs),
            Row(
              children: [
                for (final p in points)
                  Expanded(
                    child: Text(
                      p.label,
                      textAlign: TextAlign.center,
                      style: LedgerType.caption(c),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendKey extends StatelessWidget {
  const _LegendKey({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: LedgerRadius.borderXs,
          ),
        ),
        const SizedBox(width: LedgerSpace.xxs),
        Text(label, style: LedgerType.caption(c, color: c.ink)),
      ],
    );
  }
}

class _CashflowBarPainter extends CustomPainter {
  const _CashflowBarPainter({
    required this.points,
    required this.incomeColor,
    required this.expenseColor,
    required this.ruleColor,
  });

  final List<CashflowPoint> points;
  final Color incomeColor;
  final Color expenseColor;
  final Color ruleColor;

  @override
  void paint(Canvas canvas, Size size) {
    var maxVal = 0;
    for (final p in points) {
      if (p.income > maxVal) maxVal = p.income;
      if (p.expense > maxVal) maxVal = p.expense;
    }
    if (maxVal <= 0 || points.isEmpty) return;

    final gridPaint = Paint()
      ..color = ruleColor
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      gridPaint,
    );

    final slotWidth = size.width / points.length;
    final barWidth = math.min(12.0, slotWidth * 0.26);
    final usableHeight = size.height - 6;

    final incPaint = Paint()..color = incomeColor;
    final expPaint = Paint()..color = expenseColor;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final centerX = slotWidth * i + slotWidth / 2;
      final incH = (p.income / maxVal) * usableHeight;
      final expH = (p.expense / maxVal) * usableHeight;

      if (incH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(
              centerX - barWidth - 2,
              size.height - 1 - math.max(2, incH),
              barWidth,
              math.max(2, incH),
            ),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          incPaint,
        );
      }

      if (expH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(
              centerX + 2,
              size.height - 1 - math.max(2, expH),
              barWidth,
              math.max(2, expH),
            ),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          expPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CashflowBarPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.incomeColor != incomeColor ||
        oldDelegate.expenseColor != expenseColor;
  }
}
