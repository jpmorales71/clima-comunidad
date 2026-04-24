class CurrentWeather {
  final String city;
  final double temp;
  final int humidity;
  final String description;

  CurrentWeather({
    required this.city,
    required this.temp,
    required this.humidity,
    required this.description,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      city: json['name'] ?? '',
      temp: (json['main']['temp'] as num).toDouble(),
      humidity: json['main']['humidity'] ?? 0,
      description: json['weather'][0]['description'] ?? '',
    );
  }
}

class ForecastItem {
  final String dateText;
  final double temp;
  final String description;

  ForecastItem({
    required this.dateText,
    required this.temp,
    required this.description,
  });

  factory ForecastItem.fromJson(Map<String, dynamic> json) {
    return ForecastItem(
      dateText: json['dt_txt'] ?? '',
      temp: (json['main']['temp'] as num).toDouble(),
      description: json['weather'][0]['description'] ?? '',
    );
  }
}