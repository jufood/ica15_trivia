import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:html_unescape/html_unescape.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Trivia Showdown',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
        ),
        useMaterial3: true,
      ),
      home: const TriviaScreen(),
    );
  }
}

class Question {
  final String questionText;
  final String correctAnswer;
  final List<String> options;

  Question({
    required this.questionText,
    required this.correctAnswer,
    required this.options,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    final decoder = HtmlUnescape();

    final question = decoder.convert(json['question'] as String);
    final correct = decoder.convert(json['correct_answer'] as String);

    final incorrect = (json['incorrect_answers'] as List)
        .map((answer) => decoder.convert(answer as String))
        .toList();

    final options = [correct, ...incorrect];

    if (question.trim().isEmpty ||
        incorrect.length != 3 ||
        options.any((answer) => answer.trim().isEmpty) ||
        options.toSet().length != 4) {
      throw const FormatException('Invalid question data.');
    }

    options.shuffle();

    return Question(
      questionText: question,
      correctAnswer: correct,
      options: options,
    );
  }
}

class TriviaScreen extends StatefulWidget {
  const TriviaScreen({super.key});

  @override
  State<TriviaScreen> createState() => _TriviaScreenState();
}

class _TriviaScreenState extends State<TriviaScreen> {
  List<Question> _questions = [];

  int _currentIndex = 0;
  int _score = 0;

  bool _isLoading = true;
  bool _isAnswered = false;
  bool _isFinished = false;
  bool _isSyncing = false;
  bool _isSynced = false;

  String? _selectedAnswer;
  String? _errorMessage;
  DateTime? _lastRequest;

  @override
  void initState() {
    super.initState();
    _loadTriviaData();
  }

  Future<void> _loadTriviaData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _questions = [];
      _currentIndex = 0;
      _score = 0;
      _isAnswered = false;
      _isFinished = false;
      _isSyncing = false;
      _isSynced = false;
      _selectedAnswer = null;
    });

    try {
      if (_lastRequest != null) {
        final elapsed =
            DateTime.now().difference(_lastRequest!);

        if (elapsed < const Duration(seconds: 5)) {
          await Future.delayed(
            const Duration(seconds: 5) - elapsed,
          );
        }
      }

      if (!mounted) return;

      _lastRequest = DateTime.now();

      final url = Uri.parse(
        'https://opentdb.com/api.php'
        '?amount=5&category=9'
        '&difficulty=easy&type=multiple',
      );

      final response = await http
          .get(url)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception(
          'HTTP error: ${response.statusCode}',
        );
      }

      final data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (data['response_code'] != 0) {
        throw Exception(
          'Trivia API error: ${data['response_code']}',
        );
      }

      final results = data['results'] as List;

      if (results.length != 5) {
        throw const FormatException(
          'Expected exactly five questions.',
        );
      }

      final questions = results
          .map(
            (item) => Question.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();

      if (!mounted) return;

      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Unable to load trivia questions.\n$error';
      });
    }
  }

  void _answerQuestion(String answer) {
    if (_isAnswered) return;

    setState(() {
      _selectedAnswer = answer;
      _isAnswered = true;

      if (answer == _questions[_currentIndex].correctAnswer) {
        _score++;
      }
    });
  }

  void _nextQuestion() {
    if (!_isAnswered) return;

    setState(() {
      if (_currentIndex < _questions.length - 1) {
        _currentIndex++;
        _isAnswered = false;
        _selectedAnswer = null;
      } else {
        _isFinished = true;
      }
    });
  }

  Future<void> _syncScoreToCloud() async {
    if (_isSyncing || _isSynced || !_isFinished) return;

    setState(() {
      _isSyncing = true;
    });

    final payload = {
      'score': _score,
      'totalQuestions': _questions.length,
      'category': 'General Knowledge',
      'mode': 'simulation',
    };

    debugPrint('Simulated payload: ${jsonEncode(payload)}');

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    setState(() {
      _isSyncing = false;
      _isSynced = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Score sync simulation completed. '
          'No backend request was sent.',
        ),
      ),
    );
  }

  Color _answerColor(String answer) {
    if (!_isAnswered) {
      return Colors.white;
    }

    if (answer == _questions[_currentIndex].correctAnswer) {
      return Colors.green.shade200;
    }

    if (answer == _selectedAnswer) {
      return Colors.red.shade200;
    }

    return Colors.white;
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text('Loading trivia questions...'),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadTriviaData,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuiz() {
    final question = _questions[_currentIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Question ${_currentIndex + 1} '
            'of ${_questions.length}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: (_currentIndex + 1) / _questions.length,
          ),
          const SizedBox(height: 15),
          Text(
            'Score: $_score',
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 25),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                question.questionText,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...question.options.map(
            (answer) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _answerColor(answer),
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: _answerColor(answer),
                  disabledForegroundColor: Colors.black,
                  padding: const EdgeInsets.all(18),
                ),
                onPressed: _isAnswered
                    ? null
                    : () => _answerQuestion(answer),
                child: Text(
                  answer,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ),
          ),
          if (_isAnswered) ...[
            const SizedBox(height: 10),
            Text(
              _selectedAnswer == question.correctAnswer
                  ? 'Correct!'
                  : 'Incorrect! Correct answer: '
                      '${question.correctAnswer}',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: _selectedAnswer == question.correctAnswer
                    ? Colors.green.shade800
                    : Colors.red.shade800,
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isAnswered ? _nextQuestion : null,
            child: Text(
              _currentIndex == _questions.length - 1
                  ? 'View Results'
                  : 'Next Question',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.emoji_events,
              size: 90,
              color: Colors.amber,
            ),
            const SizedBox(height: 20),
            const Text(
              'Round Complete!',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '$_score / ${_questions.length}',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${(_score / _questions.length * 100).round()}%',
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(height: 30),
            const Text(
              'Classroom Simulation\n'
              'No real cloud storage is connected.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 15),
            FilledButton(
              onPressed: _isSyncing || _isSynced
                  ? null
                  : _syncScoreToCloud,
              child: Text(
                _isSyncing
                    ? 'Simulating sync...'
                    : _isSynced
                        ? 'Simulation Completed'
                        : 'Sync Score to Leaderboard (Simulation)',
              ),
            ),
            if (_isSyncing) ...[
              const SizedBox(height: 15),
              const CircularProgressIndicator(),
            ],
            const SizedBox(height: 15),
            OutlinedButton(
              onPressed: _isSyncing ? null : _loadTriviaData,
              child: const Text('Play Again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (_isLoading) {
      body = _buildLoading();
    } else if (_errorMessage != null) {
      body = _buildError();
    } else if (_isFinished) {
      body = _buildResults();
    } else {
      body = _buildQuiz();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trivia Showdown'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(child: body),
    );
  }
}