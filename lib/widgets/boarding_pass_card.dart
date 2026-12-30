import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class BoardingPassCard extends StatelessWidget {
  final GroupModel group;
  final int index;
  final VoidCallback onTap;

  const BoardingPassCard({
    super.key,
    required this.group,
    this.index = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dueLabel = group.deadline != null
        ? 'DUE ${DateFormat('dd MMM').format(group.deadline!).toUpperCase()}'
        : null;
    final isOverdue = group.deadline != null &&
        group.deadline!.isBefore(DateTime.now().subtract(const Duration(days: 1)));

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 280 + (index.clamp(0, 6) * 65)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 18),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
            boxShadow: context.isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: context.headerStripBg,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(15)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.flight_takeoff_rounded,
                            size: 17,
                            color: context.isDark
                                ? AppColors.headerYellow
                                : AppColors.lightText),
                        const SizedBox(width: 8),
                        Text(
                          group.flightCode,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            letterSpacing: 1.0,
                            color: context.textColor,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (dueLabel != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isOverdue
                                  ? context.softDanger
                                  : context.cardColor,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isOverdue
                                    ? AppColors.dangerRed
                                    : context.borderColor,
                              ),
                            ),
                            child: Text(
                              dueLabel,
                              style: TextStyle(
                                color: isOverdue
                                    ? AppColors.dangerRed
                                    : context.textColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            group.gate,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: context.textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${group.members.length} Passengers • Code ${group.passcode}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: context.mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.softGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: context.greenAccent,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  _SideCutout(isLeft: true, bg: context.bgColor, border: context.borderColor),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, constraints) {
                        final dashCount = (constraints.maxWidth / 9).floor();
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                            dashCount,
                            (_) => Container(
                              width: 5,
                              height: 1.2,
                              color: context.borderColor,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  _SideCutout(isLeft: false, bg: context.bgColor, border: context.borderColor),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: group.members.take(4).map((m) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: context.elevatedColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: context.borderColor),
                            ),
                            child: Text(
                              m.name,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: context.textColor,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (group.members.length > 4)
                      Text(
                        '+${group.members.length - 4}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.greenAccent,
                          fontSize: 12,
                        ),
                      ),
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

class _SideCutout extends StatelessWidget {
  final bool isLeft;
  final Color bg;
  final Color border;
  const _SideCutout({required this.isLeft, required this.bg, required this.border});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 18,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: isLeft
            ? const BorderRadius.horizontal(right: Radius.circular(10))
            : const BorderRadius.horizontal(left: Radius.circular(10)),
        border: Border.all(color: border),
      ),
    );
  }
}