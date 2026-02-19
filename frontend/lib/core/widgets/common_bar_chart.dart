import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'professional_card.dart';

class CommonBarChart extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final double? maxY;

  const CommonBarChart({
    super.key,
    required this.title,
    required this.data,
    this.maxY,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (data.isEmpty) {
      return ProfessionalCard(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          height: 220,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.bar_chart_rounded,
                  size: 48,
                  color: AppTheme.textSecondary.withOpacity(0.3),
                ),
                const SizedBox(height: 12),
                Text(
                  'Aucune donnée disponible',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    double calculatedMaxY = 0;
    for (var item in data) {
      final val = (item['value'] as num).toDouble();
      if (val > calculatedMaxY) calculatedMaxY = val;
    }
    final effectiveMaxY = maxY ?? (calculatedMaxY * 1.2).ceilToDouble();
    final finalMaxY = effectiveMaxY == 0 ? 10.0 : effectiveMaxY;

    return ProfessionalCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 600;
              
              // On force une largeur suffisante pour les noms longs
              final minBarWidth = 85.0; 
              final neededWidth = data.length * minBarWidth;
              
              // Largeur réelle du graphique (scrollable si besoin)
              final chartWidth = neededWidth > constraints.maxWidth 
                  ? neededWidth 
                  : constraints.maxWidth;
              
              return SizedBox(
                // Hauteur augmentée à 300 pour accommoder le padding top
                height: 300, 
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: chartWidth,
                    // AJOUT CRUCIAL : Padding autour du BarChart
                    // Cela force le graphique à descendre, empêchant le texte du haut d'être coupé
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: 25.0, // Marge de sécurité en haut
                        right: neededWidth > constraints.maxWidth ? 20.0 : 0,
                      ),
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: finalMaxY,
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                return BarTooltipItem(
                                  '${rod.toY.toStringAsFixed(1)}h',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 60, // Espace pour les noms en bas
                                getTitlesWidget: (value, meta) {
                                  final index = value.toInt();
                                  if (index >= 0 && index < data.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: SizedBox(
                                        width: 80,
                                        child: Text(
                                          data[index]['label'] as String,
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary,
                                            height: 1.2,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 45,
                                interval: (finalMaxY / 5).ceilToDouble() == 0 
                                    ? 1.0 
                                    : (finalMaxY / 5).ceilToDouble(),
                                getTitlesWidget: (value, meta) {
                                  if (value == 0) return const SizedBox.shrink();
                                  return Text(
                                    '${value.toInt()}h',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 10,
                                      color: AppTheme.textSecondary,
                                    ),
                                    textAlign: TextAlign.right,
                                  );
                                },
                              ),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: false,
                                // On garde une petite réserve interne en plus du padding externe
                                reservedSize: 10, 
                              )
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: AppTheme.dividerColor.withOpacity(0.5),
                              strokeWidth: 1,
                              dashArray: [5, 5],
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: data.asMap().entries.map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            final value = (item['value'] as num).toDouble();

                            return BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: value,
                                  color: AppTheme.primaryColor,
                                  width: 22,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4)
                                  ),
                                  backDrawRodData: BackgroundBarChartRodData(
                                    show: true,
                                    toY: finalMaxY,
                                    color: AppTheme.primaryColor.withOpacity(0.05),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}