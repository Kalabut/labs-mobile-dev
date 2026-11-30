import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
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

  (String, Color) _mqttPresentation() {
    if (!isOnline) {
      return ('Мережа офлайн • MQTT зупинено', AppTheme.offline);
    }
    switch (mqttStatus) {
      case MqttServiceStatus.connected:
        if (isReceivingData && lastUpdatedAt != null) {
          return (
            'MQTT Live • оновлено ${_formatTime(lastUpdatedAt!)}',
            AppTheme.online,
          );
        }
        return ('Брокер підключено • очікування даних', AppTheme.warning);
      case MqttServiceStatus.connecting:
        return ('Підключення до MQTT-брокера...', AppTheme.warning);
      case MqttServiceStatus.error:
        return ('Помилка підключення до брокера', AppTheme.offline);
      case MqttServiceStatus.disconnected:
        return ('MQTT відключено', AppTheme.textSecondary);
    }
  }

  String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final (statusText, statusColor) = _mqttPresentation();
    final showReconnect =
        isOnline &&
        (mqttStatus == MqttServiceStatus.disconnected ||
            mqttStatus == MqttServiceStatus.error) &&
        onReconnect != null;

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
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$brokerHost • $topic',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (showReconnect)
                  IconButton(
                    tooltip: 'Перепідключитись до MQTT',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.refresh, size: 18),
                    onPressed: onReconnect,
                  ),
              ],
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
