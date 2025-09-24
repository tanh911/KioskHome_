import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math';

class SalesData {
  final DateTime date;
  final double amount;
  final String period;

  SalesData(this.date, this.amount, {required this.period});
}

class SalesChart extends StatelessWidget {
  final List<SalesData> data;
  final String period;
  const SalesChart({super.key, required this.data, required this.period});

  int weekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final daysSinceStart = date.difference(firstDayOfYear).inDays;
    return (daysSinceStart / 7).ceil();
  }

  @override
  Widget build(BuildContext context) {
    // Sắp xếp dữ liệu theo ngày
    data.sort((a, b) => a.date.compareTo(b.date));

    // Nếu không có dữ liệu, hiển thị thông báo
    if (data.isEmpty) {
      return Center(
        child: Text(
          'Không có dữ liệu để hiển thị',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: LineChart(
        LineChartData(
          // Ẩn tất cả tiêu đề không cần thiết
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: () {
                  switch (period) {
                    case 'day':
                      return 1 * 24 * 60 * 60 * 1000.toDouble(); // mỗi 3 ngày
                    case 'week':
                      return 7 * 24 * 60 * 60 * 1000.toDouble(); // mỗi tuần
                    case 'month':
                      return 30 * 24 * 60 * 60 * 1000.toDouble(); // mỗi tháng
                    default:
                      return 7 * 24 * 60 * 60 * 1000.toDouble();
                  }
                }(),
                getTitlesWidget: (value, meta) {
                  final date = DateTime.fromMillisecondsSinceEpoch(
                    value.toInt(),
                  );
                  String formatted;

                  switch (period) {
                    case 'day':
                      formatted = DateFormat('dd/MM').format(date);
                      break;
                    case 'week':
                      formatted =
                          'T${weekNumber(date)}\n${DateFormat('MM/yyyy').format(date)}';
                      break;
                    case 'month':
                      formatted = DateFormat('MM/yyyy').format(date);
                      break;
                    default:
                      formatted = '';
                  }
                  return Transform.rotate(
                    angle: pi / 9,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: 15.0,
                      ), // đẩy chữ xuống 8 pixel
                      child: Text(
                        formatted,
                        style: TextStyle(fontSize: 14, color: Colors.black),
                      ),
                    ),
                  );
                },

                reservedSize: 30, // Khoảng cách dành cho nhãn
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 500000, // Khoảng cách giữa các vạch là 200,000
                getTitlesWidget: (value, meta) {
                  final style = TextStyle(fontSize: 13, color: Colors.black);

                  if (value == 0) {
                    return Text('0', style: style); // Hoặc '0k' nếu bạn muốn
                  } else if (value < 1000000) {
                    // Đối với các giá trị dưới 1 triệu (200k, 400k, 600k, 800k)
                    return Text('${(value / 1000).toInt()}k', style: style);
                  } else {
                    // Đối với các giá trị từ 1 triệu trở lên (1Tr, 1.2Tr, ...)
                    // Dùng toStringAsFixed(1) để có 1 chữ số thập phân nếu cần
                    // và replaceAll('.', ',') để đổi dấu thập phân sang dấu phẩy theo kiểu Việt Nam
                    if (value % 1000000 == 0) {
                      // Nếu là số tròn triệu (1M, 2M,...)
                      return Text('${(value ~/ 1000000)} Tr', style: style);
                    } else {
                      // Nếu là số lẻ triệu (1.2M, 1.4M,...)
                      return Text(
                        '${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Tr',
                        style: style,
                      );
                    }
                  }
                },
                reservedSize: 40,
              ),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),

          // Cấu hình đường dữ liệu
          lineBarsData: [
            LineChartBarData(
              spots: data
                  .map(
                    (e) => FlSpot(
                      e.date.millisecondsSinceEpoch.toDouble(),
                      e.amount,
                    ),
                  )
                  .toList(),
              isCurved: false, // Đường thẳng cho đơn giản
              color: Colors.blue,
              barWidth: 2,
              dotData: FlDotData(show: false), // Ẩn các chấm điểm
              belowBarData: BarAreaData(show: false), // Ẩn vùng dưới đường
            ),
          ],

          // Cấu hình lưới
          gridData: FlGridData(
            show: true,
            drawHorizontalLine: true,
            drawVerticalLine: false, // Chỉ hiển thị lưới ngang
            horizontalInterval: 1000000, // Mỗi 1 triệu 1 đường
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1),
          ),

          // Cấu hình khung
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(color: Colors.black, width: 1),
              left: BorderSide(color: Colors.black, width: 1),
              top: BorderSide.none,
              right: BorderSide.none,
            ),
          ),

          // Tắt các hiệu ứng tương tác phức tạp
          lineTouchData: LineTouchData(enabled: true),
        ),
      ),
    );
  }
}
