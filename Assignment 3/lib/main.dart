// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/climate_report_057.dart';
import 'services/open_weather_client_057.dart';
import 'sky_breeze_theme_057.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SkyBreeze057App());
}

class SkyBreeze057App extends StatelessWidget {
  final String initialCity;
  final int initialPageIndex;
  final String? initialExplorerError;

  const SkyBreeze057App({
    super.key,
    this.initialCity = 'Islamabad',
    this.initialPageIndex = 0,
    this.initialExplorerError,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SkyBreeze 057 — Nordic Botanical Weather Studio',
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        scaffoldBackgroundColor: SkyBreezeTheme057.canvasLinen,
        colorScheme: ColorScheme.fromSeed(
          seedColor: SkyBreezeTheme057.forestPine,
          primary: SkyBreezeTheme057.forestPine,
          secondary: SkyBreezeTheme057.terracottaPeach,
          surface: SkyBreezeTheme057.cardIvory,
        ),
      ),
      home: SkyBreezeShell057(
        initialCity: initialCity,
        initialPageIndex: initialPageIndex,
        initialExplorerError: initialExplorerError,
      ),
    );
  }
}

class SkyBreezeShell057 extends StatefulWidget {
  final String initialCity;
  final int initialPageIndex;
  final String? initialExplorerError;

  const SkyBreezeShell057({
    super.key,
    this.initialCity = 'Islamabad',
    this.initialPageIndex = 0,
    this.initialExplorerError,
  });

  @override
  State<SkyBreezeShell057> createState() => _SkyBreezeShell057State();
}

class _SkyBreezeShell057State extends State<SkyBreezeShell057> {
  final OpenWeatherClient057 _client = OpenWeatherClient057();
  final TextEditingController _topSearchCtrl = TextEditingController();
  final TextEditingController _directorySearchCtrl = TextEditingController();
  final TextEditingController _apiKeyCtrl = TextEditingController(
    text: OpenWeatherClient057.defaultApiKey,
  );

