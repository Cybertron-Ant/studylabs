import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class AIService {
  static const String _apiUrl = 'https://api.openai.com/v1/chat/completions';
  static const String _apiKey = 'OPENAI-API-KEY';

  /// Makes a streaming text request to OpenAI
  Stream<String> getTextResponseStream(String prompt, {String model = 'gpt-4o'}) async* {
    try {
      final request = http.Request('POST', Uri.parse(_apiUrl));
      request.headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      });
      
      request.body = jsonEncode({
        'model': model,
        'messages': [
          {
            'role': 'system',
            'content': 'You are a helpful study assistant that provides clear, accurate, and educational responses.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.7,
        'max_tokens': 1000,
        'stream': true,
      });

      final response = await request.send();
      
      if (response.statusCode == 200) {
        await for (final chunk in response.stream.transform(utf8.decoder)) {
          final lines = chunk.split('\n');
          for (final line in lines) {
            if (line.startsWith('data: ')) {
              final data = line.substring(6);
              if (data.trim() == '[DONE]') {
                return;
              }
              try {
                final json = jsonDecode(data);
                final delta = json['choices']?[0]?['delta']?['content'];
                if (delta != null) {
                  yield delta;
                }
              } catch (e) {
                // Skip invalid JSON chunks
                continue;
              }
            }
          }
        }
      } else {
        yield 'Error: Unable to get response. Please try again later.';
      }
    } catch (e) {
      yield 'Error processing request. Please check your network connection and try again.';
    }
  }

  /// Makes a non-streaming text request to OpenAI (for backward compatibility)
  Future<String> getTextResponse(String prompt, {String model = 'gpt-4o'}) async {
    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': model,
          'messages': [
            {
              'role': 'system',
              'content': 'You are a helpful study assistant that provides clear, accurate, and educational responses.'
            },
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.7,
          'max_tokens': 1000,
        }),
      );

      if (response.statusCode == 200) {
        final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
        return decodedResponse['choices'][0]['message']['content'];
      } else {
        print('API Error: ${response.statusCode} - ${response.body}');
        return 'Error: Unable to get response. Please try again later.';
      }
    } catch (e) {
      print('Error processing request: $e');
      return 'Error processing request. Please check your network connection and try again.';
    }
  }

  /// Process a question with possible image input (streaming)
  Stream<String> solveQuestionStream(String question, {Uint8List? imageBytes}) async* {
    try {
      final List<Map<String, dynamic>> messages = [
        {
          'role': 'system',
          'content': 'You are an educational assistant that helps solve academic problems clearly and pedagogically.'
        },
      ];

      if (imageBytes != null) {
        final String imageBase64 = base64Encode(imageBytes);
        messages.add({
          'role': 'user',
          'content': [
            {
              'type': 'text',
              'text': 'Solve this question and explain your solution step by step: $question',
            },
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,$imageBase64'},
            },
          ],
        });
      } else {
        messages.add({
          'role': 'user',
          'content': 'Solve this question and explain your solution step by step: $question',
        });
      }

      final request = http.Request('POST', Uri.parse(_apiUrl));
      request.headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      });
      
      request.body = jsonEncode({
        'model': 'gpt-4o',
        'messages': messages,
        'temperature': 0.7,
        'max_tokens': 1500,
        'stream': true,
      });

      final response = await request.send();
      
      if (response.statusCode == 200) {
        await for (final chunk in response.stream.transform(utf8.decoder)) {
          final lines = chunk.split('\n');
          for (final line in lines) {
            if (line.startsWith('data: ')) {
              final data = line.substring(6);
              if (data.trim() == '[DONE]') {
                return;
              }
              try {
                final json = jsonDecode(data);
                final delta = json['choices']?[0]?['delta']?['content'];
                if (delta != null) {
                  yield delta;
                }
              } catch (e) {
                continue;
              }
            }
          }
        }
      } else {
        yield 'Error: Unable to process your question. Please try again later.';
      }
    } catch (e) {
      yield 'Error processing your question. Please check your image and try again.';
    }
  }

  /// Process a question with possible image input (non-streaming for backward compatibility)
  Future<String> solveQuestion(String question, {Uint8List? imageBytes}) async {
    try {
      final List<Map<String, dynamic>> messages = [
        {
          'role': 'system',
          'content': 'You are an educational assistant that helps solve academic problems clearly and pedagogically.'
        },
      ];

      if (imageBytes != null) {
        final String imageBase64 = base64Encode(imageBytes);
        messages.add({
          'role': 'user',
          'content': [
            {
              'type': 'text',
              'text': 'Solve this question and explain your solution step by step: $question',
            },
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,$imageBase64'},
            },
          ],
        });
      } else {
        messages.add({
          'role': 'user',
          'content': 'Solve this question and explain your solution step by step: $question',
        });
      }

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o',
          'messages': messages,
          'temperature': 0.7,
          'max_tokens': 1500,
        }),
      );

      if (response.statusCode == 200) {
        final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
        return decodedResponse['choices'][0]['message']['content'];
      } else {
        print('API Error: ${response.statusCode} - ${response.body}');
        return 'Error: Unable to process your question. Please try again later.';
      }
    } catch (e) {
      print('Error processing image request: $e');
      return 'Error processing your question. Please check your image and try again.';
    }
  }

  /// Enhance or paraphrase written content (streaming)
  Stream<String> enhanceWritingStream(String content, String action) async* {
    final Map<String, String> prompts = {
      'enhance': 'Enhance this writing by improving vocabulary, structure, and clarity while maintaining the original meaning:',
      'paraphrase': 'Paraphrase this content using different wording while preserving the original meaning:',
      'expand': 'Expand this content with additional relevant information, examples, and supporting points:',
    };

    final prompt = prompts[action.toLowerCase()] ?? 'Improve this writing:'
        + '\n\n$content';

    yield* getTextResponseStream(prompt);
  }

  /// Enhance or paraphrase written content (non-streaming)
  Future<String> enhanceWriting(String content, String action) async {
    final Map<String, String> prompts = {
      'enhance': 'Enhance this writing by improving vocabulary, structure, and clarity while maintaining the original meaning:',
      'paraphrase': 'Paraphrase this content using different wording while preserving the original meaning:',
      'expand': 'Expand this content with additional relevant information, examples, and supporting points:',
    };

    final prompt = prompts[action.toLowerCase()] ?? 'Improve this writing:'
        + '\n\n$content';

    return getTextResponse(prompt);
  }

  /// Summarize document content (streaming)
  Stream<String> summarizeDocumentStream(String documentContent) async* {
    final prompt = 'Provide a concise summary of the following document, highlighting the key points and main ideas:'  
        + '\n\n$documentContent';

    yield* getTextResponseStream(prompt);
  }

  /// Summarize document content (non-streaming)
  Future<String> summarizeDocument(String documentContent) async {
    final prompt = 'Provide a concise summary of the following document, highlighting the key points and main ideas:'  
        + '\n\n$documentContent';

    return getTextResponse(prompt);
  }

  /// Generate a quiz on a specific topic (streaming)
  Stream<String> generateQuizStream(String topic, int numberOfQuestions, String difficulty) async* {
    final prompt = 'Create a quiz on the topic of "$topic" with $numberOfQuestions'
        + ' multiple-choice questions at a $difficulty difficulty level. For each question, provide'
        + ' the correct answer and explanations for why each option is correct or incorrect.'
        + ' Format the response as a JSON object with an array of questions, each containing the question text,'
        + ' options array, correct answer index, and explanations array.';
    
    yield* getTextResponseStream(prompt, model: 'gpt-4o-mini');
  }

  /// Generate a quiz on a specific topic (non-streaming)
  Future<String> generateQuiz(String topic, int numberOfQuestions, String difficulty) async {
    final prompt = 'Create a quiz on the topic of "$topic" with $numberOfQuestions'
        + ' multiple-choice questions at a $difficulty difficulty level. For each question, provide'
        + ' the correct answer and explanations for why each option is correct or incorrect.'
        + ' Format the response as a JSON object with an array of questions, each containing the question text,'
        + ' options array, correct answer index, and explanations array.';
    
    return getTextResponse(prompt, model: 'gpt-4o-mini');
  }

  /// Provide feedback and optimization for code (streaming)
  Stream<String> reviewCodeStream(String code, String language) async* {
    final prompt = 'Review the following $language code. Identify any bugs, suggest optimizations,'
        + ' and provide guidance on best practices:\n\n```$language\n$code\n```';

    yield* getTextResponseStream(prompt);
  }

  /// Provide feedback and optimization for code (non-streaming)
  Future<String> reviewCode(String code, String language) async {
    final prompt = 'Review the following $language code. Identify any bugs, suggest optimizations,'
        + ' and provide guidance on best practices:\n\n```$language\n$code\n```';

    return getTextResponse(prompt);
  }
}