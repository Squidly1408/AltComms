import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/logger.dart';

/// Offline, on-device word/phrase prediction engine.
///
/// Uses a seeded bigram frequency model. Learns from every symbol tap and
/// spoken phrase. Persists state to SharedPreferences between sessions.
///
/// Architecture: no cloud dependency; all inference is local; model size
/// is bounded by pruning low-frequency entries on save.
class PredictionEngine {
  PredictionEngine._();
  static final PredictionEngine instance = PredictionEngine._();

  static const _prefKey = 'prediction_model_v1';
  static const _maxEntries = 5000;
  static const _maxPredictions = 8;

  /// bigram[word] = {nextWord: count}
  final Map<String, Map<String, int>> _bigram = {};

  /// unigram[word] = count
  final Map<String, int> _unigram = {};

  bool _initialised = false;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_initialised) return;
    await _load();
    if (_unigram.isEmpty) _seed();
    _initialised = true;
    AppLogger.info('PredictionEngine ready (${_unigram.length} words).');
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Record a sequence of words (e.g. a completed phrase).
  void recordPhrase(List<String> words) {
    final clean = words.map(_normalise).where((w) => w.length > 1).toList();
    for (int i = 0; i < clean.length; i++) {
      final word = clean[i];
      _unigram[word] = (_unigram[word] ?? 0) + 1;

      if (i < clean.length - 1) {
        final next = clean[i + 1];
        _bigram.putIfAbsent(word, () => {});
        _bigram[word]![next] = (_bigram[word]![next] ?? 0) + 1;
      }
    }
    _scheduleSave();
  }

  /// Record a single word being used (symbol tap).
  void recordWord(String word) {
    final w = _normalise(word);
    if (w.length <= 1) return;
    _unigram[w] = (_unigram[w] ?? 0) + 1;
    _scheduleSave();
  }

  /// Predict next words given the current message context.
  ///
  /// [context] — the last 1-3 words already in the message bar.
  /// Returns up to [_maxPredictions] suggestions, ranked by relevance.
  List<String> predict(List<String> context) {
    if (!_initialised) return _topUnigrams(_maxPredictions);

    final clean = context.map(_normalise).where((w) => w.length > 1).toList();

    if (clean.isEmpty) return _topUnigrams(_maxPredictions);

    final lastWord = clean.last;
    final bigramCandidates = _bigram[lastWord] ?? {};

    // Merge bigram score with global frequency for smoothing
    final scores = <String, double>{};

    for (final entry in bigramCandidates.entries) {
      scores[entry.key] = (scores[entry.key] ?? 0) + entry.value * 3.0;
    }
    for (final entry in _unigram.entries) {
      scores[entry.key] = (scores[entry.key] ?? 0) + log(entry.value + 1) * 0.5;
    }

    // Remove words already in recent context
    for (final w in clean) { scores.remove(w); }

    final sorted = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(_maxPredictions).map((e) => e.key).toList();
  }

  List<String> _topUnigrams(int n) {
    final sorted = _unigram.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(n).map((e) => e.key).toList();
  }

  // ── Persistence ────────────────────────────────────────────────────────────

  bool _savePending = false;

  void _scheduleSave() {
    if (_savePending) return;
    _savePending = true;
    Future.delayed(const Duration(seconds: 30), () async {
      await _save();
      _savePending = false;
    });
  }

  Future<void> _save() async {
    try {
      // Prune low-frequency unigrams to bound size
      if (_unigram.length > _maxEntries) {
        final sorted = _unigram.entries.toList()
          ..sort((a, b) => a.value.compareTo(b.value));
        for (final e in sorted.take(_unigram.length - _maxEntries)) {
          _unigram.remove(e.key);
          _bigram.remove(e.key);
        }
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKey,
        jsonEncode({
          'unigram': _unigram,
          'bigram': _bigram.map((k, v) => MapEntry(k, v)),
        }),
      );
    } catch (e) {
      AppLogger.warning('PredictionEngine save failed: $e');
    }
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw == null) return;

      final json = jsonDecode(raw) as Map<String, dynamic>;

      final unigramJson = json['unigram'] as Map<String, dynamic>? ?? {};
      for (final e in unigramJson.entries) {
        _unigram[e.key] = (e.value as num).toInt();
      }

      final bigramJson = json['bigram'] as Map<String, dynamic>? ?? {};
      for (final outer in bigramJson.entries) {
        final inner = (outer.value as Map<String, dynamic>);
        _bigram[outer.key] = {
          for (final e in inner.entries) e.key: (e.value as num).toInt(),
        };
      }
    } catch (e) {
      AppLogger.warning('PredictionEngine load failed: $e');
    }
  }

  // ── Seed data ──────────────────────────────────────────────────────────────

  void _seed() {
    // Core AAC vocabulary with frequencies (higher = more common)
    final core = {
      'I': 500, 'want': 400, 'need': 350, 'like': 300, 'have': 200,
      'go': 250, 'see': 200, 'eat': 300, 'drink': 250, 'play': 280,
      'help': 400, 'stop': 350, 'more': 380, 'finished': 300, 'wait': 250,
      'yes': 450, 'no': 440, 'please': 380, 'thank': 320, 'you': 500,
      'sorry': 200, 'okay': 280, 'good': 300, 'bad': 200, 'happy': 250,
      'sad': 200, 'angry': 180, 'scared': 160, 'tired': 200, 'hungry': 250,
      'hurt': 180, 'sick': 160, 'love': 220, 'hate': 150, 'feel': 280,
      'a': 350, 'the': 300, 'to': 300, 'is': 250, 'my': 280, 'that': 200,
      'it': 200, 'me': 280, 'this': 220, 'can': 300, 'do': 250, 'not': 280,
      'and': 300, 'or': 200, 'in': 200, 'on': 200, 'at': 180,
      'food': 300, 'water': 280, 'toilet': 350, 'sleep': 280, 'school': 250,
      'home': 280, 'mum': 300, 'dad': 300, 'friend': 220, 'teacher': 230,
      'music': 220, 'outside': 210, 'inside': 200, 'now': 280, 'later': 220,
      'today': 220, 'tomorrow': 200, 'morning': 200, 'night': 200,
    };

    for (final e in core.entries) {
      _unigram[e.key] = e.value;
    }

    // Seeded bigrams (common AAC phrase patterns)
    final phrases = [
      ['I', 'want'], ['I', 'need'], ['I', 'like'], ['I', 'feel'], ['I', 'am'],
      ['want', 'to'], ['need', 'to'], ['want', 'more'], ['want', 'food'],
      ['want', 'water'], ['want', 'help'], ['want', 'sleep'], ['want', 'toilet'],
      ['I', 'feel', 'happy'], ['I', 'feel', 'sad'], ['I', 'feel', 'angry'],
      ['I', 'feel', 'tired'], ['I', 'feel', 'scared'], ['I', 'feel', 'sick'],
      ['can', 'I'], ['can', 'you'], ['can', 'I', 'have'],
      ['thank', 'you'], ['I', 'love', 'you'],
      ['please', 'help'], ['please', 'stop'], ['please', 'wait'],
      ['go', 'home'], ['go', 'outside'], ['go', 'to'], ['go', 'to', 'school'],
      ['more', 'please'], ['all', 'done'], ['not', 'now'],
    ];

    for (final phrase in phrases) {
      for (int i = 0; i < phrase.length - 1; i++) {
        final w = phrase[i];
        final next = phrase[i + 1];
        _bigram.putIfAbsent(w, () => {});
        _bigram[w]![next] = (_bigram[w]![next] ?? 0) + 50;
      }
    }
  }

  String _normalise(String word) =>
      word.toLowerCase().replaceAll(RegExp(r"[^a-z0-9']+"), '').trim();
}
