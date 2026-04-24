import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_models.dart';

class WeatherService {
  // Reemplaza por tu API key real de OpenWeatherMap
  static const String apiKey = '976d049d08c250be01fe19fe240304b2';
  static const String baseUrl = 'https://api.openweathermap.org/data/2.5';

  Future<Map<String, dynamic>> getCurrentWeatherRaw(String city) async {
    final uri = Uri.parse(
      '$baseUrl/weather?q=$city&appid=$apiKey&units=metric&lang=es',
    );

    final response = await http.get(uri);

    print('GET CURRENT URL: $uri');
    print('STATUS CURRENT: ${response.statusCode}');
    print('BODY CURRENT: ${response.body}');

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    } else {
      throw Exception(
        'Error clima actual: ${response.statusCode} - ${response.body}',
      );
    }
  }

  Future<List<dynamic>> getForecastRaw(String city) async {
    final uri = Uri.parse(
      '$baseUrl/forecast?q=$city&appid=$apiKey&units=metric&lang=es',
    );

    final response = await http.get(uri);

    print('GET FORECAST URL: $uri');
    print('STATUS FORECAST: ${response.statusCode}');
    print('BODY FORECAST: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<dynamic>.from(data['list'] ?? []);
    } else {
      throw Exception(
        'Error pronóstico: ${response.statusCode} - ${response.body}',
      );
    }
  }

  Future<CurrentWeather> getCurrentWeather(String city) async {
    final raw = await getCurrentWeatherRaw(city);
    return CurrentWeather.fromJson(raw);
  }

  Future<List<ForecastItem>> getForecast(String city) async {
    final raw = await getForecastRaw(city);
    return raw
        .take(5)
        .map((e) => ForecastItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}