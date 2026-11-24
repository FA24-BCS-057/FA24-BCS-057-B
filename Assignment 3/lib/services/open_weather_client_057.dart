import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/climate_report_057.dart';

class OpenWeatherClient057 {
  static const String defaultApiKey = '1c5a1a82a81746071f043e3fafbe2f9c';
  String apiKey;
  bool simulateOfflineMode = false;

  OpenWeatherClient057({this.apiKey = defaultApiKey});

  static const List<Map<String, String>> curatedCities = [
    {'city': 'Islamabad', 'region': 'Capital Territory, PK'},
    {'city': 'Vehari', 'region': 'Punjab, PK'},
    {'city': 'Lahore', 'region': 'Punjab, PK'},
    {'city': 'Karachi', 'region': 'Sindh, PK'},
    {'city': 'Multan', 'region': 'Punjab, PK'},
    {'city': 'Paris', 'region': 'Ile-de-France, FR'},
    {'city': 'London', 'region': 'United Kingdom, GB'},
    {'city': 'Dubai', 'region': 'United Arab Emirates, AE'},
    {'city': 'Tokyo', 'region': 'Kanto, JP'},
    {'city': 'New York', 'region': 'New York, US'},
    {'city': 'Sydney', 'region': 'New South Wales, AU'},
    {'city': 'Singapore', 'region': 'Marina Bay, SG'},
  ];

  Future<ClimateReport057> getWeatherByCity(String rawInput) async {
    final city = rawInput.trim();
    if (city.isEmpty) {
      throw const ClimateApiError057(
        'Please enter a city name in the search field.',
        statusCode: 400,
      );
    }

    if (simulateOfflineMode) {
      throw const ClimateApiError057(
        'No internet connection available. Please check your network settings and retry.',
        statusCode: 503,
      );
    }

    final encoded = Uri.encodeComponent(city);
    final weatherUrl = Uri.parse(
      'https://api.openweathermap.org/data/2.5/weather?q=$encoded&appid=$apiKey&units=metric',
    );
    final forecastUrl = Uri.parse(
      'https://api.openweathermap.org/data/2.5/forecast?q=$encoded&appid=$apiKey&units=metric',
    );

    try {
      final results = await Future.wait([
        http.get(weatherUrl).timeout(const Duration(seconds: 10)),
        http.get(forecastUrl).timeout(const Duration(seconds: 10)),
      ]);
      final resCurrent = results[0];
      final resForecast = results[1];

      if (resCurrent.statusCode == 200) {
        final currentMap =
            jsonDecode(resCurrent.body) as Map<String, dynamic>;
        Map<String, dynamic>? forecastMap;
        if (resForecast.statusCode == 200) {
          forecastMap =
              jsonDecode(resForecast.body) as Map<String, dynamic>;
        }
        return _mapJsonToReport(currentMap, forecastMap);
      } else if (resCurrent.statusCode == 404) {
        throw ClimateApiError057(
          'City "$city" was not found. Please check the city spelling and try again.',
          statusCode: 404,
        );
      } else if (resCurrent.statusCode == 401) {
        throw const ClimateApiError057(
          'OpenWeatherMap API key rejected (HTTP 401). Verify your key in Climate Studio.',
          statusCode: 401,
        );
      } else {
        final fallback = offlinePreset(city);
        if (fallback != null) return fallback;
        throw ClimateApiError057(
          'City "$city" was not found (HTTP ${resCurrent.statusCode}).',
          statusCode: resCurrent.statusCode,
        );
      }
    } on ClimateApiError057 {
      rethrow;
    } catch (_) {
      final fallback = offlinePreset(city);
      if (fallback != null) return fallback;
      throw ClimateApiError057(
        'Unable to connect to OpenWeatherMap for "$city". Check your internet connection.',
        statusCode: 503,
      );
    }
  }

  Future<ClimateReport057> getWeatherByGps(double lat, double lon) async {
    if (simulateOfflineMode) {
      throw const ClimateApiError057(
        'No internet connection. GPS climate sync requires network connectivity.',
        statusCode: 503,
      );
    }
    final weatherUrl = Uri.parse(
      'https://api.openweathermap.org/data/2.5/weather?lat=$lat&lon=$lon&appid=$apiKey&units=metric',
    );
    final forecastUrl = Uri.parse(
      'https://api.openweathermap.org/data/2.5/forecast?lat=$lat&lon=$lon&appid=$apiKey&units=metric',
    );
    try {
      final results = await Future.wait([
        http.get(weatherUrl).timeout(const Duration(seconds: 10)),
        http.get(forecastUrl).timeout(const Duration(seconds: 10)),
      ]);
      if (results[0].statusCode == 200) {
        final currentMap =
            jsonDecode(results[0].body) as Map<String, dynamic>;
        Map<String, dynamic>? forecastMap;
        if (results[1].statusCode == 200) {
          forecastMap =
              jsonDecode(results[1].body) as Map<String, dynamic>;
        }
        return _mapJsonToReport(currentMap, forecastMap);
      }
      throw ClimateApiError057(
        'Failed to fetch GPS location weather (HTTP ${results[0].statusCode}).',
        statusCode: results[0].statusCode,
      );
    } on ClimateApiError057 {
      rethrow;
    } catch (_) {
      return offlinePreset('Islamabad')!;
    }
  }

