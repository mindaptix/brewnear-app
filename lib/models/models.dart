import 'package:flutter/material.dart';

import '../services/time_slots.dart';
import '../theme/app_theme.dart';

class Building {
  final int index;
  final String name;
  final int dist;
  final double? latitude;
  final double? longitude;

  const Building(
    this.index,
    this.name,
    this.dist, {
    this.latitude,
    this.longitude,
  });
}

class PastRole {
  final String title;
  final String company;

  const PastRole(this.title, this.company);
}

class Person {
  final String id;
  final String name;
  final String role;
  final String co;
  final int b;
  final int dist;
  final double ang;
  final List<dynamic>
  look; // [skinIdx, hairStyle, hairColorIdx, glasses, shirtIdx]
  final Map<String, bool> soc;
  final List<String> tags;
  final String bio;
  final List<PastRole> past;
  final int coffees;
  final bool open;
  final bool hasPhotoAsset;
  final String photoUrl;
  final bool verified;
  final bool online;

  /// Usernames by network ('li', 'ig', 'yt', 'fb'); empty while locked.
  final Map<String, String> socialLinks;

  const Person({
    required this.id,
    required this.name,
    required this.role,
    required this.co,
    required this.b,
    required this.dist,
    required this.ang,
    required this.look,
    required this.soc,
    required this.tags,
    required this.bio,
    required this.past,
    required this.coffees,
    required this.open,
    this.hasPhotoAsset = true,
    this.photoUrl = '',
    this.verified = false,
    this.online = false,
    this.socialLinks = const {},
  });

  String get firstName => name.split(' ').first;

  factory Person.fromJson(Map<String, dynamic> j) {
    final socRaw = j['soc'] is Map
        ? Map<String, dynamic>.from(j['soc'] as Map)
        : const <String, dynamic>{};
    final pastRaw = (j['past'] as List?) ?? const [];
    return Person(
      id: j['id'] as String,
      name: j['name'] as String? ?? 'Unknown',
      role: j['role'] as String? ?? 'Professional',
      co: j['co'] as String? ?? '',
      b: j['b'] as int? ?? 0,
      dist: (j['dist'] as num?)?.round() ?? unknownDistance,
      ang: (j['ang'] as num?)?.toDouble() ?? 0.0,
      look: (j['look'] as List?) ?? const [0, 'short', 0, 0, 0],
      soc: socRaw.map((k, v) => MapEntry(k, v == true)),
      tags: (j['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      bio: j['bio'] as String? ?? '',
      past: pastRaw
          .whereType<Map>()
          .map(
            (e) => PastRole(
              e['title']?.toString() ?? '',
              e['company']?.toString() ?? '',
            ),
          )
          .toList(),
      coffees: j['coffees'] as int? ?? 0,
      open: j['open'] as bool? ?? true,
      hasPhotoAsset: j['hasPhotoAsset'] as bool? ?? false,
      photoUrl: j['photoUrl'] as String? ?? '',
      verified: j['verified'] == true,
      online: j['online'] == true,
      socialLinks: j['socialLinks'] is Map
          ? {
              for (final (key, field) in const [
                ('li', 'linkedin'),
                ('ig', 'instagram'),
                ('yt', 'youtube'),
                ('fb', 'facebook'),
              ])
                key: (j['socialLinks'] as Map)[field]?.toString() ?? '',
            }
          : const {},
    );
  }
}

class Community {
  final String id;
  final String name;
  final int b;
  final String when;
  final int n;
  final List<String> mem;
  final String sc;
  final String about;

  const Community({
    required this.id,
    required this.name,
    required this.b,
    required this.when,
    required this.n,
    required this.mem,
    required this.sc,
    required this.about,
  });

  factory Community.fromJson(Map<String, dynamic> j) => Community(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    b: j['b'] as int? ?? 0,
    when: j['when'] as String? ?? '',
    n: j['n'] as int? ?? 0,
    mem: (j['mem'] as List? ?? const []).map((e) => e.toString()).toList(),
    sc: j['sc'] as String? ?? 'stage',
    about: j['about'] as String? ?? '',
  );
}

enum PostMediaType { image, video, scene }

class PostMedia {
  final PostMediaType type;
  final String? filePath;
  final String? assetPath;
  final String? scene;
  final String? durationLabel;

  const PostMedia({
    required this.type,
    this.filePath,
    this.assetPath,
    this.scene,
    this.durationLabel,
  });

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'filePath': filePath,
    'assetPath': assetPath,
    'scene': scene,
    'durationLabel': durationLabel,
  };

  factory PostMedia.fromJson(Map<String, dynamic> j) => PostMedia(
    type: PostMediaType.values.firstWhere(
      (e) => e.name == j['type'],
      orElse: () => PostMediaType.image,
    ),
    filePath: j['filePath'] as String?,
    assetPath: j['assetPath'] as String?,
    scene: j['scene'] as String?,
    durationLabel: j['durationLabel'] as String?,
  );
}

class PostItem {
  final String id;
  final String pid;
  final String authorName;
  final String authorRole;
  final String? t;
  final int? ts;
  final String text;
  final String? sc;
  final String? imgPath;
  final List<PostMedia> media;
  final int likes;
  final int cm;
  final String? comm;
  final bool authorVerified;