  late int _selectedIndex;
  int _activeHourlySlot = 0;
  ClimateReport057? _report;
  bool _loading = true;
  bool _fahrenheit = false;
  String _homeAlert = '';
  String _explorerAlert = '';
  List<String> _bookmarkedCities = ['Islamabad', 'Vehari', 'Lahore', 'Paris'];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialPageIndex;
    _report = _client.offlinePreset(widget.initialCity);
    _loading = _report == null;
    if (widget.initialExplorerError != null) {
      _explorerAlert = widget.initialExplorerError!;
      _directorySearchCtrl.text = 'UnknownTown404';
    }
    _restorePrefsAndFetch();
  }

  @override
  void dispose() {
    _topSearchCtrl.dispose();
    _directorySearchCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _restorePrefsAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('bookmarks_057');
      final isF = prefs.getBool('fahrenheit_057');
      if (saved != null && saved.isNotEmpty) {
        _bookmarkedCities = saved;
      }
      if (isF != null) {
        _fahrenheit = isF;
      }
    } catch (_) {}
    await loadCityClimate(widget.initialCity, navigateToHome: false);
  }

  Future<void> _savePrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('bookmarks_057', _bookmarkedCities);
      await prefs.setBool('fahrenheit_057', _fahrenheit);
    } catch (_) {}
  }

  Future<void> loadCityClimate(
    String rawCity, {
    bool navigateToHome = true,
    bool fromExplorer = false,
  }) async {
    final city = rawCity.trim();
    if (city.isEmpty) {
      setState(() {
        if (fromExplorer) {
          _explorerAlert = 'Please type a city name before tapping Search.';
        } else {
          _homeAlert = 'Please type a city name before tapping Search.';
        }
      });
      return;
    }

    setState(() {
      if (_report == null) _loading = true;
      _homeAlert = '';
      if (fromExplorer) {
        _explorerAlert = '';
      }
    });

    try {
      final data = await _client.getWeatherByCity(city);
      if (!mounted) return;
      setState(() {
        _report = data;
        _loading = false;
        _activeHourlySlot = 0;
        _homeAlert = '';
        _explorerAlert = '';
        if (navigateToHome) {
          _selectedIndex = 0;
        }
      });
    } on ClimateApiError057 catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (fromExplorer) {
          _explorerAlert = e.message;
        } else {
          _homeAlert = e.message;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        final err = 'Connection error while fetching weather: $e';
        if (fromExplorer) {
          _explorerAlert = err;
        } else {
          _homeAlert = err;
        }
      });
    }
  }

  Future<void> _syncCampusGps() async {
    setState(() {
      _homeAlert = '';
    });
    try {
      final data = await _client.getWeatherByGps(33.6844, 73.0479);
      if (!mounted) return;
      setState(() {
        _report = data;
        _loading = false;
        _selectedIndex = 0;
      });
    } on ClimateApiError057 catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _homeAlert = e.message;
      });
    }
  }

  void _toggleBookmark(String city) {
    setState(() {
      if (_bookmarkedCities.contains(city)) {
        if (_bookmarkedCities.length > 1) {
          _bookmarkedCities.remove(city);
        }
      } else {
        _bookmarkedCities.add(city);
      }
    });
    _savePrefs();
  }

  String _degUnit() => _fahrenheit ? '°F' : '°C';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkyBreezeTheme057.canvasLinen,
      appBar: _buildEditorialAppBar(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                _buildTodaysSkyPage(),
                _buildCityExplorerPage(),
                _buildClimateStudioPage(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: SkyBreezeTheme057.cardIvory,
        indicatorColor: SkyBreezeTheme057.softOat,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            selectedIcon: Icon(
              Icons.wb_sunny_rounded,
              color: SkyBreezeTheme057.forestPine,
            ),
            label: "Today's Sky",
          ),
          NavigationDestination(
            icon: Icon(Icons.location_city_outlined),
            selectedIcon: Icon(
              Icons.location_city_rounded,
              color: SkyBreezeTheme057.forestPine,
            ),
            label: 'City Explorer',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(
              Icons.tune_rounded,
              color: SkyBreezeTheme057.forestPine,
            ),
            label: 'Climate Studio',
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildEditorialAppBar() {
    final live = _report?.isLiveOpenWeather ?? true;
    return AppBar(
      backgroundColor: SkyBreezeTheme057.cardIvory,
      surfaceTintColor: SkyBreezeTheme057.cardIvory,
      elevation: 0,
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: SkyBreezeTheme057.forestPine,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.eco_rounded,
              color: Color(0xFFFDE68A),
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SkyBreeze 057',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: SkyBreezeTheme057.charcoalInk,
                  ),
                ),
                Text(
                  'Samiya • FA24-BCS-057 • Nordic Botanical Climate Studio',
                  style: TextStyle(
                    fontSize: 11,
                    color: SkyBreezeTheme057.matchaSage,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 11),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: (live
                    ? SkyBreezeTheme057.matchaSage
                    : SkyBreezeTheme057.terracottaPeach)
                .withOpacity(0.14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: (live
                      ? SkyBreezeTheme057.matchaSage
                      : SkyBreezeTheme057.terracottaPeach)
                  .withOpacity(0.5),
            ),
          ),
          child: Center(
            child: Text(
              live ? 'LIVE API' : 'OFFLINE',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: live
                    ? SkyBreezeTheme057.forestPine
                    : SkyBreezeTheme057.terracottaPeach,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        TextButton(
          onPressed: () {
            setState(() => _fahrenheit = !_fahrenheit);
            _savePrefs();
          },
          child: Text(
            _degUnit(),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: SkyBreezeTheme057.forestPine,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Sync Current Location',
          onPressed: _syncCampusGps,
          icon: const Icon(
            Icons.near_me_rounded,
            color: SkyBreezeTheme057.terracottaPeach,
            size: 20,
          ),
        ),
      ],
    );
  }

  // ==================== PAGE 1: TODAY'S SKY ====================

  Widget _buildTodaysSkyPage() {
    if (_loading && _report == null) {
      return const Center(
        child: CircularProgressIndicator(color: SkyBreezeTheme057.forestPine),
      );
    }

    return RefreshIndicator(
      color: SkyBreezeTheme057.forestPine,
      onRefresh: () => loadCityClimate(_report?.cityName ?? 'Islamabad'),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopQuickSearchCard(),
            if (_homeAlert.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildAlertBanner(
                _homeAlert,
                onClose: () => setState(() => _homeAlert = ''),
                onRetry: () =>
                    loadCityClimate(_report?.cityName ?? 'Islamabad'),
              ),
            ],
            const SizedBox(height: 12),
            _buildBookmarkRibbon(),
            const SizedBox(height: 14),
            if (_report != null) ...[
              _buildEditorialHeroBanner(_report!),
              const SizedBox(height: 14),
              _buildComfortAdvisoryStrip(_report!),
              const SizedBox(height: 16),
              NordicRadialGaugesRow057(report: _report!),
              const SizedBox(height: 16),
              NordicHourlyWaveCard057(
                slots: _report!.hourlySlots,
                fahrenheit: _fahrenheit,
                activeSlot: _activeHourlySlot.clamp(
                  0,
                  _report!.hourlySlots.length - 1,
                ),
                onTapSlot: (idx) => setState(() => _activeHourlySlot = idx),
              ),
              const SizedBox(height: 18),
              _buildSectionHeading(
                '5-Day Botanical Climate Journal',
                Icons.calendar_today_rounded,
              ),
              const SizedBox(height: 10),
              _buildFiveDayTable(_report!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopQuickSearchCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: SkyBreezeTheme057.getEditorialCard(radius: 18),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            color: SkyBreezeTheme057.forestPine,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _topSearchCtrl,
              style: const TextStyle(
                color: SkyBreezeTheme057.charcoalInk,
                fontSize: 14,
              ),
              decoration: const InputDecoration(
                hintText: 'Search city weather (e.g., Islamabad, Vehari, Paris)...',
                hintStyle: TextStyle(
                  color: SkyBreezeTheme057.warmStone,
                  fontSize: 13,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
              onSubmitted: (v) {
                loadCityClimate(v);
                _topSearchCtrl.clear();
              },
            ),
          ),
          FilledButton(
            onPressed: () {
              loadCityClimate(_topSearchCtrl.text);
              _topSearchCtrl.clear();
            },
            style: FilledButton.styleFrom(
              backgroundColor: SkyBreezeTheme057.forestPine,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              minimumSize: const Size(64, 34),
            ),
            child: const Text(
              'Search',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookmarkRibbon() {
    final active = _report?.cityName.toLowerCase() ?? '';
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _bookmarkedCities.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final city = _bookmarkedCities[idx];
          final selected = city.toLowerCase() == active;
          return GestureDetector(
            onTap: () => loadCityClimate(city),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: selected
                    ? SkyBreezeTheme057.forestPine
                    : SkyBreezeTheme057.cardIvory,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? SkyBreezeTheme057.forestPine
                      : SkyBreezeTheme057.stoneBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.place_rounded,
                    size: 14,
                    color: selected
                        ? const Color(0xFFFDE68A)
                        : SkyBreezeTheme057.terracottaPeach,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    city,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? Colors.white
                          : SkyBreezeTheme057.charcoalInk,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEditorialHeroBanner(ClimateReport057 r) {
    final saved = _bookmarkedCities.contains(r.cityName);
    final unit = _degUnit();

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: SkyBreezeTheme057.getSkyHeaderGradient(r.condition),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: SkyBreezeTheme057.forestPine.withOpacity(0.24),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            r.cityName,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFFDF9),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE06D53),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            r.countryCode,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Lat ${r.lat.toStringAsFixed(2)}° N • Lon ${r.lon.toStringAsFixed(2)}° E • Visibility ${r.visibilityKm} km',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _toggleBookmark(r.cityName),
                icon: Icon(
                  saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: saved ? const Color(0xFFFDE68A) : Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${r.formatTemp(_fahrenheit).toStringAsFixed(1)}$unit',
                    style: const TextStyle(
                      fontSize: 50,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFFDF9),
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${r.condition} • ${r.description}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFDE68A),
                      ),
                    ),
                  ),
                ],
              ),
              SkyBreezeWeatherIllustration057(
                condition: r.condition,
                size: 94,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildBannerMiniStat(
                  'Feels Like',
                  '${r.formatFeelsLike(_fahrenheit).toStringAsFixed(1)}$unit',
                ),
                _buildBannerMiniStat(
                  'High / Low',
                  '${r.formatMax(_fahrenheit).toStringAsFixed(0)}° / ${r.formatMin(_fahrenheit).toStringAsFixed(0)}°',
                ),
                _buildBannerMiniStat(
                  'Sunrise / Sunset',
                  '${r.formatSunClock(r.sunriseEpoch)} • ${r.formatSunClock(r.sunsetEpoch)}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerMiniStat(String title, String val) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 10.5,
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFFFFFDF9),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildComfortAdvisoryStrip(ClimateReport057 r) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: SkyBreezeTheme057.getEditorialCard(
        borderColor: SkyBreezeTheme057.terracottaPeach.withOpacity(0.45),
        radius: 16,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.spa_rounded,
            color: SkyBreezeTheme057.terracottaPeach,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              r.comfortAdvisory,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: SkyBreezeTheme057.charcoalInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiveDayTable(ClimateReport057 r) {
    final unit = _degUnit();
    return Container(
      decoration: SkyBreezeTheme057.getEditorialCard(radius: 22),
      child: Column(
        children: List.generate(r.dailyOutlooks.length, (idx) {
          final d = r.dailyOutlooks[idx];
          final high =
              _fahrenheit ? (d.maxTempC * 9 / 5) + 32 : d.maxTempC;
          final low =
              _fahrenheit ? (d.minTempC * 9 / 5) + 32 : d.minTempC;
          final accent = SkyBreezeTheme057.accentForCondition(d.condition);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 68,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.weekday,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: SkyBreezeTheme057.charcoalInk,
                            ),
                          ),
                          Text(
                            d.shortDate,
                            style: const TextStyle(
                              fontSize: 11,
                              color: SkyBreezeTheme057.warmStone,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      SkyBreezeTheme057.iconForCondition(d.condition),
                      color: accent,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.condition,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                          Text(
                            'Humidity ${d.humidity}% • Wind ${d.windSpeed.toStringAsFixed(1)} m/s',
                            style: const TextStyle(
                              fontSize: 11,
                              color: SkyBreezeTheme057.warmStone,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${high.toStringAsFixed(0)}$unit',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: SkyBreezeTheme057.charcoalInk,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${low.toStringAsFixed(0)}$unit',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SkyBreezeTheme057.warmStone,
                      ),
                    ),
                  ],
                ),
              ),
              if (idx < r.dailyOutlooks.length - 1)
                const Divider(height: 1, color: SkyBreezeTheme057.softOat),
            ],
          );
        }),
      ),
    );
  }

  // ==================== PAGE 2: CITY EXPLORER ====================

  Widget _buildCityExplorerPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: SkyBreezeTheme057.getEditorialCard(radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Search Global & Pakistan Cities',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: SkyBreezeTheme057.charcoalInk,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Enter any city name to fetch live OpenWeatherMap temperature, radial gauges, hourly curve, and 5-day journal.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: SkyBreezeTheme057.warmStone,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _directorySearchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Enter city name (e.g., Vehari, Lahore, Paris)...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: SkyBreezeTheme057.forestPine,
                    ),
                    suffixIcon: _directorySearchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _directorySearchCtrl.clear();
                              setState(() => _explorerAlert = '');
                            },
                            icon: const Icon(Icons.clear_rounded),
                          )
                        : null,
                    filled: true,
                    fillColor: SkyBreezeTheme057.canvasLinen,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: SkyBreezeTheme057.stoneBorder,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (v) => loadCityClimate(
                    v,
                    navigateToHome: true,
                    fromExplorer: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => loadCityClimate(
                          _directorySearchCtrl.text,
                          navigateToHome: true,
                          fromExplorer: true,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: SkyBreezeTheme057.forestPine,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.cloud_download_rounded, size: 18),
                        label: const Text(
                          'Get Live Weather',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        _directorySearchCtrl.text = 'UnknownTown404';
                        loadCityClimate(
                          'UnknownTown404',
                          navigateToHome: false,
                          fromExplorer: true,
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SkyBreezeTheme057.berryRose,
                        side: const BorderSide(
                          color: SkyBreezeTheme057.berryRose,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.error_outline_rounded, size: 18),
                      label: const Text(
                        'Test Invalid City',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_explorerAlert.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildAlertBanner(
              _explorerAlert,
              onClose: () => setState(() => _explorerAlert = ''),
              onRetry: () => loadCityClimate(
                _directorySearchCtrl.text,
                navigateToHome: false,
                fromExplorer: true,
              ),
            ),
          ],
          const SizedBox(height: 18),
          _buildSectionHeading(
            'Curated Pakistan & International Destinations',
            Icons.explore_rounded,
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: OpenWeatherClient057.curatedCities.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.35,
            ),
            itemBuilder: (context, idx) {
              final item = OpenWeatherClient057.curatedCities[idx];
              final city = item['city']!;
              final region = item['region']!;
              final isCurrent =
                  _report?.cityName.toLowerCase() == city.toLowerCase();
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => loadCityClimate(city, navigateToHome: true),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: SkyBreezeTheme057.getEditorialCard(
                    borderColor: isCurrent
                        ? SkyBreezeTheme057.forestPine
                        : SkyBreezeTheme057.stoneBorder,
                    radius: 16,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: SkyBreezeTheme057.softOat,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: SkyBreezeTheme057.terracottaPeach,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              city,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: SkyBreezeTheme057.charcoalInk,
                              ),
                            ),
                            Text(
                              region,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: SkyBreezeTheme057.warmStone,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ==================== PAGE 3: CLIMATE STUDIO ====================

  Widget _buildClimateStudioPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: SkyBreezeTheme057.getEditorialCard(radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'OpenWeatherMap API Configuration',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: SkyBreezeTheme057.charcoalInk,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _apiKeyCtrl,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: SkyBreezeTheme057.charcoalInk,
                  ),
                  decoration: InputDecoration(
                    labelText: 'OpenWeatherMap API Key',
                    prefixIcon: const Icon(
                      Icons.key_rounded,
                      color: SkyBreezeTheme057.forestPine,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    _client.apiKey = _apiKeyCtrl.text.trim();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('OpenWeatherMap API Key saved.'),
                      ),
                    );
                    loadCityClimate(_report?.cityName ?? 'Islamabad');
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: SkyBreezeTheme057.forestPine,
                  ),
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: const Text('Save & Refresh Forecast'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: SkyBreezeTheme057.getEditorialCard(radius: 20),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'Use Fahrenheit (°F) Temperature Scale',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: SkyBreezeTheme057.charcoalInk,
                    ),
                  ),
                  subtitle: const Text(
                    'Switch between Celsius (°C) and Fahrenheit (°F)',
                  ),
                  value: _fahrenheit,
                  activeColor: SkyBreezeTheme057.forestPine,
                  onChanged: (v) {
                    setState(() => _fahrenheit = v);
                    _savePrefs();
                  },
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text(
                    'Simulate No-Internet Error State',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: SkyBreezeTheme057.charcoalInk,
                    ),
                  ),
                  subtitle: const Text(
                    'Demonstrates friendly offline/network error handling',
                  ),
                  value: _client.simulateOfflineMode,
                  activeColor: SkyBreezeTheme057.berryRose,
                  onChanged: (v) {
                    setState(() => _client.simulateOfflineMode = v);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: SkyBreezeTheme057.forestPine),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: SkyBreezeTheme057.charcoalInk,
          ),
        ),
      ],
    );
  }

  Widget _buildAlertBanner(
    String msg, {
    required VoidCallback onClose,
    required VoidCallback onRetry,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: SkyBreezeTheme057.berryRose.withOpacity(0.55),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: SkyBreezeTheme057.berryRose,
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Weather Lookup Error',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: SkyBreezeTheme057.berryRose,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  msg,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: SkyBreezeTheme057.charcoalInk,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Retry',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }
}
