import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../profiles/presentation/providers/profiles_provider.dart';
import '../../../tts/data/tts_service.dart';
import '../../domain/entities/social_story.dart';

// ── Repository (SharedPreferences-backed, no extra DB table needed) ──────────

class _SocialStoriesRepo {
  static const _key = 'social_stories_v1';

  Future<List<SocialStory>> getByProfile(int profileId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return _defaultStories(profileId);
    final list = jsonDecode(raw) as List<dynamic>;
    final stored = list
        .map((m) => _fromMap(m as Map<String, dynamic>))
        .where((s) => s.profileId == profileId)
        .toList();
    return stored.isEmpty ? _defaultStories(profileId) : stored;
  }

  Future<void> save(List<SocialStory> stories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(stories.map(_toMap).toList()));
  }

  static SocialStory _fromMap(Map<String, dynamic> m) => SocialStory(
        id: m['id'] as int,
        profileId: m['profileId'] as int,
        title: m['title'] as String,
        description: m['description'] as String?,
        category: m['category'] as String?,
        pages: (m['pages'] as List<dynamic>)
            .map((p) => SocialStoryPage.fromMap(p as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
      );

  static Map<String, dynamic> _toMap(SocialStory s) => {
        'id': s.id,
        'profileId': s.profileId,
        'title': s.title,
        'description': s.description,
        'category': s.category,
        'pages': s.pages.map((p) => p.toMap()).toList(),
        'createdAt': s.createdAt.millisecondsSinceEpoch,
      };

  List<SocialStory> _defaultStories(int profileId) => [
        SocialStory(
          id: 1,
          profileId: profileId,
          title: 'Going to the shops',
          description: 'What to expect at the supermarket',
          category: 'Community',
          pages: [
            const SocialStoryPage(
              pageNumber: 1,
              text: 'Sometimes I need to go to the shops with my family.',
            ),
            const SocialStoryPage(
              pageNumber: 2,
              text: 'The shops can be busy and noisy. That is okay.',
            ),
            const SocialStoryPage(
              pageNumber: 3,
              text: 'I can use my AAC device to ask for what I need.',
            ),
            const SocialStoryPage(
              pageNumber: 4,
              text: 'When I am done, we will go home. I did a great job!',
            ),
          ],
          createdAt: DateTime(2024, 1, 1),
        ),
        SocialStory(
          id: 2,
          profileId: profileId,
          title: 'Meeting new people',
          description: 'How to greet and talk to new friends',
          category: 'Social',
          pages: [
            const SocialStoryPage(
              pageNumber: 1,
              text: 'Sometimes I meet new people. It is okay to feel nervous.',
            ),
            const SocialStoryPage(
              pageNumber: 2,
              text: 'I can say hello and tell them my name.',
            ),
            const SocialStoryPage(
              pageNumber: 3,
              text: 'If I feel overwhelmed, I can take a break.',
            ),
          ],
          createdAt: DateTime(2024, 1, 2),
        ),
      ];
}

// ── Provider ─────────────────────────────────────────────────────────────────

final _storiesProvider =
    AsyncNotifierProvider<_StoriesNotifier, List<SocialStory>>(
  _StoriesNotifier.new,
);

class _StoriesNotifier extends AsyncNotifier<List<SocialStory>> {
  final _repo = _SocialStoriesRepo();

  @override
  Future<List<SocialStory>> build() async {
    final profile = ref.watch(activeProfileProvider).valueOrNull;
    if (profile == null) return [];
    return _repo.getByProfile(profile.id);
  }

  Future<void> add(SocialStory story) async {
    final current = state.valueOrNull ?? [];
    final updated = [...current, story];
    state = AsyncData(updated);
    await _repo.save(updated);
  }

  Future<void> delete(int id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.where((s) => s.id != id).toList();
    state = AsyncData(updated);
    await _repo.save(updated);
  }
}

// ── Category constants ────────────────────────────────────────────────────────

const _kCategories = [
  'Community',
  'Social',
  'School',
  'Home',
  'Health',
  'Transport',
];

// ── List page ─────────────────────────────────────────────────────────────────

class SocialStoriesPage extends ConsumerWidget {
  const SocialStoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storiesAsync = ref.watch(_storiesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Social Stories')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New Story',
        onPressed: () => _showNewStoryDialog(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
      body: storiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (stories) => stories.isEmpty
            ? Center(
                child: Text(
                  'No social stories yet.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.base),
                itemCount: stories.length,
                itemBuilder: (context, i) =>
                    _StoryCard(story: stories[i]),
              ),
      ),
    );
  }

  Future<void> _showNewStoryDialog(BuildContext context, WidgetRef ref) async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String? selectedCategory;
    int pageCount = 1;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New Story'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  TextFormField(
                    controller: titleController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'e.g. Going to the doctor',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                    onChanged: (_) => setState(() {}),
                  ),
                  TextFormField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      hintText: 'Brief summary',
                    ),
                    maxLines: 2,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _kCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => selectedCategory = v),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Pages: $pageCount'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_rounded),
                          onPressed: pageCount > 1
                              ? () => setState(() => pageCount--)
                              : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_rounded),
                          onPressed: pageCount < 10
                              ? () => setState(() => pageCount++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: titleController.text.trim().isEmpty
                  ? null
                  : () {
                      if (formKey.currentState?.validate() != true) return;
                      final profile =
                          ref.read(activeProfileProvider).valueOrNull;
                      if (profile == null) return;
                      final currentList =
                          ref.read(_storiesProvider).valueOrNull ?? [];
                      final maxId = currentList.isEmpty
                          ? 0
                          : currentList
                              .map((s) => s.id)
                              .reduce((a, b) => a > b ? a : b);
                      final pages = List.generate(
                        pageCount,
                        (i) => SocialStoryPage(
                          pageNumber: i + 1,
                          text: 'Write your story here…',
                        ),
                      );
                      final desc = descController.text.trim();
                      final newStory = SocialStory(
                        id: maxId + 1,
                        profileId: profile.id,
                        title: titleController.text.trim(),
                        description: desc.isEmpty ? null : desc,
                        category: selectedCategory,
                        pages: pages,
                        createdAt: DateTime.now(),
                      );
                      ref.read(_storiesProvider.notifier).add(newStory);
                      Navigator.pop(ctx);
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    titleController.dispose();
    descController.dispose();
  }
}

