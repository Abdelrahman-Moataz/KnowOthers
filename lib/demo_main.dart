// lib/demo_main.dart
// Preview build: runs the final KnowOthers design with sample data,
// no Firebase needed. Used to generate the web preview and screenshots.
import 'package:flutter/material.dart';

import 'models/app_user.dart';

void main() => runApp(const KnowOthersDemo());

const kRadiusSteps = [2.0, 5.0, 10.0, 25.0, 50.0, 100.0, -1.0];

class DemoPerson {
  final AppUser user;
  final double? distanceKm;
  const DemoPerson(this.user, this.distanceKm);
}

final demoPeople = [
  DemoPerson(
    const AppUser(id: '1', name: 'Sara Ahmed', email: '', locationShared: true, ratingAvg: 4.5, ratingCount: 12, categoryAvg: {}, photoUrl: 'assets/avatars/avatar1.png'),
    0.4,
  ),
  DemoPerson(
    const AppUser(id: '2', name: 'Omar Khaled', email: '', locationShared: true, ratingAvg: 3.5, ratingCount: 8, categoryAvg: {}, photoUrl: 'assets/avatars/avatar2.png'),
    1.2,
  ),
  DemoPerson(
    const AppUser(id: '3', name: 'Mona Adel', email: '', locationShared: true, ratingAvg: 5.0, ratingCount: 3, categoryAvg: {}, photoUrl: 'assets/avatars/avatar3.png'),
    3.8,
  ),
  DemoPerson(
    const AppUser(id: '4', name: 'Karim Samy', email: '', locationShared: true, ratingAvg: 0, ratingCount: 0, categoryAvg: {}, photoUrl: 'assets/avatars/avatar4.png'),
    8.6,
  ),
  DemoPerson(
    const AppUser(id: '5', name: 'Nour Hassan', email: '', locationShared: true, ratingAvg: 4.0, ratingCount: 21, categoryAvg: {}, photoUrl: 'assets/avatars/avatar5.png'),
    18.2,
  ),
  DemoPerson(
    const AppUser(id: '6', name: 'Mostafa Ali', email: '', locationShared: true, ratingAvg: 3.0, ratingCount: 5, categoryAvg: {}, photoUrl: 'assets/avatars/avatar6.png'),
    47.0,
  ),
  DemoPerson(
    const AppUser(id: '7', name: 'Huda Mahmoud', email: '', locationShared: false, ratingAvg: 4.5, ratingCount: 9, categoryAvg: {}, photoUrl: 'assets/avatars/avatar7.png'),
    null,
  ),
  DemoPerson(
    const AppUser(id: '8', name: 'Tarek Fathy', email: '', locationShared: false, ratingAvg: 0, ratingCount: 0, categoryAvg: {}, photoUrl: 'assets/avatars/avatar8.png'),
    null,
  ),
];

class KnowOthersDemo extends StatelessWidget {
  const KnowOthersDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KnowOthers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        scaffoldBackgroundColor: Colors.grey[100],
        cardTheme: CardThemeData(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      home: _startPage(),
    );
  }
}

Widget _startPage() {
  final screen = Uri.base.queryParameters['s'];
  if (screen == 'rate') return DemoUserDetailsPage(person: demoPeople[0]);
  if (screen == 'profile') return const DemoProfilePage();
  if (screen == 'wide') return const DemoDiscoveryPage(startRadius: 3);
  return const DemoDiscoveryPage();
}

String radiusLabel(double km) => km < 0 ? 'Everywhere' : '${km.toInt()} km';

class DemoDiscoveryPage extends StatefulWidget {
  final int startRadius;
  const DemoDiscoveryPage({super.key, this.startRadius = 0});
  @override
  State<DemoDiscoveryPage> createState() => _DemoDiscoveryPageState();
}

class _DemoDiscoveryPageState extends State<DemoDiscoveryPage> {
  late int _radiusIndex = widget.startRadius; // 2 km start shows the enlarge flow
  String _query = '';

