class ClimateApiError057 implements Exception {
  final String message;
  final int statusCode;

  const ClimateApiError057(this.message, {this.statusCode = 500});

  @override
  String toString() => message;
}

class HourlySlot057 {
  final String label;
  final double tempC;
  final String condition;
  final int rainChance;

  const HourlySlot057({
    required this.label,
    required this.tempC,
    required this.condition,
    required this.rainChance,
  });
}

class DailyOutlook057 {
  final String weekday;
  final String shortDate;
  final double maxTempC;
  final double minTempC;
  final String condition;
  final String summary;
  final int humidity;
  final double windSpeed;

  const DailyOutlook057({
    required this.weekday,
    required this.shortDate,
    required this.maxTempC,
    required this.minTempC,
    required this.condition,
    required this.summary,
    required this.humidity,
    required this.windSpeed,
  });
}

class ClimateReport057 {
  final String cityName;
  final String countryCode;
  final double lat;
  final double lon;
  final double tempC;
  final double feelsLikeC;
  final double minTempC;
  final double maxTempC;
  final String condition;
  final String description;
  final int humidity;
  final double windSpeed;
  final int pressureHpa;
  final int visibilityMeters;
  final int cloudCover;
  final int sunriseEpoch;
  final int sunsetEpoch;
  final int timezoneSeconds;
  final bool isLiveOpenWeather;
  final List<HourlySlot057> hourlySlots;
  final List<DailyOutlook057> dailyOutlooks;

  const ClimateReport057({
    required this.cityName,
    required this.countryCode,
    required this.lat,
    required this.lon,
    required this.tempC,
    required this.feelsLikeC,
    required this.minTempC,
    required this.maxTempC,
    required this.condition,
    required this.description,
    required this.humidity,
    required this.windSpeed,
    required this.pressureHpa,
    required this.visibilityMeters,
    required this.cloudCover,
    required this.sunriseEpoch,
    required this.sunsetEpoch,
    required this.timezoneSeconds,
    required this.isLiveOpenWeather,
    required this.hourlySlots,
    required this.dailyOutlooks,
  });

  double formatTemp(bool fahrenheit) =>
      fahrenheit ? (tempC * 9 / 5) + 32 : tempC;

  double formatFeelsLike(bool fahrenheit) =>
      fahrenheit ? (feelsLikeC * 9 / 5) + 32 : feelsLikeC;

  double formatMin(bool fahrenheit) =>
      fahrenheit ? (minTempC * 9 / 5) + 32 : minTempC;

  double formatMax(bool fahrenheit) =>
      fahrenheit ? (maxTempC * 9 / 5) + 32 : maxTempC;

  String get visibilityKm => (visibilityMeters / 1000.0).toStringAsFixed(1);

  String get comfortAdvisory {
    if (tempC >= 32) {
      return 'Warm daylight conditions — stay hydrated and wear light fabrics.';
    } else if (tempC <= 14) {
      return 'Cool breeze outdoors — a light jacket or sweater is recommended.';
    }
    return 'Pleasant outdoor comfort index — ideal weather for campus & travel.';
  }

  String formatSunClock(int epochSec) {
    final dt = DateTime.fromMillisecondsSinceEpoch(
      (epochSec + timezoneSeconds) * 1000,
      isUtc: true,
    );
    final hr = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final suffix = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hr:$min $suffix';
  }
}
