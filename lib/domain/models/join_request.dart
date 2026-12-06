import 'package:flutter/foundation.dart' show immutable;

enum JoinStatus { pending, accepted, declined }

/// A student's request to join a group. One per student per group.
@immutable
class JoinRequest {
  const JoinRequest({
    required this.userId,
    required this.userName,
    required this.status,
    this.createdAt,
  });

  final String userId;
  final String userName;
  final JoinStatus status;
  final DateTime? createdAt;

  bool get isPending => status == JoinStatus.pending;
  bool get isAccepted => status == JoinStatus.accepted;
  bool get isDeclined => status == JoinStatus.declined;

  @override
  bool operator ==(Object other) =>
      other is JoinRequest &&
      other.userId == userId &&
      other.userName == userName &&
      other.status == status &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(userId, userName, status, createdAt);
}
