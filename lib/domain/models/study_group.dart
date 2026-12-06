import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'campus_location.dart';
import 'geo_coordinate.dart';

enum GroupStatus { scheduled, active, ended }

/// A study group post. Immutable: to change one, make a copy with [copyWith].
///
/// Unlike the old model, this has no `fromDoc` or `toMap`. Turning Firestore
/// documents into models is the repository's job, so the domain layer
/// doesn't know Firebase exists.
@immutable
class StudyGroup {
  const StudyGroup({
    required this.id,
    required this.classCode,
    required this.title,
    required this.locationName,
    required this.startTime,
    required this.organizerId,
    required this.organizerName,
    this.location,
    this.details = '',
    this.memberIds = const [],
    this.status = GroupStatus.scheduled,
    this.checkInId,
    this.checkedInAt,
  });

  final String id;
  final String classCode;
  final String title;
  final String details;
  final String locationName;
  final GeoCoordinate? location;
  final DateTime startTime;
  final String organizerId;
  final String organizerName;
  final List<String> memberIds;
  final GroupStatus status;
  final String? checkInId;
  final DateTime? checkedInAt;

  bool get isCheckedIn => status == GroupStatus.active;
  bool get isEnded => status == GroupStatus.ended;
  bool isHostedBy(String? userId) => userId != null && userId == organizerId;
  bool hasMember(String? userId) =>
      userId != null && memberIds.contains(userId);

  /// "csci  567" and "CSCI 567" become the same class.
  static String normalizeClassCode(String raw) =>
      raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');

  StudyGroup copyWith({
    String? classCode,
    String? title,
    String? details,
    String? locationName,
    GeoCoordinate? location,
    DateTime? startTime,
    List<String>? memberIds,
    GroupStatus? status,
    String? checkInId,
    DateTime? checkedInAt,
  }) {
    return StudyGroup(
      id: id,
      classCode: classCode ?? this.classCode,
      title: title ?? this.title,
      details: details ?? this.details,
      locationName: locationName ?? this.locationName,
      location: location ?? this.location,
      startTime: startTime ?? this.startTime,
      organizerId: organizerId,
      organizerName: organizerName,
      memberIds: memberIds ?? this.memberIds,
      status: status ?? this.status,
      checkInId: checkInId ?? this.checkInId,
      checkedInAt: checkedInAt ?? this.checkedInAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is StudyGroup &&
      other.id == id &&
      other.classCode == classCode &&
      other.title == title &&
      other.details == details &&
      other.locationName == locationName &&
      other.location == location &&
      other.startTime == startTime &&
      other.organizerId == organizerId &&
      other.organizerName == organizerName &&
      listEquals(other.memberIds, memberIds) &&
      other.status == status &&
      other.checkInId == checkInId &&
      other.checkedInAt == checkedInAt;

  @override
  int get hashCode => Object.hash(
      id,
      classCode,
      title,
      details,
      locationName,
      location,
      startTime,
      organizerId,
      organizerName,
      Object.hashAll(memberIds),
      status,
      checkInId,
      checkedInAt);
}

/// What the create screen collects. The repository adds the id, organizer,
/// members and status when it saves.
@immutable
class StudyGroupDraft {
  const StudyGroupDraft({
    required this.classCode,
    required this.title,
    required this.details,
    required this.spot,
    required this.startTime,
  });

  final String classCode;
  final String title;
  final String details;
  final CampusLocation spot;
  final DateTime startTime;
}