  const PostItem({
    required this.id,
    required this.pid,
    this.authorName = '',
    this.authorRole = '',
    this.t,
    this.ts,
    required this.text,
    this.sc,
    this.imgPath,
    this.media = const [],
    this.likes = 0,
    this.cm = 0,
    this.comm,
    this.authorVerified = false,
  });

  /// Posts get this kind of id until the server has them.
  bool get isUploading => id.startsWith('u');

  List<PostMedia> get resolvedMedia {
    if (media.isNotEmpty) return media;
    if (imgPath != null && imgPath!.isNotEmpty) {
      return [PostMedia(type: PostMediaType.image, filePath: imgPath)];
    }
    if (sc != null && sc!.isNotEmpty) {
      return [PostMedia(type: PostMediaType.scene, scene: sc)];
    }
    return const [];
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pid': pid,
    'authorName': authorName,
    'authorRole': authorRole,
    't': t,
    'ts': ts,
    'text': text,
    'sc': sc,
    'imgPath': imgPath,
    'media': media.map((m) => m.toJson()).toList(),
    'likes': likes,
    'cm': cm,
    'comm': comm,
    'authorVerified': authorVerified,
  };

  factory PostItem.fromJson(Map<String, dynamic> j) => PostItem(
    id: j['id'] as String,
    pid: j['pid'] as String,
    authorName: j['authorName'] as String? ?? '',
    authorRole: j['authorRole'] as String? ?? '',
    t: j['t'] as String?,
    ts: j['ts'] as int?,
    text: j['text'] as String? ?? '',
    sc: j['sc'] as String?,
    imgPath: j['imgPath'] as String?,
    media:
        (j['media'] as List?)
            ?.map((e) => PostMedia.fromJson(e as Map<String, dynamic>))
            .toList() ??
        const [],
    likes: j['likes'] as int? ?? 0,
    cm: j['cm'] as int? ?? 0,
    comm: j['comm'] as String?,
    authorVerified: j['authorVerified'] == true,
  );
}

enum MessageStatus { sent, sending, failed }

class ChatMessage {
  final String f; // 'me' or 'them'
  final String x;
  final String t;
  final int? ts;
  final bool read;
  final MessageStatus status;

  const ChatMessage({
    required this.f,
    required this.x,
    required this.t,
    this.ts,
    this.read = false,
    this.status = MessageStatus.sent,
  });

  /// The time on this phone's clock; the server text may be in another zone.
  String get timeText =>
      ts == null ? t : formatClock(DateTime.fromMillisecondsSinceEpoch(ts!));

  ChatMessage withStatus(MessageStatus status) =>
      ChatMessage(f: f, x: x, t: t, ts: ts, read: read, status: status);

  Map<String, dynamic> toJson() => {
    'f': f,
    'x': x,
    't': t,
    'ts': ts,
    'read': read,
    if (status != MessageStatus.sent) 'unsent': true,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    f: j['f'] as String,
    x: j['x'] as String,
    t: j['t'] as String? ?? '',
    ts: j['ts'] as int?,
    read: j['read'] == true,
    status: j['unsent'] == true ? MessageStatus.failed : MessageStatus.sent,
  );
}

class CommentItem {
  final String x;
  final int ts;
  final String pid;
  final String name;
  final String role;

  const CommentItem({
    required this.x,
    required this.ts,
    this.pid = '',
    this.name = '',
    this.role = '',
  });

  Map<String, dynamic> toJson() => {
    'x': x,
    'ts': ts,
    'pid': pid,
    'name': name,
    'role': role,
  };

  factory CommentItem.fromJson(Map<String, dynamic> j) => CommentItem(
    x: j['x'] as String,
    ts: j['ts'] as int,
    pid: j['pid'] as String? ?? '',
    name: j['name'] as String? ?? '',
    role: j['role'] as String? ?? '',
  );
}

class MeetKind {
  final String id;
  final String label;
  final String sub;
  final Color color;
  final Color bg;
  final IconData icon;

  const MeetKind(this.id, this.label, this.sub, this.color, this.bg, this.icon);
}

class UserProfile {
  String id;
  String name;
  String role;
  String co;
  String bio;
  String photoPath;
  int buildingIndex;
  String linkedin;
  String instagram;
  String youtube;
  String facebook;
  String email;
  bool emailVerified;
  bool openForCoffee;
  int coffees;

  UserProfile({
    this.id = '',
    this.name = '',
    this.role = '',
    this.co = '',
    this.bio = '',
    this.photoPath = '',
    this.buildingIndex = 0,
    this.linkedin = '',
    this.instagram = '',
    this.youtube = '',
    this.facebook = '',
    this.email = '',
    this.emailVerified = false,
    this.openForCoffee = true,
    this.coffees = 0,
  });

  String get firstName =>
      name.trim().isEmpty ? 'You' : name.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return '?';
    return parts.map((e) => e[0].toUpperCase()).join();
  }

