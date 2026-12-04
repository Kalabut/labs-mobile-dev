import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class MqttStatusFooter extends StatelessWidget {
  const MqttStatusFooter({
    required this.brokerHost,
    required this.topic,
    required this.mqttStatus,
    required this.isOnline,
    required this.isReceivingData,
    this.lastUpdatedAt,
    this.onReconnect,
    super.key,
  });

  final String brokerHost;
  final String topic;
  final MqttServiceStatus mqttStatus;
  final bool isOnline;
  final bool isReceivingData;
  final DateTime? lastUpdatedAt;
  final VoidCallback? onReconnect;

  (String, Color) _presentation() {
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

  String _formatTime(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:'
      '${t.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final (statusText, statusColor) = _presentation();
    final canReconnect =
        isOnline &&
        (mqttStatus == MqttServiceStatus.disconnected ||
            mqttStatus == MqttServiceStatus.error) &&
        onReconnect != null;

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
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
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: statusColor, fontWeight: FontWeight.w600),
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
        if (canReconnect)
          IconButton(
            tooltip: 'Перепідключитись до MQTT',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.refresh, size: 18),
            onPressed: onReconnect,
          ),
      ],
    );
  }
}
