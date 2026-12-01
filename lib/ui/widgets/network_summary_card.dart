import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:lab1_counter/ui/widgets/mqtt_status_footer.dart';
import 'package:material_ui/material_ui.dart';

class NetworkSummaryCard extends StatelessWidget {
  const NetworkSummaryCard({
    required this.onlineCount,
    required this.totalCount,
    required this.avgPingMs,
    required this.totalClients,
    required this.brokerHost,
    required this.topic,
    required this.mqttStatus,
    required this.isOnline,
    required this.isReceivingData,
    this.lastUpdatedAt,
    this.onReconnect,
    super.key,
  });

  final int onlineCount;
  final int totalCount;
  final int avgPingMs;
  final int totalClients;
  final String brokerHost;
  final String topic;
  final MqttServiceStatus mqttStatus;
  final bool isOnline;
  final bool isReceivingData;
  final DateTime? lastUpdatedAt;
  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                _SummaryMetric(
                  label: 'Вузли онлайн',
                  value: '$onlineCount / $totalCount',
                  color: AppTheme.online,
                ),
                _SummaryMetric(
                  label: 'Середній пінг',
                  value: '$avgPingMs мс',
                  color: AppTheme.accent,
                ),
                _SummaryMetric(
                  label: 'Клієнти',
                  value: '$totalClients',
                  color: Colors.white,
                ),
              ],
            ),
            const Divider(height: 24),
            MqttStatusFooter(
              brokerHost: brokerHost,
              topic: topic,
              mqttStatus: mqttStatus,
              isOnline: isOnline,
              isReceivingData: isReceivingData,
              lastUpdatedAt: lastUpdatedAt,
              onReconnect: onReconnect,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