  UserProfile copyWith({
    String? name,
    String? role,
    String? co,
    String? bio,
    String? photoPath,
    int? buildingIndex,
    String? linkedin,
    String? instagram,
    String? youtube,
    String? facebook,
    bool? emailVerified,
    bool? openForCoffee,
    int? coffees,
  }) => UserProfile(
    id: id,
    name: name ?? this.name,
    role: role ?? this.role,
    co: co ?? this.co,
    bio: bio ?? this.bio,
    photoPath: photoPath ?? this.photoPath,
    buildingIndex: buildingIndex ?? this.buildingIndex,
    linkedin: linkedin ?? this.linkedin,
    instagram: instagram ?? this.instagram,
    youtube: youtube ?? this.youtube,
    facebook: facebook ?? this.facebook,
    email: email,
    emailVerified: emailVerified ?? this.emailVerified,
    openForCoffee: openForCoffee ?? this.openForCoffee,
    coffees: coffees ?? this.coffees,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'role': role,
    'co': co,
    'bio': bio,
    'photoPath': photoPath,
    'buildingIndex': buildingIndex,
    'linkedin': linkedin,
    'instagram': instagram,
    'youtube': youtube,
    'facebook': facebook,
    'email': email,
    'emailVerified': emailVerified,
    'openForCoffee': openForCoffee,
    'coffees': coffees,
  };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    id: j['id'] as String? ?? '',
    name: j['name'] as String? ?? '',
    role: j['role'] as String? ?? '',
    co: j['co'] as String? ?? '',
    bio: j['bio'] as String? ?? '',
    photoPath: j['photoPath'] as String? ?? '',
    buildingIndex: j['buildingIndex'] as int? ?? 0,
    linkedin: j['linkedin'] as String? ?? '',
    instagram: j['instagram'] as String? ?? '',
    youtube: j['youtube'] as String? ?? '',
    facebook: j['facebook'] as String? ?? '',
    email: j['email'] as String? ?? '',
    emailVerified: j['emailVerified'] == true,
    openForCoffee: j['openForCoffee'] as bool? ?? true,
    coffees:
        ((j['stats'] is Map ? (j['stats'] as Map)['coffees'] : j['coffees'])
                as num?)
            ?.toInt() ??
        0,
  );
}

class AppNotificationData {
  final String personId;
  final String title;
  final String body;
  final VoidCallback? onTap;

  const AppNotificationData({
    required this.personId,
    required this.title,
    required this.body,
    this.onTap,
  });
}

List<Building> kBuildings = [];

void setBuildings(Iterable<Building> buildings) {
  kBuildings = List<Building>.unmodifiable(buildings);
}

Building buildingByIndex(int index) {
  for (final building in kBuildings) {
    if (building.index == index) return building;
  }
  return Building(index, 'Nearby', 0);
}

const List<MeetKind> kMeetKinds = [
  MeetKind(
    'coffee',
    'Coffee',
    '15 min, nearby café',
    AppColors.coffee,
    AppColors.coffeeBg,
    Icons.coffee_rounded,
  ),
  MeetKind(
    'chai',
    'Chai',
    'Tapri break downstairs',
    AppColors.chai,
    AppColors.chaiBg,
    Icons.eco_rounded,
  ),
  MeetKind(
    'lunch',
    'Lunch',
    '45 min together',
    AppColors.lunch,
    AppColors.lunchBg,
    Icons.restaurant_rounded,
  ),
  MeetKind(
    'walk',
    'Walk',
    '10 min stroll',
    AppColors.walk,
    AppColors.walkBg,
    Icons.directions_walk_rounded,
  ),
];

MeetKind kindById(String id) {
  return kMeetKinds.firstWhere(
    (k) => k.id == id,
    orElse: () => kMeetKinds.first,
  );
}

final Map<String, Person> _livePeople = {};

void setLivePeople(Iterable<Person> people) {
  _livePeople.addEntries(people.map((p) => MapEntry(p.id, p)));
}

void clearLivePeople() => _livePeople.clear();

Person? personById(String id) => _livePeople[id];

/// Used when either person has not set a location.
const int unknownDistance = -1;

/// Distances are approximate, because exact spots are never stored.
String formatDist(int d) {
  if (d < 0) return 'Distance unknown';
  return d < 1000 ? '~$d m' : '~${(d / 1000).toStringAsFixed(1)} km';
}

String formatAway(int d) =>
    d < 0 ? 'Distance unknown' : '${formatDist(d)} away';

String formatWalk(int d) =>
    d < 0 ? '' : '${(d / 80).round().clamp(1, 99)} min walk';

String formatAgo(int ts) {
  final s = (DateTime.now().millisecondsSinceEpoch - ts) / 1000;
  if (s < 60) return 'now';
  if (s < 3600) return '${(s / 60).floor()}m';
  if (s < 86400) return '${(s / 3600).floor()}h';
  return '${(s / 86400).floor()}d';
}

String greetingText() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

class BlockedPerson {
  final String id;
  final String name;
  final String role;

  const BlockedPerson(this.id, this.name, this.role);
}
