import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  static const String currentWeatherKey = 'cached_current_weather';
  static const String forecastKey = 'cached_forecast';
  static const String cityKey = 'cached_city';

  Future<void> saveCurrentWeather(Map<String, dynamic> json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(currentWeatherKey, jsonEncode(json));
  }

  Future<void> saveForecast(List<dynamic> json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(forecastKey, jsonEncode(json));
  }

  Future<void> saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cityKey, city);
  }

  Future<Map<String, dynamic>?> getCurrentWeather() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(currentWeatherKey);
    if (raw == null) return null;
    return Map<String, dynamic>.from(jsonDecode(raw));
  }

  Future<List<dynamic>?> getForecast() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(forecastKey);
    if (raw == null) return null;
    return List<dynamic>.from(jsonDecode(raw));
  }

  Future<String?> getCity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(cityKey);
  }
}