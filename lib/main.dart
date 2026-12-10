import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'dictionary_api.dart';

void main() {
  configureDependencies();
  runApp(const ChessTrainer());
}

class ChessTrainer extends StatelessWidget {
  const ChessTrainer({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xffa77dff),
      brightness: Brightness.dark,
      surface: const Color(0xff110e17),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Шахматный словарь',
      theme: ThemeData(
        colorScheme: colors,
        scaffoldBackgroundColor: const Color(0xff0a080e),
      ),
      home: const DictionaryScreen(),
    );
  }
}

class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  static const terms = {
    'checkmate': 'Мат',
    'stalemate': 'Пат',
    'gambit': 'Гамбит',
    'castling': 'Рокировка',
  };

  final query = TextEditingController();
  bool loading = false;
  String? searchedWord;
  String? result;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> editKey() async {
    final key = services<ApiKey>();
    var draft = key.value;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ключ API Ninjas'),
        content: TextFormField(
          initialValue: draft,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'API-ключ'),
          onChanged: (value) => draft = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, draft.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (value != null) key.value = value;
  }

  Future<void> search(String input) async {
    final word = input.trim().toLowerCase();
    if (loading || word.isEmpty) return;
    if (services<ApiKey>().value.isEmpty) {
      await editKey();
      if (!mounted || services<ApiKey>().value.isEmpty) return;
    }

    setState(() {
      searchedWord = word;
      result = null;
      loading = true;
    });

    String message;
    try {
      message =
          await services<DictionaryApi>().lookup(word) ?? 'Слово не найдено.';
    } on DioException catch (error) {
      message = switch (error.response?.statusCode) {
        401 || 403 => 'Проверь API-ключ в настройках.',
        429 => 'Достигнут лимит запросов. Попробуй позже.',
        null => 'Нет связи с API Ninjas. Проверь интернет.',
        _ => 'Ошибка запроса. Проверь слово и попробуй ещё раз.',
      };
    } on FormatException {
      message = 'Словарь вернул ответ в неожиданном формате.';
    }
    if (!mounted) return;
    setState(() {
      result = message;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Шахматный словарь'),
        actions: [
          IconButton(
            tooltip: 'Ключ API Ninjas',
            onPressed: loading ? null : editKey,
            icon: const Icon(Icons.key_outlined),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Text(
                      '♞',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 46,
                        fontFamilyFallback: const ['Segoe UI Symbol'],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Определения шахматных терминов на английском',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              TextField(
                controller: query,
                enabled: !loading,
                textInputAction: TextInputAction.search,
                onSubmitted: search,
                decoration: InputDecoration(
                  labelText: 'Слово на английском',
                  hintText: 'checkmate',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: 'Найти определение',
                    onPressed: loading ? null : () => search(query.text),
                    icon: const Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final term in terms.entries)
                    ActionChip(
                      label: Text(term.value),
                      onPressed: loading
                          ? null
                          : () {
                              query.text = term.key;
                              search(term.key);
                            },
                    ),
                ],
              ),
              if (searchedWord != null) ...[
                const SizedBox(height: 22),
                Card(
                  color: const Color(0xff1d142a),
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          searchedWord!,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 9),
                        if (loading)
                          const LinearProgressIndicator()
                        else
                          SelectableText(result!),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
