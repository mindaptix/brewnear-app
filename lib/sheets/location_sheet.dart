import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class LocationSheet extends ConsumerStatefulWidget {
  const LocationSheet({super.key});

  @override
  ConsumerState<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends ConsumerState<LocationSheet> {
  final _search = TextEditingController();
  Timer? _debounce;
  int _searchGeneration = 0;
  bool _busy = false;
  bool _searching = false;
  String? _error;
  List<Map<String, dynamic>> _places = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadNearby());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadNearby() async {
    final generation = ++_searchGeneration;
    setState(() => _searching = true);
    final places = await ref.read(appProvider.notifier).fetchNearbyPlaces();
    if (!mounted || generation != _searchGeneration) return;
    setState(() {
      _places = places;
      _searching = false;
    });
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      _loadNearby();
      return;
    }
    final generation = ++_searchGeneration;
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final places = await ref
          .read(appProvider.notifier)
          .searchRealPlaces(value);
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _places = places;
        _searching = false;
      });
    });
  }

  Future<void> _useGps() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(appProvider.notifier)
        .fetchAndUseCurrentLocation();
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Future<void> _choose(Future<bool> Function(AppNotifier) save) async {
    if (_busy) return;
    setState(() => _busy = true);
    final saved = await save(ref.read(appProvider.notifier));
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  void _selectPlace(Map<String, dynamic> place) {
    final lat = (place['latitude'] as num?)?.toDouble();
    final lng = (place['longitude'] as num?)?.toDouble();
    final name = place['name'] as String?;
    if (name == null || name.isEmpty || lat == null || lng == null) return;
    _choose((n) => n.setCurrentLocation(name: name, lat: lat, lng: lng));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final searching = _search.text.trim().length >= 2;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height:
            (MediaQuery.sizeOf(context).height - keyboard) *
            (keyboard > 0 ? 0.95 : 0.78),
        child: Material(
          color: AppColors.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 5,
                    margin: const EdgeInsets.only(top: 10, bottom: 18),
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Choose your location',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Find people around your selected place',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _search,
                    onChanged: _onSearch,
                    decoration: InputDecoration(
                      hintText: 'Search area, building or café',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: AppColors.line),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.my_location_rounded,
                          color: AppColors.brandDeep,
                        ),
                        title: Text(
                          _busy
                              ? 'Finding your location…'
                              : 'Use current location',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandDeep,
                          ),
                        ),
                        subtitle: const Text(
                          'Only your area is saved, to about 100 m',
                        ),
                        trailing: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: _busy ? null : _useGps,
                      ),
                      if (_error != null) ...[
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                          ),
                        ),
                        TextButton(
                          onPressed: Geolocator.openAppSettings,
                          child: const Text('Open app settings'),
                        ),
                      ],
                      if (!searching && state.currentLocationName != null)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.history_rounded),
                          title: Text(
                            state.currentLocationName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: const Text('Your selected location'),
                          trailing: const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.brandDeep,
                          ),
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      if (!searching && kBuildings.isNotEmpty) ...[
                        const Divider(),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 9),
                          child: Text(
                            'BUILDINGS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        ...kBuildings.map(
                          (building) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.business_rounded,
                              color: AppColors.ink2,
                            ),
                            title: Text(
                              building.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: state.currentLocationName == building.name
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.brandDeep,
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              _choose((n) => n.setBuilding(building.index));
                            },
                          ),
                        ),
                      ],
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Text(
                          searching ? 'SEARCH RESULTS' : 'NEARBY PLACES',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      if (_searching)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      if (!_searching && _places.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            searching ? 'No matching places found.' : 'Search for a place or use your current location.',
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ),
                      if (!_searching)
                        ..._places.map(
                          (place) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.place_outlined,
                              color: AppColors.ink2,
                            ),
                            title: Text(
                              place['name']?.toString() ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(place['subtitle']?.toString() ?? ''),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _selectPlace(place),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
