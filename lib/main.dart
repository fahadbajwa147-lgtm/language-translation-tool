import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class Language {
  final String name;
  final String code; // translation API code
  final String ttsCode; // text-to-speech locale

  const Language(this.name, this.code, this.ttsCode);
}

const List<Language> languages = [
  Language('English', 'en', 'en-US'),
  Language('Urdu', 'ur', 'ur-PK'),
  Language('Spanish', 'es', 'es-ES'),
  Language('French', 'fr', 'fr-FR'),
  Language('Turkish', 'tr', 'tr-TR'),
  Language('Arabic', 'ar', 'ar-SA'),
  Language('German', 'de', 'de-DE'),
  Language('Hindi', 'hi', 'hi-IN'),
  Language('Chinese', 'zh-CN', 'zh-CN'),
  Language('Japanese', 'ja', 'ja-JP'),
  Language('Korean', 'ko', 'ko-KR'),
  Language('Russian', 'ru', 'ru-RU'),
  Language('Portuguese', 'pt', 'pt-PT'),
  Language('Italian', 'it', 'it-IT'),
];

class HistoryItem {
  final String sourceText;
  final String translatedText;
  final String fromTo;

  HistoryItem(this.sourceText, this.translatedText, this.fromTo);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Language Translation Tool',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: const TranslatorPage(),
    );
  }
}

class TranslatorPage extends StatefulWidget {
  const TranslatorPage({super.key});

  @override
  State<TranslatorPage> createState() => _TranslatorPageState();
}

class _TranslatorPageState extends State<TranslatorPage> {
  final TextEditingController _inputController = TextEditingController();
  final FlutterTts _tts = FlutterTts();

  Language _source = languages[0]; // English
  Language _target = languages[2]; // Spanish

  String _result = '';
  bool _loading = false;
  String _error = '';
  final List<HistoryItem> _history = [];

  @override
  void dispose() {
    _inputController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _translate() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Please enter some text first.');
      return;
    }
    if (_source.code == _target.code) {
      setState(() {
        _result = text;
        _error = '';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      // MyMemory Translation API (free, no API key needed)
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': text,
        'langpair': '${_source.code}|${_target.code}',
      });
      final response = await http.get(uri).timeout(
            const Duration(seconds: 20),
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final translated = data['responseData']?['translatedText'] as String?;
        if (translated != null && translated.isNotEmpty) {
          setState(() {
            _result = translated;
            _history.insert(
              0,
              HistoryItem(
                text,
                translated,
                '${_source.name} → ${_target.name}',
              ),
            );
            if (_history.length > 10) _history.removeLast();
          });
        } else {
          setState(() => _error = 'No translation returned. Try again.');
        }
      } else {
        setState(() => _error =
            'Translation service error (${response.statusCode}). Try again.');
      }
    } catch (e) {
      setState(() => _error =
          'Could not connect. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _swapLanguages() {
    setState(() {
      final temp = _source;
      _source = _target;
      _target = temp;
      if (_result.isNotEmpty) {
        _inputController.text = _result;
        _result = '';
      }
    });
  }

  Future<void> _speak(String text, String ttsCode) async {
    if (text.trim().isEmpty) return;
    await _tts.stop();
    await _tts.setLanguage(ttsCode);
    await _tts.setSpeechRate(0.45);
    await _tts.speak(text);
  }

  Future<void> _copyResult() async {
    if (_result.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _result));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  Widget _languageDropdown({
    required String label,
    required Language value,
    required ValueChanged<Language?> onChanged,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Language>(
                value: value,
                isExpanded: true,
                items: languages
                    .map(
                      (lang) => DropdownMenuItem(
                        value: lang,
                        child: Text(lang.name),
                      ),
                    )
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.translate, color: Colors.white, size: 32),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Language Translation Tool',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Language selectors
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _languageDropdown(
                      label: 'From',
                      value: _source,
                      onChanged: (lang) =>
                          setState(() => _source = lang ?? _source),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: IconButton(
                        onPressed: _swapLanguages,
                        icon: const Icon(Icons.swap_horiz,
                            color: Colors.white, size: 28),
                        tooltip: 'Swap languages',
                      ),
                    ),
                    _languageDropdown(
                      label: 'To',
                      value: _target,
                      onChanged: (lang) =>
                          setState(() => _target = lang ?? _target),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Input card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _inputController,
                          maxLines: 5,
                          maxLength: 500,
                          decoration: InputDecoration(
                            hintText:
                                'Enter text in ${_source.name}...',
                            border: InputBorder.none,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              onPressed: () => _speak(
                                _inputController.text,
                                _source.ttsCode,
                              ),
                              icon: const Icon(Icons.volume_up),
                              tooltip: 'Listen',
                            ),
                            IconButton(
                              onPressed: () => setState(() {
                                _inputController.clear();
                                _result = '';
                                _error = '';
                              }),
                              icon: const Icon(Icons.clear),
                              tooltip: 'Clear',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Translate button
                ElevatedButton.icon(
                  onPressed: _loading ? null : _translate,
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.translate),
                  label: Text(_loading ? 'Translating...' : 'Translate'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D47A1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),

                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.red.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_error)),
                        ],
                      ),
                    ),
                  ),
                ],

                // Result card
                if (_result.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _target.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            _result,
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                onPressed: () =>
                                    _speak(_result, _target.ttsCode),
                                icon: const Icon(Icons.volume_up),
                                tooltip: 'Listen',
                              ),
                              IconButton(
                                onPressed: _copyResult,
                                icon: const Icon(Icons.copy),
                                tooltip: 'Copy',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // History
                if (_history.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  const Text(
                    'Recent translations',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._history.map(
                    (item) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        title: Text(item.translatedText),
                        subtitle: Text(
                          '${item.sourceText}\n${item.fromTo}',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: item.translatedText),
                            );
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Copied to clipboard'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 20),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
