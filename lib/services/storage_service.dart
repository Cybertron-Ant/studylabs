import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _historyKey = 'study_history';
  static const String _favoritesKey = 'favorites';
  static const String _settingsKey = 'app_settings';

  /// Save a new study session to history
  Future<bool> saveToHistory(Map<String, dynamic> sessionData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> history = prefs.getStringList(_historyKey) ?? [];
      
      // Add timestamp if not present
      if (!sessionData.containsKey('timestamp')) {
        sessionData['timestamp'] = DateTime.now().toIso8601String();
      }
      
      // Serialize the session data to JSON string
      String serializedData = jsonEncode(sessionData);
      
      // Add to history and save
      history.add(serializedData);
      return await prefs.setStringList(_historyKey, history);
    } catch (e) {
      print('Error saving to history: $e');
      return false;
    }
  }

  /// Get all history items
  Future<List<Map<String, dynamic>>> getHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> history = prefs.getStringList(_historyKey) ?? [];
      
      return history.map((item) => jsonDecode(item) as Map<String, dynamic>).toList();
    } catch (e) {
      print('Error retrieving history: $e');
      return [];
    }
  }

  /// Clear all history
  Future<bool> clearHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(_historyKey);
    } catch (e) {
      print('Error clearing history: $e');
      return false;
    }
  }

  /// Add item to favorites
  Future<bool> addToFavorites(Map<String, dynamic> item) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favorites = prefs.getStringList(_favoritesKey) ?? [];
      
      // Add timestamp if not present
      if (!item.containsKey('timestamp')) {
        item['timestamp'] = DateTime.now().toIso8601String();
      }
      
      // Serialize the item to JSON string
      String serializedData = jsonEncode(item);
      
      // Check if already in favorites
      if (favorites.contains(serializedData)) {
        return true; // Already exists
      }
      
      // Add to favorites and save
      favorites.add(serializedData);
      return await prefs.setStringList(_favoritesKey, favorites);
    } catch (e) {
      print('Error adding to favorites: $e');
      return false;
    }
  }

  /// Get all favorite items
  Future<List<Map<String, dynamic>>> getFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favorites = prefs.getStringList(_favoritesKey) ?? [];
      
      return favorites.map((item) => jsonDecode(item) as Map<String, dynamic>).toList();
    } catch (e) {
      print('Error retrieving favorites: $e');
      return [];
    }
  }

  /// Remove item from favorites
  Future<bool> removeFromFavorites(Map<String, dynamic> item) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favorites = prefs.getStringList(_favoritesKey) ?? [];
      String serializedData = jsonEncode(item);
      
      favorites.removeWhere((element) => element == serializedData);
      return await prefs.setStringList(_favoritesKey, favorites);
    } catch (e) {
      print('Error removing from favorites: $e');
      return false;
    }
  }

  /// Save app settings
  Future<bool> saveSettings(Map<String, dynamic> settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_settingsKey, jsonEncode(settings));
    } catch (e) {
      print('Error saving settings: $e');
      return false;
    }
  }

  /// Get app settings
  Future<Map<String, dynamic>> getSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? settingsString = prefs.getString(_settingsKey);
      
      if (settingsString == null) {
        return _getDefaultSettings();
      }
      
      return jsonDecode(settingsString) as Map<String, dynamic>;
    } catch (e) {
      print('Error retrieving settings: $e');
      return _getDefaultSettings();
    }
  }

  /// Default settings when none are saved
  Map<String, dynamic> _getDefaultSettings() {
    return {
      'darkMode': false,
      'fontSize': 'medium',
      'notifications': true,
      'language': 'en',
    };
  }
}