class _StoryCard extends ConsumerWidget {
  final SocialStory story;
  const _StoryCard({required this.story});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(Icons.menu_book_rounded,
              color: theme.colorScheme.onPrimaryContainer),
        ),
        title: Text(
          story.title,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            if (story.description != null) Text(story.description!),
            Row(
              spacing: 6,
              children: [
                if (story.category != null)
                  Chip(
                    label: Text(story.category!),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                Text(
                  '${story.pages.length} pages',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) {
            if (value == 'delete') {
              _confirmDelete(context, ref, story.id, story.title);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'delete',
              child: Row(
                spacing: 8,
                children: [
                  Icon(Icons.delete_rounded, color: Colors.red),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SocialStoryViewerPage(story: story),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    int storyId,
    String storyTitle,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Story'),
        content: Text('Delete "$storyTitle"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(_storiesProvider.notifier).delete(storyId);
    }
  }
}

// ── Viewer page ───────────────────────────────────────────────────────────────

class SocialStoryViewerPage extends StatefulWidget {
  final SocialStory story;
  const SocialStoryViewerPage({super.key, required this.story});

  @override
  State<SocialStoryViewerPage> createState() => _SocialStoryViewerPageState();
}

class _SocialStoryViewerPageState extends State<SocialStoryViewerPage> {
  late final PageController _pageController;
  int _currentPage = 0;
  bool _autoRead = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _speakPage(int index) async {
    final page = widget.story.pages[index];
    await TtsService.instance.speak(page.text);
  }

  void _goTo(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    if (_autoRead) _speakPage(index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = widget.story.pages;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.story.title),
        actions: [
          Tooltip(
            message: _autoRead ? 'Auto-read on' : 'Auto-read off',
            child: IconButton(
              icon: Icon(
                _autoRead ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              ),
              onPressed: () => setState(() => _autoRead = !_autoRead),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress dots
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: List.generate(
                pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: i == _currentPage ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _currentPage
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),

          // Pages
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: pages.length,
              onPageChanged: (i) {
                setState(() => _currentPage = i);
                if (_autoRead) _speakPage(i);
              },
              itemBuilder: (context, i) => _StoryPageView(page: pages[i]),
            ),
          ),

          // Navigation
          Padding(
            padding: const EdgeInsets.all(AppSpacing.base),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Back'),
                    onPressed: _currentPage > 0
                        ? () => _goTo(_currentPage - 1)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  button: true,
                  label: 'Read this page aloud',
                  child: IconButton.filled(
                    icon: const Icon(Icons.volume_up_rounded),
                    onPressed: () => _speakPage(_currentPage),
                    tooltip: 'Read aloud',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _currentPage < pages.length - 1
                      ? FilledButton.icon(
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const Text('Next'),
                          onPressed: () => _goTo(_currentPage + 1),
                        )
                      : FilledButton.icon(
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Done!'),
                          onPressed: () async {
                            await AltHaptics.success();
                            if (context.mounted) Navigator.pop(context);
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryPageView extends StatelessWidget {
  final SocialStoryPage page;
  const _StoryPageView({required this.page});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 24,
        children: [
          // Image placeholder or icon
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withAlpha(0x66),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: Icon(
              Icons.image_rounded,
              size: 64,
              color: theme.colorScheme.primary.withAlpha(0x66),
            ),
          ),

          // Page text
          Text(
            page.text,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
