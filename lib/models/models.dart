import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class Building {
  final int index;
  final String name;
  final int dist;

  const Building(this.index, this.name, this.dist);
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
  final int fl;
  final int dist;
  final double ang;
  final List<dynamic> look; // [skinIdx, hairStyle, hairColorIdx, glasses, shirtIdx]
  final Map<String, bool> soc;
  final List<String> tags;
  final String bio;
  final List<PastRole> past;
  final int coffees;
  final bool open;
  final bool hasPhotoAsset;

  const Person({
    required this.id,
    required this.name,
    required this.role,
    required this.co,
    required this.b,
    required this.fl,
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
  });

  String get firstName => name.split(' ').first;

  factory Person.fromJson(Map<String, dynamic> j) {
    final socRaw = j['soc'] is Map ? Map<String, dynamic>.from(j['soc'] as Map) : const <String, dynamic>{};
    final pastRaw = (j['past'] as List?) ?? const [];
    return Person(
      id: j['id'] as String,
      name: j['name'] as String? ?? 'Unknown',
      role: j['role'] as String? ?? 'Professional',
      co: j['co'] as String? ?? '',
      b: j['b'] as int? ?? 0,
      fl: j['fl'] as int? ?? 1,
      dist: j['dist'] as int? ?? 100,
      ang: (j['ang'] as num?)?.toDouble() ?? 0.0,
      look: (j['look'] as List?) ?? const [0, 'short', 0, 0, 0],
      soc: socRaw.map((k, v) => MapEntry(k, v == true)),
      tags: (j['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      bio: j['bio'] as String? ?? '',
      past: pastRaw
          .whereType<Map>()
          .map((e) => PastRole(e['title']?.toString() ?? '', e['company']?.toString() ?? ''))
          .toList(),
      coffees: j['coffees'] as int? ?? 0,
      open: j['open'] as bool? ?? true,
      hasPhotoAsset: j['hasPhotoAsset'] as bool? ?? true,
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
  final String? t;
  final int? ts;
  final String text;
  final String? sc;
  final String? imgPath;
  final List<PostMedia> media;
  final int likes;
  final int cm;
  final String? comm;

  const PostItem({
    required this.id,
    required this.pid,
    this.t,
    this.ts,
    required this.text,
    this.sc,
    this.imgPath,
    this.media = const [],
    this.likes = 0,
    this.cm = 0,
    this.comm,
  });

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
        't': t,
        'ts': ts,
        'text': text,
        'sc': sc,
        'imgPath': imgPath,
        'media': media.map((m) => m.toJson()).toList(),
        'likes': likes,
        'cm': cm,
        'comm': comm,
      };

  factory PostItem.fromJson(Map<String, dynamic> j) => PostItem(
        id: j['id'] as String,
        pid: j['pid'] as String,
        t: j['t'] as String?,
        ts: j['ts'] as int?,
        text: j['text'] as String? ?? '',
        sc: j['sc'] as String?,
        imgPath: j['imgPath'] as String?,
        media: (j['media'] as List?)
                ?.map((e) => PostMedia.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        likes: j['likes'] as int? ?? 0,
        cm: j['cm'] as int? ?? 0,
        comm: j['comm'] as String?,
      );
}

class ChatMessage {
  final String f; // 'me' or 'them'
  final String x;
  final String t;

  const ChatMessage({required this.f, required this.x, required this.t});

  Map<String, dynamic> toJson() => {'f': f, 'x': x, 't': t};

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        f: j['f'] as String,
        x: j['x'] as String,
        t: j['t'] as String,
      );
}

class CommentItem {
  final String x;
  final int ts;

  const CommentItem({required this.x, required this.ts});

  Map<String, dynamic> toJson() => {'x': x, 'ts': ts};

  factory CommentItem.fromJson(Map<String, dynamic> j) => CommentItem(
        x: j['x'] as String,
        ts: j['ts'] as int,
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

  UserProfile({
    this.name = 'Kartik Setia',
    this.role = 'Founder',
    this.co = 'Mindaptix',
    this.bio = '',
    this.photoPath = '',
    this.buildingIndex = 0,
    this.linkedin = 'kartiksetia',
    this.instagram = 'androidwithkartik',
    this.youtube = '@AndroidWithKartik',
    this.facebook = '',
  });

  String get firstName => name.trim().isEmpty ? 'You' : name.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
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
  }) =>
      UserProfile(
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
      );

  Map<String, dynamic> toJson() => {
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
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String? ?? 'Kartik Setia',
        role: j['role'] as String? ?? 'Founder',
        co: j['co'] as String? ?? 'Mindaptix',
        bio: j['bio'] as String? ?? '',
        photoPath: j['photoPath'] as String? ?? '',
        buildingIndex: j['buildingIndex'] as int? ?? 0,
        linkedin: j['linkedin'] as String? ?? 'kartiksetia',
        instagram: j['instagram'] as String? ?? 'androidwithkartik',
        youtube: j['youtube'] as String? ?? '@AndroidWithKartik',
        facebook: j['facebook'] as String? ?? '',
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

// ─── Sample Data (exact parity with index.html) ───

const List<Building> kBuildings = [
  Building(0, 'Vista Business Tower', 0),
  Building(1, 'Skyline Plaza', 140),
  Building(2, 'Orion Business Park', 320),
  Building(3, 'Cyber Hub Block C', 520),
  Building(4, 'Galaxy Park Tower B', 780),
];

const List<Person> kPeople = [
  Person(
    id: 'p0',
    name: 'Riya Malhotra',
    role: 'Product Manager',
    co: 'Finlo Payments',
    b: 0,
    fl: 12,
    dist: 40,
    ang: 300,
    look: [0, 'long', 1, 0, 0],
    soc: {'li': true, 'ig': true},
    tags: ['Fintech', 'User research', 'Treks'],
    bio: 'Building payments for small shops. Happy to talk product, research or weekend treks in the hills.',
    past: [PastRole('Associate PM', 'Paytrail')],
    coffees: 42,
    open: true,
    hasPhotoAsset: true,
  ),
  Person(
    id: 'p1',
    name: 'Arjun Mehta',
    role: 'Co-founder and CEO',
    co: 'Kraftly',
    b: 1,
    fl: 4,
    dist: 140,
    ang: 20,
    look: [1, 'short', 0, 0, 2],
    soc: {'li': true, 'ig': true, 'yt': true, 'fb': true},
    tags: ['D2C', 'Fundraising', 'Hiring'],
    bio: 'Bootstrapping a home decor brand from a tiny desk on the 4th floor. Swap notes on hiring and fundraising anytime.',
    past: [PastRole('Category lead', 'ShopKart')],
    coffees: 118,
    open: true,
    hasPhotoAsset: true,
  ),
  Person(
    id: 'p2',
    name: 'Sneha Iyer',
    role: 'Senior Software Engineer',
    co: 'CloudNest',
    b: 1,
    fl: 9,
    dist: 176,
    ang: 140,
    look: [2, 'bun', 0, 1, 3],
    soc: {'li': true, 'ig': true},
    tags: ['Go', 'Kubernetes', 'Badminton'],
    bio: 'Backend and Kubernetes by day, badminton after 7. Always looking for a doubles partner.',
    past: [PastRole('SDE 2', 'ByteForge')],
    coffees: 36,
    open: false,
    hasPhotoAsset: true,
  ),
  Person(
    id: 'p3',
    name: 'Kabir Singh',
    role: 'Regional Sales Head',
    co: 'Brightline Insurance',
    b: 2,
    fl: 7,
    dist: 340,
    ang: 215,
    look: [3, 'short', 3, 0, 5],
    soc: {'li': true, 'fb': true},
    tags: ['B2B sales', 'Leadership', 'Chai'],
    bio: 'B2B sales across North India. Always up for cutting chai and a good story.',
    past: [PastRole('Sales manager', 'SecureLife')],
    coffees: 77,
    open: true,
    hasPhotoAsset: true,
  ),
  Person(
    id: 'p4',
    name: 'Ananya Rao',
    role: 'UX Designer',
    co: 'Pixelmint Studio',
    b: 0,
    fl: 15,
    dist: 52,
    ang: 190,
    look: [4, 'long', 2, 0, 4],
    soc: {'li': true, 'ig': true, 'yt': true},
    tags: ['Figma', 'Design systems', 'Portfolios'],
    bio: 'Design systems and portfolio reviews. Ask me about Figma tricks over a cold coffee after 5.',
    past: [PastRole('Visual designer', 'Adhoc Labs')],
    coffees: 64,
    open: true,
    hasPhotoAsset: true,
  ),
  Person(
    id: 'p5',
    name: 'Vikram Bansal',
    role: 'Finance Controller',
    co: 'Northstar Logistics',
    b: 3,
    fl: 3,
    dist: 560,
    ang: 95,
    look: [1, 'side', 4, 1, 5],
    soc: {'li': true},
    tags: ['FP&A', 'Taxation', 'Startups'],
    bio: 'CA by training. Can help with your first budget model or investor deck numbers.',
    past: [PastRole('Senior associate', 'KPM & Co')],
    coffees: 29,
    open: false,
    hasPhotoAsset: false, // Drawn portrait in index.html
  ),
  Person(
    id: 'p6',
    name: 'Meera Kapoor',
    role: 'HR Business Partner',
    co: 'Talentra',
    b: 2,
    fl: 11,
    dist: 330,
    ang: 250,
    look: [0, 'bun', 4, 0, 1],
    soc: {'li': true, 'ig': true},
    tags: ['Hiring', 'Careers', 'Referrals'],
    bio: 'Hiring and career chats. Open to referring good people in the neighbourhood.',
    past: [PastRole('Talent lead', 'Workwise')],
    coffees: 91,
    open: true,
    hasPhotoAsset: true,
  ),
  Person(
    id: 'p7',
    name: 'Rohan Das',
    role: 'Founder',
    co: 'Stackpe',
    b: 4,
    fl: 6,
    dist: 790,
    ang: 330,
    look: [2, 'side', 1, 0, 6],
    soc: {'li': true, 'ig': true, 'yt': true},
    tags: ['AI products', 'GTM', 'Co-founder search'],
    bio: 'Building AI tools for small businesses. Looking for a technical co-founder.',
    past: [PastRole('Product lead', 'Zestly')],
    coffees: 55,
    open: true,
    hasPhotoAsset: true,
  ),
];

const List<Community> kCommunities = [
  Community(
    id: 'c0',
    name: 'Vista Tower Founders Circle',
    b: 0,
    when: '1st Friday, 9 AM · Ground floor café',
    n: 48,
    mem: ['p1', 'p7', 'p0', 'p4'],
    sc: 'stage',
    about: 'Breakfast for founders in Vista Business Tower and the towers around it. No pitches, just honest notes.',
  ),
  Community(
    id: 'c1',
    name: 'Product and Design Folks',
    b: 0,
    when: 'Alt. Wednesdays, 6 PM',
    n: 96,
    mem: ['p4', 'p0', 'p2'],
    sc: 'desk',
    about: 'Portfolio reviews, product teardowns and design crits over coffee.',
  ),
  Community(
    id: 'c2',
    name: 'Lunch Walkers',
    b: 1,
    when: 'Weekdays, 1:45 PM · Skyline Plaza gate',
    n: 64,
    mem: ['p2', 'p3', 'p6', 'p0'],
    sc: 'sky',
    about: 'A 15 minute walk after lunch. Good for your steps and your network.',
  ),
  Community(
    id: 'c3',
    name: 'Cyber Hub Tech Talks',
    b: 3,
    when: 'Thursdays, 7 PM · Block C atrium',
    n: 212,
    mem: ['p2', 'p5', 'p7'],
    sc: 'stage',
    about: 'Lightning talks by engineers from the block. Pizza is on whoever presents.',
  ),
];

const List<PostItem> kSamplePosts = [
  PostItem(
    id: 'f0',
    pid: 'p1',
    t: '35m',
    text: 'We just crossed 10,000 orders at Kraftly! Started from a tiny desk on the 4th floor of Skyline Plaza. Thank you to everyone in the building who tested our first samples.',
    sc: 'cake',
    media: [
      PostMedia(type: PostMediaType.scene, scene: 'cake'),
      PostMedia(type: PostMediaType.image, assetPath: 'assets/photos/p1.jpg'),
      PostMedia(type: PostMediaType.video, scene: 'desk', durationLabel: '0:18'),
    ],
    likes: 184,
    cm: 22,
  ),
  PostItem(
    id: 'f1',
    pid: 'p2',
    t: '2h',
    text: 'Gave my first talk on scaling Kubernetes at Cyber Hub Tech Talks last night. Slides are on my LinkedIn.',
    sc: 'stage',
    media: [
      PostMedia(type: PostMediaType.scene, scene: 'stage'),
      PostMedia(type: PostMediaType.video, scene: 'stage', durationLabel: '0:42'),
      PostMedia(type: PostMediaType.image, assetPath: 'assets/photos/p2.jpg'),
    ],
    likes: 96,
    cm: 9,
    comm: 'c3',
  ),
  PostItem(
    id: 'f2',
    pid: 'p4',
    t: '4h',
    text: 'Workspace for today. Redesigning onboarding for a fintech app, and the window seat is helping.',
    sc: 'desk',
    media: [
      PostMedia(type: PostMediaType.scene, scene: 'desk'),
      PostMedia(type: PostMediaType.image, assetPath: 'assets/photos/p4.jpg'),
      PostMedia(type: PostMediaType.video, scene: 'cafe', durationLabel: '0:15'),
    ],
    likes: 71,
    cm: 5,
    comm: 'c1',
  ),
];

const List<MeetKind> kMeetKinds = [
  MeetKind('coffee', 'Coffee', '15 min, nearby café', AppColors.coffee, AppColors.coffeeBg, Icons.coffee_rounded),
  MeetKind('chai', 'Chai', 'Tapri break downstairs', AppColors.chai, AppColors.chaiBg, Icons.eco_rounded),
  MeetKind('lunch', 'Lunch', '45 min together', AppColors.lunch, AppColors.lunchBg, Icons.restaurant_rounded),
  MeetKind('walk', 'Walk', '10 min stroll', AppColors.walk, AppColors.walkBg, Icons.directions_walk_rounded),
];

const List<String> kTimeSlots = [
  'Today 4:30 PM',
  'Today 6:00 PM',
  'Tomorrow 11 AM',
  'Tomorrow 1 PM',
];

MeetKind kindById(String id) {
  return kMeetKinds.firstWhere((k) => k.id == id, orElse: () => kMeetKinds.first);
}

Person? personById(String id) {
  for (final p in kPeople) {
    if (p.id == id) return p;
  }
  return null;
}

String formatDist(int d) => d < 1000 ? '$d m' : '${(d / 1000).toStringAsFixed(1)} km';

String formatWalk(int d) => '${(d / 80).round().clamp(1, 99)} min walk';

String formatAgo(int ts) {
  final s = (DateTime.now().millisecondsSinceEpoch - ts) / 1000;
  if (s < 60) return 'now';
  if (s < 3600) return '${(s / 60).floor()}m';
  if (s < 86400) return '${(s / 3600).floor()}h';
  return '${(s / 86400).floor()}d';
}

String nowTimeFormatted() {
  final now = DateTime.now();
  final h = now.hour % 12 == 0 ? 12 : now.hour % 12;
  final m = now.minute.toString().padLeft(2, '0');
  final ap = now.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $ap';
}

String greetingText() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}
