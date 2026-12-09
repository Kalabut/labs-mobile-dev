import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/models/api_exception.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/domain/repositories/i_network_node_repository.dart';
import 'package:lab1_counter/logic/nodes/nodes_state.dart';

class NodesCubit extends Cubit<NodesState> {
  NodesCubit({required this._nodeRepository}) : super(const NodesInitial());

  final INetworkNodeRepository _nodeRepository;

  Future<void> loadNodes({bool showLoading = true}) async {
    final previous = state;
    if (showLoading || previous is! NodesLoaded) {
      _safeEmit(const NodesLoading());
    }

    try {
      final nodes = await _nodeRepository.getNodes();
      _safeEmit(NodesLoaded(nodes: List.unmodifiable(nodes)));
    } on Exception catch (error) {
      final message = _extractMessage(error);
      if (previous is NodesLoaded && !showLoading) {
        _safeEmit(
          previous.copyWith(
            isSubmitting: false,
            actionError: message,
            errorCounter: previous.errorCounter + 1,
          ),
        );
      } else {
        _safeEmit(NodesError(message));
      }
    }
  }

  Future<bool> addNode(NetworkNode node) =>
      _runMutation(() => _nodeRepository.addNode(node));

  Future<bool> updateNode(NetworkNode node) =>
      _runMutation(() => _nodeRepository.updateNode(node));

  Future<bool> deleteNode(String id) =>
      _runMutation(() => _nodeRepository.deleteNode(id));

  void reset() => _safeEmit(const NodesInitial());

  Future<bool> _runMutation(Future<void> Function() action) async {
    final current = state;
    if (current is NodesLoaded) {
      _safeEmit(current.copyWith(isSubmitting: true, clearError: true));
    }

    try {
      await action();
      final nodes = await _nodeRepository.getNodes();
      _safeEmit(NodesLoaded(nodes: List.unmodifiable(nodes)));
      return true;
    } on Exception catch (error) {
      final message = _extractMessage(error);
      if (current is NodesLoaded) {
        _safeEmit(
          current.copyWith(
            isSubmitting: false,
            actionError: message,
            errorCounter: current.errorCounter + 1,
          ),
        );
      } else {
        _safeEmit(NodesError(message));
      }
      return false;
    }
  }

  String _extractMessage(Exception error) {
    if (error is ApiException) {
      return error.message;
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _safeEmit(NodesState nextState) {
    if (!isClosed) {
      emit(nextState);
    }
  }
}
