class SocialStoryPage {
  final int pageNumber;
  final String text;
  final String? imagePath;
  final String? imageUrl;

  const SocialStoryPage({
    required this.pageNumber,
    required this.text,
    this.imagePath,
    this.imageUrl,
  });

  factory SocialStoryPage.fromMap(Map<String, dynamic> m) => SocialStoryPage(
        pageNumber: m['pageNumber'] as int,
        text: m['text'] as String,
        imagePath: m['imagePath'] as String?,
        imageUrl: m['imageUrl'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'pageNumber': pageNumber,
        'text': text,
        'imagePath': imagePath,
        'imageUrl': imageUrl,
      };
}

class SocialStory {
  final int id;
  final int profileId;
  final String title;
  final String? description;
  final List<SocialStoryPage> pages;
  final String? category;
  final DateTime createdAt;

  const SocialStory({
    required this.id,
    required this.profileId,
    required this.title,
    this.description,
    required this.pages,
    this.category,
    required this.createdAt,
  });

  SocialStory copyWith({
    String? title,
    String? description,
    List<SocialStoryPage>? pages,
    String? category,
  }) =>
      SocialStory(
        id: id,
        profileId: profileId,
        title: title ?? this.title,
        description: description ?? this.description,
        pages: pages ?? this.pages,
        category: category ?? this.category,
        createdAt: createdAt,
      );
}
