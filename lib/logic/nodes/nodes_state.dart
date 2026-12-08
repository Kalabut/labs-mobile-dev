import 'package:equatable/equatable.dart';
import 'package:lab1_counter/domain/models/network_node.dart';

sealed class NodesState extends Equatable {
  const NodesState();

  @override
  List<Object?> get props => const [];
}

final class NodesInitial extends NodesState {
  const NodesInitial();
}

final class NodesLoading extends NodesState {
  const NodesLoading();
}

final class NodesLoaded extends NodesState {
  const NodesLoaded({
    required this.nodes,
    this.isSubmitting = false,
    this.actionError,
    this.errorCounter = 0,
  });

  final List<NetworkNode> nodes;
  final bool isSubmitting;
  final String? actionError;
  final int errorCounter;

  NodesLoaded copyWith({
    List<NetworkNode>? nodes,
    bool? isSubmitting,
    String? actionError,
    int? errorCounter,
    bool clearError = false,
  }) {
    return NodesLoaded(
      nodes: nodes ?? this.nodes,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      actionError: clearError ? null : (actionError ?? this.actionError),
      errorCounter: errorCounter ?? this.errorCounter,
    );
  }

  @override
  List<Object?> get props => [nodes, isSubmitting, actionError, errorCounter];
}

final class NodesError extends NodesState {
  const NodesError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
