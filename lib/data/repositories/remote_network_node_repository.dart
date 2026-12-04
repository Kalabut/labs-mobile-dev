import 'package:lab1_counter/data/dto/network_node_dto.dart';
import 'package:lab1_counter/data/repositories/local_network_node_repository.dart';
import 'package:lab1_counter/data/services/api_client.dart';
import 'package:lab1_counter/domain/models/api_exception.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/domain/repositories/i_network_node_repository.dart';

class RemoteNetworkNodeRepository implements INetworkNodeRepository {
  RemoteNetworkNodeRepository({
    required this._apiClient,
    required this._localCache,
  });

  final ApiClient _apiClient;
  final LocalNetworkNodeRepository _localCache;

  @override
  Future<List<NetworkNode>> getNodes() async {
    try {
      final data = await _apiClient.get('/nodes') as List<dynamic>;
      final nodes = data
          .map(
            (item) =>
                NetworkNodeDto.fromJson(item as Map<String, dynamic>)
                    .toDomain(),
          )
          .toList();
      await _localCache.cacheNodes(nodes);
      return nodes;
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final cached = await _localCache.getCachedNodes();
        if (cached != null) {
          return cached;
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> addNode(NetworkNode node) async {
    final dto = NetworkNodeDto.fromDomain(node);
    final data = await _apiClient.post('/nodes', data: dto.toJson());
    final created = NetworkNodeDto.fromJson(data as Map<String, dynamic>)
        .toDomain();
    await _localCache.addNode(created);
  }

  @override
  Future<void> updateNode(NetworkNode node) async {
    final dto = NetworkNodeDto.fromDomain(node);
    final data = await _apiClient.put('/nodes/${node.id}', data: dto.toJson());
    final updated = NetworkNodeDto.fromJson(data as Map<String, dynamic>)
        .toDomain();
    await _localCache.updateNode(updated);
  }

  @override
  Future<void> deleteNode(String id) async {
    await _apiClient.delete('/nodes/$id');
    await _localCache.deleteNode(id);
  }
}