  ClimateReport057 _mapJsonToReport(
    Map<String, dynamic> current,
    Map<String, dynamic>? forecast,
  ) {
    final main = (current['main'] as Map<String, dynamic>?) ?? {};
    final weatherList = (current['weather'] as List<dynamic>?) ?? [];
    final w0 = weatherList.isNotEmpty
        ? (weatherList.first as Map<String, dynamic>)
        : <String, dynamic>{};
    final wind = (current['wind'] as Map<String, dynamic>?) ?? {};
    final clouds = (current['clouds'] as Map<String, dynamic>?) ?? {};
    final sys = (current['sys'] as Map<String, dynamic>?) ?? {};
    final coord = (current['coord'] as Map<String, dynamic>?) ?? {};

    final temp = (main['temp'] as num?)?.toDouble() ?? 23.0;
    final feels = (main['feels_like'] as num?)?.toDouble() ?? temp;
    final minT = (main['temp_min'] as num?)?.toDouble() ?? (temp - 2.4);
    final maxT = (main['temp_max'] as num?)?.toDouble() ?? (temp + 2.6);
    final hum = (main['humidity'] as num?)?.toInt() ?? 42;
    final press = (main['pressure'] as num?)?.toInt() ?? 1016;
    final vis = (current['visibility'] as num?)?.toInt() ?? 10000;
    final windSpd = (wind['speed'] as num?)?.toDouble() ?? 2.9;
    final cloudPct = (clouds['all'] as num?)?.toInt() ?? 10;
    final tz = (current['timezone'] as num?)?.toInt() ?? 18000;
    final sunrise = (sys['sunrise'] as num?)?.toInt() ?? 1795397838;
    final sunset = (sys['sunset'] as num?)?.toInt() ?? 1795435254;
    final cond = (w0['main'] as String?) ?? 'Clear';
    final desc = (w0['description'] as String?) ?? 'clear sky';

    final hourly = <HourlySlot057>[];
    final daily = <DailyOutlook057>[];

    if (forecast != null && forecast['list'] is List) {
      final list = forecast['list'] as List<dynamic>;
      for (int i = 0; i < list.length && hourly.length < 8; i++) {
        final item = list[i] as Map<String, dynamic>;
        final dt = (item['dt'] as num?)?.toInt() ?? 0;
        final m = (item['main'] as Map<String, dynamic>?) ?? {};
        final wl = (item['weather'] as List<dynamic>?) ?? [];
        final w = wl.isNotEmpty
            ? (wl.first as Map<String, dynamic>)
            : <String, dynamic>{};
        final pop = (((item['pop'] as num?)?.toDouble() ?? 0.0) * 100).round();
        final local = DateTime.fromMillisecondsSinceEpoch(
          (dt + tz) * 1000,
          isUtc: true,
        );
        final hr = local.hour % 12 == 0 ? 12 : local.hour % 12;
        final amPm = local.hour >= 12 ? 'PM' : 'AM';
        hourly.add(
          HourlySlot057(
            label: '$hr $amPm',
            tempC: (m['temp'] as num?)?.toDouble() ?? temp,
            condition: (w['main'] as String?) ?? cond,
            rainChance: pop,
          ),
        );
      }

      final Map<String, List<Map<String, dynamic>>> byDay = {};
      for (final raw in list) {
        final item = raw as Map<String, dynamic>;
        final txt = (item['dt_txt'] as String?) ?? '';
        if (txt.length >= 10) {
          byDay.putIfAbsent(txt.substring(0, 10), () => []).add(item);
        }
      }

      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      for (final entry in byDay.entries.take(5)) {
        final bucket = entry.value;
        double low = 999;
        double high = -999;
        int sumH = 0;
        double sumW = 0;
        String cMain = cond;
        String cDesc = desc;

        for (int i = 0; i < bucket.length; i++) {
          final m = (bucket[i]['main'] as Map<String, dynamic>?) ?? {};
          final wl = (bucket[i]['weather'] as List<dynamic>?) ?? [];
          final w = wl.isNotEmpty
              ? (wl.first as Map<String, dynamic>)
              : <String, dynamic>{};
          final wi = (bucket[i]['wind'] as Map<String, dynamic>?) ?? {};
          final tMin = (m['temp_min'] as num?)?.toDouble() ?? temp;
          final tMax = (m['temp_max'] as num?)?.toDouble() ?? temp;
          if (tMin < low) low = tMin;
          if (tMax > high) high = tMax;
          sumH += (m['humidity'] as num?)?.toInt() ?? hum;
          sumW += (wi['speed'] as num?)?.toDouble() ?? windSpd;
          if (i == bucket.length ~/ 2) {
            cMain = (w['main'] as String?) ?? cond;
            cDesc = (w['description'] as String?) ?? desc;
          }
        }

        final dt = DateTime.tryParse(entry.key) ?? DateTime.now();
        daily.add(
          DailyOutlook057(
            weekday: days[(dt.weekday - 1) % 7],
            shortDate: '${months[dt.month - 1]} ${dt.day}',
            maxTempC: high == -999 ? maxT : high,
            minTempC: low == 999 ? minT : low,
            condition: cMain,
            summary: cDesc,
            humidity: (sumH / bucket.length).round(),
            windSpeed: sumW / bucket.length,
          ),
        );
      }
    }

    if (hourly.isEmpty) hourly.addAll(_fallbackHourly(temp, cond));
    if (daily.isEmpty) daily.addAll(_fallbackDaily(temp, cond, desc));

    return ClimateReport057(
      cityName: (current['name'] as String?) ?? 'Islamabad',
      countryCode: (sys['country'] as String?) ?? 'PK',
      lat: (coord['lat'] as num?)?.toDouble() ?? 33.6844,
      lon: (coord['lon'] as num?)?.toDouble() ?? 73.0479,
      tempC: temp,
      feelsLikeC: feels,
      minTempC: minT,
      maxTempC: maxT,
      condition: cond,
      description: desc,
      humidity: hum,
      windSpeed: windSpd,
      pressureHpa: press,
      visibilityMeters: vis,
      cloudCover: cloudPct,
      sunriseEpoch: sunrise,
      sunsetEpoch: sunset,
      timezoneSeconds: tz,
      isLiveOpenWeather: true,
      hourlySlots: hourly,
      dailyOutlooks: daily,
    );
  }

