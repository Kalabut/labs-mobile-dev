import 'package:lab1_counter/data/services/realtime_monitor.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:lab1_counter/ui/widgets/network_node_card.dart';
import 'package:lab1_counter/ui/widgets/network_summary_card.dart';
import 'package:material_ui/material_ui.dart';

class DashboardContent extends StatelessWidget {
  const DashboardContent({
    required this.nodes,
    required this.monitor,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  static const _gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
    mainAxisExtent: 142,
  );

  final List<NetworkNode> nodes;
  final RealtimeMonitor monitor;
  final Future<void> Function() onRefresh;
  final void Function(NetworkNode) onEdit;
  final void Function(NetworkNode) onDelete;

  @override
  Widget build(BuildContext context) {
    final onlineNodes = nodes
        .where((n) => n.status != NodeStatus.offline)
        .toList();
    final totalClients = nodes.fold<int>(0, (s, n) => s + n.clientsCount);
    final avgPing = onlineNodes.isEmpty
        ? 0
        : onlineNodes.fold<int>(0, (s, n) => s + n.pingMs) ~/
              onlineNodes.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 600;
        final double padding = isTablet ? 24 : 16;

        return RefreshIndicator(
          onRefresh: onRefresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NetworkSummaryCard(
                  onlineCount: onlineNodes.length,
                  totalCount: nodes.length,
                  avgPingMs: avgPing,
                  totalClients: totalClients,
                  brokerHost: monitor.brokerHost,
                  topic: monitor.topic,
                  mqttStatus: monitor.mqttStatus,
                  isOnline: monitor.isOnline,
                  isReceivingData: monitor.isReceivingData,
                  lastUpdatedAt: monitor.lastTelemetryAt,
                  onReconnect: monitor.reconnectMqtt,
                ),
                const SizedBox(height: 20),
                Text(
                  'Мережеві вузли (${nodes.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                if (isTablet)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: nodes.length,
                    gridDelegate: _gridDelegate,
                    itemBuilder: (_, i) => _buildCard(nodes[i], i == 0),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: nodes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _buildCard(nodes[i], i == 0),
                  ),
                const SizedBox(height: 72),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(NetworkNode node, bool isFirst) {
    return NetworkNodeCard(
      node: node,
      isLive: monitor.isNodeLive(node.id, isFirst: isFirst),
      onEdit: () => onEdit(node),
      onDelete: () => onDelete(node),
    );
  }
}
