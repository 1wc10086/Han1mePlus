class VideoCard {
  const VideoCard({
    required this.id,
    required this.title,
    required this.coverUrl,
    this.duration,
    this.views,
    this.rating,
    this.artist,
    this.uploadTime,
    this.artistQuery,
  });

  final String id;
  final String title;
  final String coverUrl;
  final String? duration;
  final String? views;
  final String? rating;
  final String? artist;
  final String? uploadTime;
  final String? artistQuery;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'coverUrl': coverUrl, 'duration': duration, 'views': views, 'rating': rating, 'artist': artist, 'uploadTime': uploadTime, 'artistQuery': artistQuery};
  factory VideoCard.fromJson(Map<String, dynamic> json) => VideoCard(id: json['id'] as String? ?? '', title: json['title'] as String? ?? '', coverUrl: json['coverUrl'] as String? ?? '', duration: json['duration'] as String?, views: json['views'] as String?, rating: json['rating'] as String?, artist: json['artist'] as String?, uploadTime: json['uploadTime'] as String?, artistQuery: json['artistQuery'] as String?);
}

class HomeSection {
  const HomeSection({required this.title, required this.videos, this.moreUrl, this.isFeatured = false});

  final String title;
  final List<VideoCard> videos;
  final String? moreUrl;
  final bool isFeatured;

  Map<String, dynamic> toJson() => {'title': title, 'videos': videos.map((video) => video.toJson()).toList(), 'moreUrl': moreUrl, 'isFeatured': isFeatured};
  factory HomeSection.fromJson(Map<String, dynamic> json) => HomeSection(title: json['title'] as String? ?? '', videos: ((json['videos'] as List?) ?? const []).whereType<Map>().map((item) => VideoCard.fromJson(Map<String, dynamic>.from(item))).toList(), moreUrl: json['moreUrl'] as String?, isFeatured: json['isFeatured'] == true);
}

class HomeFeed {
  const HomeFeed({required this.sections, this.featured});

  final VideoCard? featured;
  final List<HomeSection> sections;

  Map<String, dynamic> toJson() => {'featured': featured?.toJson(), 'sections': sections.map((section) => section.toJson()).toList()};
  factory HomeFeed.fromJson(Map<String, dynamic> json) => HomeFeed(featured: json['featured'] is Map ? VideoCard.fromJson(Map<String, dynamic>.from(json['featured'] as Map)) : null, sections: ((json['sections'] as List?) ?? const []).whereType<Map>().map((item) => HomeSection.fromJson(Map<String, dynamic>.from(item))).toList());
}

class PreviewItem {
  const PreviewItem({
    required this.id,
    required this.title,
    required this.coverUrl,
    this.videoTitle,
    this.brand,
    this.releaseDate,
    this.description,
    this.tags = const [],
    this.previewImages = const [],
  });

  final String id;
  final String title;
  final String coverUrl;
  final String? videoTitle;
  final String? brand;
  final String? releaseDate;
  final String? description;
  final List<String> tags;
  final List<String> previewImages;
}

class PreviewFeed {
  const PreviewFeed({required this.title, required this.description, required this.items, this.coverUrl});

  final String title;
  final String description;
  final String? coverUrl;
  final List<PreviewItem> items;
}

class VideoTag {
  const VideoTag({required this.name, this.count, this.href});

  final String name;
  final int? count;
  final String? href;
}

class VideoSource {
  const VideoSource({required this.quality, required this.url, this.type});

  final String quality;
  final String url;
  final String? type;
}

class VideoVersion {
  const VideoVersion({required this.key, required this.title, this.durationText, required this.sources});

  final String key;
  final String title;
  final String? durationText;
  final List<VideoSource> sources;

  String get label => durationText == null || durationText!.isEmpty ? title : '$title ($durationText)';
}

Duration? parseVideoDuration(String? value) {
  final parts = value?.trim().split(':') ?? const <String>[];
  if (parts.length < 2 || parts.length > 3) return null;
  final numbers = <int>[];
  for (final part in parts) {
    final number = int.tryParse(part.trim());
    if (number == null || number < 0) return null;
    numbers.add(number);
  }
  var seconds = 0;
  for (final number in numbers) {
    seconds = seconds * 60 + number;
  }
  return seconds <= 0 ? null : Duration(seconds: seconds);
}

class VideoDetail {
  const VideoDetail({
    required this.id,
    required this.title,
    required this.sources,
    required this.tags,
    required this.playlist,
    required this.related,
    this.coverUrl,
    this.duration,
    this.artist,
    this.artistId,
    this.artistAvatarUrl,
    this.uploader,
    this.uploaderAvatarUrl,
    this.genre,
    this.views,
    this.rating,
    this.uploadDate,
    this.captionTitle,
    this.description,
    this.downloadUrl,
    this.csrfToken,
    this.currentUserId,
    this.subscriptionUserId,
    this.commentCount,
    this.versions = const [],
    this.activeVersionKey,
  });

  final String id;
  final String title;
  final String? coverUrl;
  final String? duration;
  final String? artist;
  final String? artistId;
  final String? artistAvatarUrl;
  final String? uploader;
  final String? uploaderAvatarUrl;
  final String? genre;
  final String? views;
  final String? rating;
  final String? uploadDate;
  final String? captionTitle;
  final String? description;
  final String? downloadUrl;
  final String? csrfToken;
  final String? currentUserId;
  final String? subscriptionUserId;
  final int? commentCount;
  final List<VideoTag> tags;
  final List<VideoSource> sources;
  final List<VideoVersion> versions;
  final String? activeVersionKey;
  final List<VideoCard> playlist;
  final List<VideoCard> related;

  VideoDetail withSources(List<VideoSource> value) => VideoDetail(
        id: id,
        title: title,
        sources: value,
        tags: tags,
        playlist: playlist,
        related: related,
        coverUrl: coverUrl,
        duration: duration,
        artist: artist,
        artistId: artistId,
        artistAvatarUrl: artistAvatarUrl,
        uploader: uploader,
        uploaderAvatarUrl: uploaderAvatarUrl,
        genre: genre,
        views: views,
        rating: rating,
        uploadDate: uploadDate,
        captionTitle: captionTitle,
        description: description,
        downloadUrl: downloadUrl,
        csrfToken: csrfToken,
        currentUserId: currentUserId,
        subscriptionUserId: subscriptionUserId,
        commentCount: commentCount,
        versions: versions,
        activeVersionKey: activeVersionKey,
      );
}

class Comment {
  const Comment({required this.id, required this.username, required this.content, this.avatarUrl, this.timeAgo, this.likeCount, this.replyCount, this.hasMoreReplies = false, this.foreignId, this.likeUserId, this.likesCount, this.likesSum, this.liked = false, this.disliked = false, this.reportableId, this.reportableType});
  final String id;
  final String username;
  final String content;
  final String? avatarUrl;
  final String? timeAgo;
  final String? likeCount;
  final int? replyCount;
  final bool hasMoreReplies;
  final String? foreignId;
  final String? likeUserId;
  final int? likesCount;
  final int? likesSum;
  final bool liked;
  final bool disliked;
  final String? reportableId;
  final String? reportableType;
}

class CommentPage {
  const CommentPage({required this.comments, this.totalCount, this.csrfToken, this.currentUserId, this.hasMore = false, this.nextOffset});
  final List<Comment> comments;
  final String? totalCount;
  final String? csrfToken;
  final String? currentUserId;
  final bool hasMore;
  final int? nextOffset;
}
