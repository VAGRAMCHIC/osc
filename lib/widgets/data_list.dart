import 'package:flutter/material.dart';
import 'package:osc/models/data_point.dart';

class DataList extends StatelessWidget {
  final List<DataPoint> dataPoints;

  const DataList({super.key, required this.dataPoints});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Последние измерения:', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Expanded(
          child: ListView.builder(
            itemCount: dataPoints.length,
            itemBuilder: (context, index) {
              final point = dataPoints[index];
              return ListTile(
                dense: true,
                title: Text('${point.voltage.toStringAsFixed(3)} В'),
                subtitle: Text(DateTime.fromMillisecondsSinceEpoch((point.timestamp * 1000).toInt()).toLocal().toString()),
                trailing: Text('${point.voltage > 0 ? "+" : ""}${point.voltage.toStringAsFixed(2)}'),
              );
            },
          ),
        ),
      ],
    );
  }
}
