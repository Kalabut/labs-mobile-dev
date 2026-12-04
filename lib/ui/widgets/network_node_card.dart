import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:lab1_counter/ui/widgets/node_card_parts.dart';
import 'package:material_ui/material_ui.dart';

class NetworkNodeCard extends StatelessWidget {
  const NetworkNodeCard({
    required this.node,
    this.isLive = false,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  final NetworkNode node;
  final bool isLive;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  Color get _statusColor => switch (node.status) {
    NodeStatus.online => AppTheme.online,
    NodeStatus.warning => AppTheme.warning,
    NodeStatus.offline => AppTheme.offline,
  };

  String get _statusLabel => switch (node.status) {
    NodeStatus.online => 'Online',
    NodeStatus.warning => 'Навантаження',
    NodeStatus.offline => 'Offline',
  };

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w600);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.router_outlined, color: _statusColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              node.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                            ),
                          ),
                          if (isLive) ...const [
                            SizedBox(width: 6),
                            LiveBadge(),
                          ],
                        ],
                      ),
                      Text(
                        '${node.location} • ${node.ipAddress}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                NodeStatusBadge(label: _statusLabel, color: _statusColor),
                if (onEdit != null || onDelete != null)
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    onSelected: (value) =>
                        value == 'edit' ? onEdit?.call() : onDelete?.call(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Редагувати')),
                      PopupMenuItem(value: 'delete', child: Text('Видалити')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TelemetryChip(icon: Icons.wifi, label: '${node.rssiDbm} dBm'),
                TelemetryChip(icon: Icons.speed, label: '${node.pingMs} мс'),
                TelemetryChip(
                  icon: Icons.bar_chart,
                  label: '${node.channelLoad}%',
                ),
                TelemetryChip(
                  icon: Icons.devices,
                  label: '${node.clientsCount}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
