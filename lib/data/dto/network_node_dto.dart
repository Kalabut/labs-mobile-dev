import 'package:lab1_counter/domain/models/network_node.dart';

class NetworkNodeDto {
  const NetworkNodeDto({
    required this.id,
    required this.name,
    required this.location,
    required this.ipAddress,
    required this.rssiDbm,
    required this.pingMs,
    required this.channelLoad,
    required this.clientsCount,
    required this.status,
  });

  factory NetworkNodeDto.fromJson(Map<String, dynamic> json) {
    return NetworkNodeDto(
      id: json['id'] as String,
      name: json['name'] as String,
      location: json['location'] as String,
      ipAddress: json['ipAddress'] as String,
      rssiDbm: (json['rssiDbm'] as num).toInt(),
      pingMs: (json['pingMs'] as num).toInt(),
      channelLoad: (json['channelLoad'] as num).toInt(),
      clientsCount: (json['clientsCount'] as num).toInt(),
      status: json['status'] as String,
    );
  }

  factory NetworkNodeDto.fromDomain(NetworkNode node) {
    return NetworkNodeDto(
      id: node.id,
      name: node.name,
      location: node.location,
      ipAddress: node.ipAddress,
      rssiDbm: node.rssiDbm,
      pingMs: node.pingMs,
      channelLoad: node.channelLoad,
      clientsCount: node.clientsCount,
      status: node.status.name,
    );
  }

  final String id;
  final String name;
  final String location;
  final String ipAddress;
  final int rssiDbm;
  final int pingMs;
  final int channelLoad;
  final int clientsCount;
  final String status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location,
    'ipAddress': ipAddress,
    'rssiDbm': rssiDbm,
    'pingMs': pingMs,
    'channelLoad': channelLoad,
    'clientsCount': clientsCount,
    'status': status,
  };

  NetworkNode toDomain() {
    final parsedStatus = NodeStatus.values.firstWhere(
      (s) => s.name == status,
      orElse: () => NodeStatus.offline,
    );
    return NetworkNode(
      id: id,
      name: name,
      location: location,
      ipAddress: ipAddress,
      rssiDbm: rssiDbm,
      pingMs: pingMs,
      channelLoad: channelLoad,
      clientsCount: clientsCount,
      status: parsedStatus,
    );
  }
}
