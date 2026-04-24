import 'package:flutter/material.dart';
import 'package:firebase_performance/firebase_performance.dart';

import '../models/weather_models.dart';
import '../services/auth_service.dart';
import '../services/weather_service.dart';
import '../services/cache_service.dart';
import '../services/favoritos_api_service.dart';
import 'login_screen.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final WeatherService _weatherService = WeatherService();
  final AuthService _authService = AuthService();
  final CacheService _cacheService = CacheService();
  final FavoritosApiService _favoritosApiService = FavoritosApiService();

  final TextEditingController _cityCtrl =
      TextEditingController(text: 'Santiago,CL');

  CurrentWeather? _currentWeather;
  List<ForecastItem> _forecast = [];
  List<dynamic> _favoritos = [];

  bool _loading = false;
  String _error = '';

  int _currentWeatherMs = 0;
  int _forecastMs = 0;
  int _totalMs = 0;

  @override
  void initState() {
    super.initState();
    _loadCacheAndInitialData();
  }

  Future<void> _loadCacheAndInitialData() async {
    final cachedCity = await _cacheService.getCity();
    final cachedWeather = await _cacheService.getCurrentWeather();
    final cachedForecast = await _cacheService.getForecast();

    if (cachedCity != null && cachedCity.isNotEmpty) {
      _cityCtrl.text = cachedCity;
    }

    if (cachedWeather != null) {
      _currentWeather = CurrentWeather.fromJson(cachedWeather);
    }

    if (cachedForecast != null) {
      _forecast = cachedForecast
          .take(5)
          .map((e) => ForecastItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    if (mounted) {
      setState(() {});
    }

    await _loadFavoritos();
    await _search();
  }

  Future<void> _loadFavoritos() async {
    try {
      final favoritos = await _favoritosApiService.getFavoritos();
      if (!mounted) return;

      setState(() {
        _favoritos = favoritos;
      });
    } catch (e) {
      debugPrint('Error cargando favoritos: $e');
    }
  }

  Future<void> _search() async {
    final city = _cityCtrl.text.trim();

    if (city.isEmpty) {
      setState(() {
        _error = 'Debes ingresar una ciudad.';
        _currentWeather = null;
        _forecast = [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = '';
    });

    final trace = FirebasePerformance.instance.newTrace('consulta_clima');
    await trace.start();

    final totalStopwatch = Stopwatch()..start();

    try {
      final currentStopwatch = Stopwatch()..start();
      final currentRaw = await _weatherService.getCurrentWeatherRaw(city);
      currentStopwatch.stop();

      final forecastStopwatch = Stopwatch()..start();
      final forecastRaw = await _weatherService.getForecastRaw(city);
      forecastStopwatch.stop();

      totalStopwatch.stop();

      await _cacheService.saveCity(city);
      await _cacheService.saveCurrentWeather(currentRaw);
      await _cacheService.saveForecast(forecastRaw);

      final current = CurrentWeather.fromJson(currentRaw);
      final forecast = forecastRaw
          .take(5)
          .map((e) => ForecastItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      trace.putAttribute('ciudad', city);
      trace.incrementMetric('consultas_ok', 1);

      if (!mounted) return;

      setState(() {
        _currentWeather = current;
        _forecast = forecast;
        _error = '';
        _currentWeatherMs = currentStopwatch.elapsedMilliseconds;
        _forecastMs = forecastStopwatch.elapsedMilliseconds;
        _totalMs = totalStopwatch.elapsedMilliseconds;
      });

      debugPrint('Consulta ciudad: $city');
      debugPrint('Tiempo clima actual: $_currentWeatherMs ms');
      debugPrint('Tiempo pronóstico: $_forecastMs ms');
      debugPrint('Tiempo total: $_totalMs ms');
    } catch (e) {
      trace.incrementMetric('consultas_error', 1);

      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _currentWeather = null;
        _forecast = [];
        _currentWeatherMs = 0;
        _forecastMs = 0;
        _totalMs = 0;
      });
    } finally {
      await trace.stop();

      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _saveFavorite() async {
    final city = _cityCtrl.text.trim();

    if (city.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa una ciudad antes de guardar.')),
      );
      return;
    }

    try {
      await _favoritosApiService.saveFavorito(city);
      await _loadFavoritos();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciudad guardada en favoritos')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar favorita: $e')),
      );
    }
  }

  Future<void> _deleteFavorite(int id) async {
    try {
      await _favoritosApiService.deleteFavorito(id);
      await _loadFavoritos();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Favorito eliminado correctamente')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al eliminar: $e')),
      );
    }
  }

  Future<void> _logout() async {
    await _authService.signOut();
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    super.dispose();
  }

  Widget _buildSearchSection(bool isWide) {
    if (isWide) {
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: _cityCtrl,
              decoration: const InputDecoration(
                labelText: 'Ciudad',
                hintText: 'Ej: Santiago,CL',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: _loading ? null : _search,
            child: const Text('Consultar'),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: _loading ? null : _saveFavorite,
            child: const Text('Guardar favorita'),
          ),
        ],
      );
    }

    return Column(
      children: [
        TextField(
          controller: _cityCtrl,
          decoration: const InputDecoration(
            labelText: 'Ciudad',
            hintText: 'Ej: Santiago,CL',
            border: OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: _loading ? null : _search,
                child: const Text('Consultar'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: _loading ? null : _saveFavorite,
                child: const Text('Guardar favorita'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricsCard() {
    if (_totalMs == 0) return const SizedBox.shrink();

    return Card(
      child: ListTile(
        title: const Text(
          'Métricas de rendimiento',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Clima actual: $_currentWeatherMs ms\n'
          'Pronóstico: $_forecastMs ms\n'
          'Tiempo total: $_totalMs ms',
        ),
      ),
    );
  }

  Widget _buildCurrentWeatherCard() {
    if (_currentWeather == null) return const SizedBox.shrink();

    return Card(
      child: ListTile(
        title: Text(
          _currentWeather!.city,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Temperatura: ${_currentWeather!.temp} °C\n'
          'Humedad: ${_currentWeather!.humidity}%\n'
          'Estado: ${_currentWeather!.description}',
        ),
      ),
    );
  }

  Widget _buildForecastList() {
    if (_forecast.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      itemCount: _forecast.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final item = _forecast[index];
        return Card(
          child: ListTile(
            title: Text(item.dateText),
            subtitle: Text(
              'Temp: ${item.temp} °C\n'
              'Clima: ${item.description}',
            ),
          ),
        );
      },
    );
  }

  Widget _buildFavoritesList() {
    if (_favoritos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 10),
        child: Text('No hay favoritos aún'),
      );
    }

    return ListView.builder(
      itemCount: _favoritos.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final item = _favoritos[index];
        final int id = item['id'];
        final String ciudad = item['ciudad'];

        return Card(
          child: ListTile(
            title: Text(ciudad),
            trailing: IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => _deleteFavorite(id),
            ),
            onTap: () {
              _cityCtrl.text = ciudad;
              _search();
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width > 700;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ClimaComunidad'),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildSearchSection(isWide),
            const SizedBox(height: 16),
            if (_loading) const CircularProgressIndicator(),
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            _buildMetricsCard(),
            const SizedBox(height: 10),
            _buildCurrentWeatherCard(),
            const SizedBox(height: 10),
            _buildForecastList(),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Ciudades favoritas',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            _buildFavoritesList(),
          ],
        ),
      ),
    );
  }
}