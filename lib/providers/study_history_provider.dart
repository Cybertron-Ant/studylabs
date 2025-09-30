import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class StudyHistoryProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _history = [];
  
  List<Map<String, dynamic>> get history => _history;
  
  StudyHistoryProvider() {
    _loadHistory();
  }
  
  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getString('study_history');
    
    if (historyJson != null) {
      final List<dynamic> decodedHistory = jsonDecode(historyJson);
      _history = decodedHistory.map((item) => Map<String, dynamic>.from(item)).toList();
      notifyListeners();
    }
  }
  
  Future<void> addToHistory(Map<String, dynamic> item) async {
    _history.insert(0, item); // Add to beginning
    
    // Keep only last 100 items
    if (_history.length > 100) {
      _history = _history.take(100).toList();
    }
    
    await _saveHistory();
    notifyListeners();
  }
  
  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = jsonEncode(_history);
    await prefs.setString('study_history', historyJson);
  }
  
  Future<void> clearHistory() async {
    _history.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('study_history');
    notifyListeners();
  }
  
  List<Map<String, dynamic>> getHistoryByType(String type) {
    return _history.where((item) => item['type'] == type).toList();
  }
}