  List<DemoPerson> get _visible {
    final r = kRadiusSteps[_radiusIndex];
    var v = demoPeople.where((p) {
      if (r < 0) return true;
      if (p.distanceKm == null) return true; // location off: visible to everyone
      return p.distanceKm! <= r;
    });
    if (_query.isNotEmpty) {
      v = v.where((p) => p.user.name.toLowerCase().contains(_query));
    }
    final list = v.toList()
      ..sort((a, b) {
        if (a.distanceKm == null && b.distanceKm == null) return 0;
        if (a.distanceKm == null) return 1;
        if (b.distanceKm == null) return -1;
        return a.distanceKm!.compareTo(b.distanceKm!);
      });
    return list;
  }

  bool get _canExpand => _radiusIndex < kRadiusSteps.length - 1;

  @override
  Widget build(BuildContext context) {
    final people = _visible;
    return Scaffold(
      appBar: AppBar(
        title: const Text('KnowOthers'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: () {}),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DemoProfilePage())),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search people...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Theme.of(context).cardColor,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: kRadiusSteps.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(radiusLabel(kRadiusSteps[i])),
                  selected: i == _radiusIndex,
                  onSelected: (_) => setState(() => _radiusIndex = i),
                ),
              ),
            ),
          ),
          Expanded(
            child: people.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.radar, size: 80, color: Colors.blue.shade200),
                          const SizedBox(height: 20),
                          Text(
                            'No one new within ${radiusLabel(kRadiusSteps[_radiusIndex])}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Enlarge the circle to see people a little further away.',
                            style: TextStyle(color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          if (_canExpand)
                            ElevatedButton.icon(
                              onPressed: () => setState(() => _radiusIndex++),
                              icon: const Icon(Icons.zoom_out_map),
                              label: Text('Enlarge the circle to ${radiusLabel(kRadiusSteps[_radiusIndex + 1])}'),
                            ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: people.length + 1,
                    itemBuilder: (context, index) {
                      if (index == people.length) {
                        if (!_canExpand) return const SizedBox(height: 40);
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                          child: OutlinedButton.icon(
                            onPressed: () => setState(() => _radiusIndex++),
                            icon: const Icon(Icons.zoom_out_map),
                            label: Text('See further - enlarge to ${radiusLabel(kRadiusSteps[_radiusIndex + 1])}'),
                          ),
                        );
                      }
                      return DemoPersonCard(person: people[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class DemoPersonCard extends StatelessWidget {
  final DemoPerson person;
  const DemoPersonCard({super.key, required this.person});

  @override
  Widget build(BuildContext context) {
    final user = person.user;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DemoUserDetailsPage(person: person),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(radius: 30, backgroundImage: AssetImage(user.photoUrl!)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        ...List.generate(5, (i) {
                          final filled = user.ratingAvg >= i + 0.5;
                          return Icon(filled ? Icons.star : Icons.star_border,
                              size: 16, color: Colors.amber);
                        }),
                        const SizedBox(width: 6),
                        Text(
                          user.ratingCount == 0
                              ? 'No ratings yet'
                              : '${user.ratingAvg.toStringAsFixed(1)} (${user.ratingCount})',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (person.distanceKm != null)
                    Chip(
                      avatar: const Icon(Icons.place, size: 14),
                      label: Text(
                        person.distanceKm! < 1
                            ? '${(person.distanceKm! * 1000).round()} m'
                            : '${person.distanceKm!.toStringAsFixed(1)} km',
                        style: const TextStyle(fontSize: 12),
                      ),
                      visualDensity: VisualDensity.compact,
                    )
                  else
                    const Chip(
                      avatar: Icon(Icons.location_off, size: 14),
                      label: Text('Location off', style: TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                    ),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DemoUserDetailsPage extends StatefulWidget {
  final DemoPerson person;
  const DemoUserDetailsPage({super.key, required this.person});
  @override
  State<DemoUserDetailsPage> createState() => _DemoUserDetailsPageState();
}

class _DemoUserDetailsPageState extends State<DemoUserDetailsPage> {
  final Map<String, double> _scores = {
    'Personality': 3,
    'Morals': 3,
    'Attitude': 3,
    'Style': 3,
  };

  @override
  Widget build(BuildContext context) {
    final user = widget.person.user;
    return Scaffold(
      appBar: AppBar(title: Text(user.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: CircleAvatar(radius: 64, backgroundImage: AssetImage(user.photoUrl!))),
          const SizedBox(height: 12),
          Center(
            child: Text(user.name,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 6),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...List.generate(5, (i) {
                  final filled = user.ratingAvg >= i + 0.5;
                  return Icon(filled ? Icons.star : Icons.star_border,
                      size: 20, color: Colors.amber);
                }),
                const SizedBox(width: 6),
                Text(
                  user.ratingCount == 0
                      ? 'No ratings yet'
                      : '${user.ratingAvg.toStringAsFixed(1)} from ${user.ratingCount} ratings',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          if (widget.person.distanceKm != null) ...[
            const SizedBox(height: 8),
            Center(
              child: Chip(
                avatar: const Icon(Icons.place, size: 16),
                label: Text(widget.person.distanceKm! < 1
                    ? '${(widget.person.distanceKm! * 1000).round()} m away'
                    : '${widget.person.distanceKm!.toStringAsFixed(1)} km away'),
              ),
            ),
          ],
          const SizedBox(height: 28),
          const Text('Rate this person',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text(
            'Only rate people you actually know. Be fair - they can rate you too.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ..._scores.keys.map((c) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(5, (i) {
                          final star = i + 1;
                          return IconButton(
                            iconSize: 34,
                            onPressed: () =>
                                setState(() => _scores[c] = star.toDouble()),
                            icon: Icon(
                              _scores[c]! >= star ? Icons.star : Icons.star_border,
                              color: Colors.amber,
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Rating submitted!')),
                );
              },
              icon: const Icon(Icons.send),
              label: const Text('Submit Rating'),
            ),
          ),
        ],
      ),
    );
  }
}

class DemoProfilePage extends StatefulWidget {
  const DemoProfilePage({super.key});
  @override
  State<DemoProfilePage> createState() => _DemoProfilePageState();
}

class _DemoProfilePageState extends State<DemoProfilePage> {
  bool _locationShared = true;
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Stack(
              children: [
                const CircleAvatar(
                    radius: 70,
                    backgroundImage:
                        AssetImage('assets/avatars/avatar_me.png')),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.blue,
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                      onPressed: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: TextEditingController(text: 'Abdelrahman Moataz'),
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.save),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.place),
            title: const Text('Share my location'),
            subtitle: const Text(
                'People near you will find you. Off: you appear to everyone, without a distance.'),
            value: _locationShared,
            onChanged: (v) => setState(() => _locationShared = v),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text('Dark Mode'),
            value: _dark,
            onChanged: (v) => setState(() => _dark = v),
          ),
          const Divider(),
          const SizedBox(height: 8),
          const Text('How people rate you',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ...List.generate(
                  4,
                  (i) =>
                      const Icon(Icons.star, size: 28, color: Colors.amber)),
              const Icon(Icons.star_border, size: 28, color: Colors.amber),
              const SizedBox(width: 8),
              const Text('4.2 (17 ratings)'),
            ],
          ),
          const ListTile(dense: true, title: Text('Personality'), trailing: Text('4.5')),
          const ListTile(dense: true, title: Text('Morals'), trailing: Text('4.0')),
          const ListTile(dense: true, title: Text('Attitude'), trailing: Text('4.3')),
          const ListTile(dense: true, title: Text('Style'), trailing: Text('4.0')),
        ],
      ),
    );
  }
}