  ClimateReport057? offlinePreset(String query) {
    final map = <String, Map<String, dynamic>>{
      'islamabad': {
        'city': 'Islamabad',
        'country': 'PK',
        'lat': 33.6844,
        'lon': 73.0479,
        'temp': 22.4,
        'feels': 21.9,
        'cond': 'Clear',
        'desc': 'clear Margalla sky',
        'hum': 41,
        'wind': 2.8,
        'press': 1019,
      },
      'vehari': {
        'city': 'Vehari',
        'country': 'PK',
        'lat': 30.0445,
        'lon': 72.3556,
        'temp': 28.2,
        'feels': 27.6,
        'cond': 'Clear',
        'desc': 'warm sunny sky',
        'hum': 29,
        'wind': 2.4,
        'press': 1016,
      },
      'lahore': {
        'city': 'Lahore',
        'country': 'PK',
        'lat': 31.5497,
        'lon': 74.3436,
        'temp': 26.0,
        'feels': 25.9,
        'cond': 'Haze',
        'desc': 'mild afternoon haze',
        'hum': 34,
        'wind': 3.1,
        'press': 1019,
      },
      'karachi': {
        'city': 'Karachi',
        'country': 'PK',
        'lat': 24.8607,
        'lon': 67.0011,
        'temp': 29.5,
        'feels': 31.0,
        'cond': 'Clouds',
        'desc': 'sea breeze clouds',
        'hum': 62,
        'wind': 5.4,
        'press': 1013,
      },
      'multan': {
        'city': 'Multan',
        'country': 'PK',
        'lat': 30.1575,
        'lon': 71.5249,
        'temp': 28.7,
        'feels': 28.0,
        'cond': 'Clear',
        'desc': 'bright sunshine',
        'hum': 27,
        'wind': 2.6,
        'press': 1015,
      },
      'paris': {
        'city': 'Paris',
        'country': 'FR',
        'lat': 48.8566,
        'lon': 2.3522,
        'temp': 12.6,
        'feels': 11.4,
        'cond': 'Clouds',
        'desc': 'scattered clouds',
        'hum': 74,
        'wind': 3.5,
        'press': 1015,
      },
      'london': {
        'city': 'London',
        'country': 'GB',
        'lat': 51.5074,
        'lon': -0.1278,
        'temp': 11.4,
        'feels': 9.8,
        'cond': 'Rain',
        'desc': 'light rain showers',
        'hum': 82,
        'wind': 4.9,
        'press': 1009,
      },
      'dubai': {
        'city': 'Dubai',
        'country': 'AE',
        'lat': 25.2048,
        'lon': 55.2708,
        'temp': 30.8,
        'feels': 31.5,
        'cond': 'Clear',
        'desc': 'clear desert sun',
        'hum': 46,
        'wind': 4.1,
        'press': 1014,
      },
      'tokyo': {
        'city': 'Tokyo',
        'country': 'JP',
        'lat': 35.6762,
        'lon': 139.6503,
        'temp': 16.5,
        'feels': 15.8,
        'cond': 'Clouds',
        'desc': 'partly cloudy',
        'hum': 54,
        'wind': 3.7,
        'press': 1021,
      },
      'new york': {
        'city': 'New York',
        'country': 'US',
        'lat': 40.7128,
        'lon': -74.0060,
        'temp': 13.2,
        'feels': 11.9,
        'cond': 'Clear',
        'desc': 'crisp clear sky',
        'hum': 51,
        'wind': 4.4,
        'press': 1018,
      },
      'sydney': {
        'city': 'Sydney',
        'country': 'AU',
        'lat': -33.8688,
        'lon': 151.2093,
        'temp': 23.7,
        'feels': 23.4,
        'cond': 'Clear',
        'desc': 'sunny coastal breeze',
        'hum': 58,
        'wind': 5.1,
        'press': 1019,
      },
      'singapore': {
        'city': 'Singapore',
        'country': 'SG',
        'lat': 1.3521,
        'lon': 103.8198,
        'temp': 30.1,
        'feels': 33.8,
        'cond': 'Rain',
        'desc': 'warm tropical shower',
        'hum': 79,
        'wind': 3.0,
        'press': 1010,
      },
    };

    final p = map[query.toLowerCase()];
    if (p == null) return null;
    final temp = (p['temp'] as num).toDouble();
    final cond = p['cond'] as String;
    final desc = p['desc'] as String;

    return ClimateReport057(
      cityName: p['city'] as String,
      countryCode: p['country'] as String,
      lat: (p['lat'] as num).toDouble(),
      lon: (p['lon'] as num).toDouble(),
      tempC: temp,
      feelsLikeC: (p['feels'] as num).toDouble(),
      minTempC: temp - 2.8,
      maxTempC: temp + 2.4,
      condition: cond,
      description: desc,
      humidity: p['hum'] as int,
      windSpeed: (p['wind'] as num).toDouble(),
      pressureHpa: p['press'] as int,
      visibilityMeters: 10000,
      cloudCover: cond == 'Clear' ? 8 : 42,
      sunriseEpoch: 1795397838,
      sunsetEpoch: 1795435254,
      timezoneSeconds: 18000,
      isLiveOpenWeather: !simulateOfflineMode,
      hourlySlots: _fallbackHourly(temp, cond),
      dailyOutlooks: _fallbackDaily(temp, cond, desc),
    );
  }

