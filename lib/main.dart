import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const PulsarRebuildApp());

class PulsarRebuildApp extends StatelessWidget {
  const PulsarRebuildApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TVPulsar',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF080A10),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFE50914),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
          fontFamily: 'Inter',
        ),
        home: const BrowseScreen(),
      );
}

class Channel {
  final String id;
  final String name;
  final String category;
  final String country;
  final String program;
  final String logoAsset;
  final String logoUrl;
  final int viewers;
  final bool featured;

  Channel.fromJson(Map<String, dynamic> json)
      : id = (json['id'] ?? json['name'] ?? '').toString(),
        name = (json['name'] ?? 'Channel').toString(),
        category = (json['category'] ?? 'Other').toString(),
        country = (json['country'] ?? '').toString(),
        program = (json['program'] ?? '').toString(),
        logoAsset = (json['logoAsset'] ?? json['icon'] ?? '').toString(),
        logoUrl = (json['logoUrl'] ?? '').toString(),
        viewers = json['viewers'] is num ? (json['viewers'] as num).round() : 0,
        featured = json['isFeatured'] == true;
}

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  List<Channel> channels = <Channel>[];
  final Set<String> favorites = <String>{};
  int selectedTab = 0;
  String selectedCategory = 'All';
  String selectedCountry = 'All';
  String query = '';
  bool loading = true;
  String? loadError;

  @override
  void initState() {
    super.initState();
    _loadChannels();
  }

  Future<void> _loadChannels() async {
    try {
      final raw = await rootBundle.loadString('assets/data/channels.json');
      final decoded = jsonDecode(raw);
      if (decoded is! List) throw const FormatException('Channel data is not a list');
      final loaded = decoded
          .whereType<Map<String, dynamic>>()
          .map(Channel.fromJson)
          .toList();
      if (!mounted) return;
      setState(() {
        channels = loaded;
        loading = false;
        loadError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadError = 'Unable to load channels. Check the bundled data file.';
      });
    }
  }

  List<String> get categories => <String>{
        'All',
        ...channels.map((channel) => channel.category).where((value) => value.isNotEmpty),
      }.toList()
        ..sort((a, b) => a == 'All' ? -1 : b == 'All' ? 1 : a.compareTo(b));

  List<String> get countries => <String>{
        'All',
        ...channels.map((channel) => channel.country).where((value) => value.isNotEmpty),
      }.toList()
        ..sort((a, b) => a == 'All' ? -1 : b == 'All' ? 1 : a.compareTo(b));

  List<Channel> get filtered {
    final needle = query.trim().toLowerCase();
    return channels.where((channel) {
      final categoryMatch = selectedCategory == 'All' || channel.category == selectedCategory;
      final countryMatch = selectedCountry == 'All' || channel.country == selectedCountry;
      final textMatch = needle.isEmpty ||
          channel.name.toLowerCase().contains(needle) ||
          channel.category.toLowerCase().contains(needle);
      final favoriteMatch = selectedTab != 2 || favorites.contains(channel.id);
      return categoryMatch && countryMatch && textMatch && favoriteMatch;
    }).toList();
  }

  List<Channel> get featuredChannels => channels.where((channel) => channel.featured).take(12).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadChannels,
                color: const Color(0xFFE50914),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: <Widget>[
                    SliverToBoxAdapter(child: _topBar()),
                    if (selectedTab == 0) ...[
                      SliverToBoxAdapter(child: _hero()),
                      if (featuredChannels.isNotEmpty)
                        SliverToBoxAdapter(child: _featuredRail()),
                    ],
                    SliverToBoxAdapter(child: _sectionHeader()),
                    SliverToBoxAdapter(child: _filters()),
                    if (loadError != null)
                      SliverToBoxAdapter(child: _errorBanner())
                    else if (filtered.isEmpty)
                      SliverFillRemaining(hasScrollBody: false, child: _emptyState())
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final channel = filtered[index];
                              return ChannelCard(
                                channel: channel,
                                isFavorite: favorites.contains(channel.id),
                                onFavorite: () => _toggleFavorite(channel),
                                onTap: () => _showInfo(channel),
                              );
                            },
                            childCount: filtered.length,
                          ),
                          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: MediaQuery.sizeOf(context).width > 700 ? 245 : 220,
                            mainAxisExtent: 185,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) => setState(() {
          selectedTab = index;
          if (index == 0) {
            selectedCategory = 'All';
            selectedCountry = 'All';
          }
        }),
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.live_tv_outlined), selectedIcon: Icon(Icons.live_tv), label: 'Channels'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Favorites'),
        ],
      ),
    );
  }

  Widget _topBar() => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Row(
          children: <Widget>[
            const Icon(Icons.bolt_rounded, color: Color(0xFFE50914), size: 30),
            const SizedBox(width: 7),
            const Text('TVPULSAR', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
            const Spacer(),
            SizedBox(
              width: MediaQuery.sizeOf(context).width > 600 ? 300 : 155,
              height: 42,
              child: TextField(
                onChanged: (value) => setState(() => query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search channels',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: const Color(0xFF171923),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _hero() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).width > 700 ? 245 : 185,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Image.asset('assets/art/matches-hero.jpg', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: const Color(0xFF20243A))),
                Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: <Color>[Color(0xF0080A10), Color(0x24080A10)], begin: Alignment.centerLeft, end: Alignment.centerRight))),
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: const <Widget>[
                    Text('LIVE SPORTS & TV', style: TextStyle(color: Color(0xFFFF6B72), fontWeight: FontWeight.bold, letterSpacing: 2)),
                    SizedBox(height: 8),
                    Text('Your screen.\nYour lineup.', style: TextStyle(fontSize: 30, height: 1.05, fontWeight: FontWeight.w900)),
                    SizedBox(height: 8),
                    Text('Browse live channels by category and country', style: TextStyle(color: Colors.white70)),
                  ]),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _featuredRail() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(padding: EdgeInsets.fromLTRB(20, 22, 20, 10), child: Text('Featured now', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),
          SizedBox(
            height: 132,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              scrollDirection: Axis.horizontal,
              itemCount: featuredChannels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, index) {
                final channel = featuredChannels[index];
                return SizedBox(width: 188, child: _featuredCard(channel));
              },
            ),
          ),
        ],
      );

  Widget _featuredCard(Channel channel) => Material(
        color: const Color(0xFF171923),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => _showInfo(channel),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: <Widget>[
              SizedBox(width: 55, height: 55, child: _logoFor(channel)),
              const SizedBox(width: 9),
              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text(channel.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 5),
                Text(channel.viewers > 0 ? '${channel.viewers} watching' : 'LIVE', style: const TextStyle(color: Color(0xFFFF5A64), fontSize: 11, fontWeight: FontWeight.bold)),
              ])),
            ]),
          ),
        ),
      );

  Widget _sectionHeader() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
        child: Row(children: <Widget>[
          Text(selectedTab == 2 ? 'My favorites' : selectedTab == 1 ? 'Live channels' : 'All channels', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Spacer(),
          Text('${filtered.length} channels', style: const TextStyle(color: Colors.white54)),
        ]),
      );

  Widget _filters() => Column(children: <Widget>[
        SizedBox(height: 46, child: ListView.separated(padding: const EdgeInsets.symmetric(horizontal: 18), scrollDirection: Axis.horizontal, itemCount: categories.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, index) {
          final category = categories[index];
          final active = selectedCategory == category;
          return ChoiceChip(label: Text(category), selected: active, onSelected: (_) => setState(() => selectedCategory = category), selectedColor: const Color(0xFFE50914), backgroundColor: const Color(0xFF171923), labelStyle: TextStyle(color: active ? Colors.white : Colors.white70));
        })),
        if (countries.length > 1) SizedBox(height: 43, child: ListView.separated(padding: const EdgeInsets.fromLTRB(18, 2, 18, 0), scrollDirection: Axis.horizontal, itemCount: countries.length, separatorBuilder: (_, __) => const SizedBox(width: 7), itemBuilder: (_, index) {
          final country = countries[index];
          final active = selectedCountry == country;
          return FilterChip(label: Text(country), selected: active, onSelected: (_) => setState(() => selectedCountry = country), selectedColor: const Color(0xFF4B1D24), backgroundColor: const Color(0xFF11131B), labelStyle: TextStyle(color: active ? Colors.white : Colors.white60));
        })),
      ]);

  Widget _errorBanner() => Padding(padding: const EdgeInsets.all(20), child: Card(color: const Color(0xFF31161A), child: ListTile(leading: const Icon(Icons.error_outline, color: Colors.redAccent), title: Text(loadError!), trailing: IconButton(onPressed: _loadChannels, icon: const Icon(Icons.refresh)))));

  Widget _emptyState() => Center(child: Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[const Icon(Icons.tv_off_outlined, size: 54, color: Colors.white38), const SizedBox(height: 12), Text(selectedTab == 2 ? 'No favorites yet' : 'No channels found', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 6), const Text('Try another search or filter.', style: TextStyle(color: Colors.white54))])));

  void _toggleFavorite(Channel channel) => setState(() {
        if (!favorites.add(channel.id)) favorites.remove(channel.id);
      });

  void _showInfo(Channel channel) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF151721),
        showDragHandle: true,
        builder: (_) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(22, 4, 22, 22), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Row(children: <Widget>[SizedBox(width: 70, height: 70, child: _logoFor(channel)), const SizedBox(width: 14), Expanded(child: Text(channel.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold))), IconButton(onPressed: () { _toggleFavorite(channel); Navigator.pop(context); }, icon: Icon(favorites.contains(channel.id) ? Icons.favorite : Icons.favorite_border, color: const Color(0xFFE50914))) ]),
          const SizedBox(height: 12),
          Text('${channel.category}${channel.country.isNotEmpty ? ' • ${channel.country}' : ''}', style: const TextStyle(color: Colors.white70)),
          if (channel.program.isNotEmpty) ...[const SizedBox(height: 6), Text(channel.program, style: const TextStyle(color: Colors.white54))],
          const SizedBox(height: 16),
          const Text('Playback is not enabled in this reconstruction. Add only a stream URL that you own or are authorized to use.', style: TextStyle(color: Colors.white54, height: 1.35)),
        ]))),
      );

  Widget _logoFor(Channel channel) {
    const fallback = Icon(Icons.live_tv_rounded, size: 36, color: Color(0xFFFF6B72));
    final source = channel.logoAsset.isNotEmpty ? channel.logoAsset : channel.logoUrl;
    if (source.isEmpty) return fallback;
    final remote = source.startsWith('http://') || source.startsWith('https://');
    return remote ? Image.network(source, fit: BoxFit.contain, errorBuilder: (_, __, ___) => fallback) : Image.asset('assets/$source', fit: BoxFit.contain, errorBuilder: (_, __, ___) => fallback);
  }
}

class ChannelCard extends StatelessWidget {
  final Channel channel;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const ChannelCard({super.key, required this.channel, required this.isFavorite, required this.onFavorite, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF171923),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              Row(children: <Widget>[const Spacer(), IconButton(visualDensity: VisualDensity.compact, onPressed: onFavorite, icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, size: 19, color: isFavorite ? const Color(0xFFE50914) : Colors.white54))]),
              Expanded(child: Center(child: _logo())),
              const SizedBox(height: 8),
              Text(channel.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(channel.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ]),
          ),
        ),
      );

  Widget _logo() {
    const fallback = Icon(Icons.live_tv_rounded, size: 42, color: Color(0xFFFF6B72));
    final source = channel.logoAsset.isNotEmpty ? channel.logoAsset : channel.logoUrl;
    if (source.isEmpty) return fallback;
    final remote = source.startsWith('http://') || source.startsWith('https://');
    return remote ? Image.network(source, fit: BoxFit.contain, errorBuilder: (_, __, ___) => fallback) : Image.asset('assets/$source', fit: BoxFit.contain, errorBuilder: (_, __, ___) => fallback);
  }
}