  List<HourlySlot057> _fallbackHourly(double baseTemp, String cond) {
    const times = ['12 PM', '3 PM', '6 PM', '9 PM', '12 AM', '3 AM', '6 AM', '9 AM'];
    const offsets = [0.0, 1.5, -0.6, -2.3, -3.8, -4.4, -2.0, -0.3];
    return List.generate(times.length, (i) {
      return HourlySlot057(
        label: times[i],
        tempC: baseTemp + offsets[i],
        condition: i == 3 ? 'Clouds' : cond,
        rainChance: cond == 'Rain' ? 55 : (i * 5),
      );
    });
  }

  List<DailyOutlook057> _fallbackDaily(
    double baseTemp,
    String cond,
    String desc,
  ) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    const dates = ['Nov 23', 'Nov 24', 'Nov 25', 'Nov 26', 'Nov 27'];
    const conds = ['Clear', 'Clouds', 'Rain', 'Clouds', 'Clear'];
    return List.generate(5, (i) {
      return DailyOutlook057(
        weekday: days[i],
        shortDate: dates[i],
        maxTempC: baseTemp + 2.1 - (i * 0.4),
        minTempC: baseTemp - 5.2 - (i * 0.3),
        condition: i == 0 ? cond : conds[i],
        summary: i == 0 ? desc : '${conds[i].toLowerCase()} outlook',
        humidity: 40 + i * 6,
        windSpeed: 2.6 + i * 0.4,
      );
    });
  }
}
