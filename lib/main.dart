import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

const navy = Color(0xFF0B1B3F), gold = Color(0xFFF5C400);
const site = 'https://www.awaztoday.com.pk';
const youtube = 'https://www.youtube.com/@City52News';
const facebook = 'https://www.facebook.com/City52News/';
const paper = 'آوازِسیالکوٹ'; // Blogger label used for the weekly paper

class Post {
  Post(this.title, this.url, this.date, this.summary, this.image);
  final String title, url, date, summary;
  final String? image;

  static Post from(Map e) {
    final links = e['link'] as List;
    final html = ((e['content'] ?? e['summary'])?[r'$t'] ?? '') as String;
    final text = html
        .replaceAll(RegExp(r'<(script|style)[^>]*>.*?</\1>', dotAll: true), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ').replaceAll('&quot;', '"').replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ').trim();
    final thumb = e[r'media$thumbnail']?['url'] as String?;
    final d = (e['published'][r'$t'] as String).substring(0, 10).split('-').reversed.join('-');
    return Post(e['title'][r'$t'], links.firstWhere((l) => l['rel'] == 'alternate')['href'], d,
        text, thumb?.replaceAll(RegExp(r'/s72[^/]*/'), '/s640/'));
  }
}

Future<List<Post>> fetchPosts(String? label) async {
  final path = label == null ? '' : '/-/${Uri.encodeComponent(label)}';
  final r = await http
      .get(Uri.parse('$site/feeds/posts/default$path?alt=json&max-results=25'))
      .timeout(const Duration(seconds: 20));
  if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
  final entries = jsonDecode(utf8.decode(r.bodyBytes))['feed']['entry'] as List? ?? [];
  return entries.map((e) => Post.from(e as Map)).toList();
}

Future<void> openLink(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('یہ لنک نہیں کھل سکا')));
  }
}

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AWAZ DIGITAL MEDIA GROUP',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ur'),
        supportedLocales: const [Locale('ur')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          fontFamily: 'Nastaliq',
          colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy, secondary: gold),
          appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
        ),
        home: const Splash(),
      );
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Shell()));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: navy,
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1200),
            builder: (_, v, child) => Opacity(opacity: v, child: child),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(color: Colors.white, padding: const EdgeInsets.all(16), child: Image.asset('assets/awaz.png', width: 180)),
              const SizedBox(height: 20),
              const Text('Awaz Digital Media Group', textDirection: TextDirection.ltr, style: TextStyle(color: gold, fontSize: 20)),
            ]),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [const Home(), const Latest(), const Feed(label: paper), const Live(), const Contact()];
    return Scaffold(
      appBar: AppBar(
        title: Container(color: Colors.white, padding: const EdgeInsets.all(3), child: Image.asset('assets/awaz.png', height: 40)),
        centerTitle: true,
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'ہوم'),
          NavigationDestination(icon: Icon(Icons.article), label: 'تازہ خبریں'),
          NavigationDestination(icon: Icon(Icons.newspaper), label: 'اخبار'),
          NavigationDestination(icon: Icon(Icons.live_tv), label: 'لائیو'),
          NavigationDestination(icon: Icon(Icons.call), label: 'رابطہ'),
        ],
      ),
    );
  }
}

class Feed extends StatefulWidget {
  const Feed({super.key, this.label, this.header});
  final String? label;
  final Widget? header;
  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> {
  late Future<List<Post>> posts = fetchPosts(widget.label);
  Future<void> reload() async {
    setState(() => posts = fetchPosts(widget.label));
    try {
      await posts;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Post>>(
        future: posts,
        builder: (context, s) => RefreshIndicator(
          onRefresh: reload,
          child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(8), children: [
            if (widget.header != null) widget.header!,
            if (s.connectionState != ConnectionState.done)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else if (s.hasError)
              Column(children: [
                const Text('خبریں لوڈ نہیں ہو سکیں۔ انٹرنیٹ چیک کریں۔'),
                FilledButton(onPressed: reload, child: const Text('دوبارہ کوشش کریں')),
                TextButton(onPressed: () => openLink(context, site), child: const Text('ویب سائٹ کھولیں')),
              ])
            else if (s.data!.isEmpty)
              const Center(child: Text('ابھی کوئی مواد موجود نہیں'))
            else
              ...s.data!.map((p) => NewsCard(p)),
          ]),
        ),
      );
}

class NewsCard extends StatelessWidget {
  const NewsCard(this.p, {super.key});
  final Post p;
  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Article(p.url))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (p.image != null)
              Image.network(p.image!, height: 190, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
            ListTile(
              title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold, height: 2)),
              subtitle: Text('${p.summary}\n${p.date}', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 2)),
            ),
          ]),
        ),
      );
}

class Article extends StatefulWidget {
  const Article(this.url, {super.key});
  final String url;
  @override
  State<Article> createState() => _ArticleState();
}

class _ArticleState extends State<Article> {
  late final controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..loadRequest(Uri.parse(widget.url));
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(actions: [IconButton(icon: const Icon(Icons.open_in_browser), onPressed: () => openLink(context, widget.url))]),
        body: WebViewWidget(controller: controller),
      );
}

Widget linkButton(BuildContext c, IconData icon, String text, String url, [Color color = navy]) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: color, minimumSize: const Size.fromHeight(52)),
        onPressed: () => openLink(c, url),
        icon: Icon(icon),
        label: Text(text),
      ),
    );

class Home extends StatelessWidget {
  const Home({super.key});
  @override
  Widget build(BuildContext context) => Feed(
        header: Column(children: [
          linkButton(context, Icons.language, 'آفیشل ویب سائٹ', site),
          linkButton(context, Icons.facebook, 'فیس بک پیج', facebook),
          linkButton(context, Icons.smart_display, 'سٹی 52 نیوز ایچ ڈی', youtube, Colors.red.shade800),
        ]),
      );
}

class Latest extends StatefulWidget {
  const Latest({super.key});
  @override
  State<Latest> createState() => _LatestState();
}

class _LatestState extends State<Latest> {
  String? label;
  static const labels = ['بریکنگ نیوز', 'پاکستان', 'سیالکوٹ', 'انٹرنیشنل', 'سیاست', 'موسم'];
  @override
  Widget build(BuildContext context) => Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final l in <String?>[null, ...labels])
              Padding(
                padding: const EdgeInsets.all(4),
                child: ChoiceChip(label: Text(l ?? 'تمام'), selected: label == l, onSelected: (_) => setState(() => label = l)),
              ),
          ]),
        ),
        Expanded(child: Feed(key: ValueKey(label), label: label)),
      ]);
}

class Live extends StatelessWidget {
  const Live({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        Image.asset('assets/city52.png', height: 240),
        const SizedBox(height: 16),
        linkButton(context, Icons.live_tv, 'لائیو نشریات دیکھیں', '$youtube/live', Colors.red.shade800),
        linkButton(context, Icons.video_library, 'تازہ ویڈیوز', '$youtube/videos'),
        linkButton(context, Icons.subscriptions, 'سبسکرائب کریں', '$youtube?sub_confirmation=1'),
      ]);
}

class Contact extends StatelessWidget {
  const Contact({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        linkButton(context, Icons.chat, 'واٹس ایپ: ‎+923456719974', 'https://wa.me/923456719974', Colors.green.shade800),
        linkButton(context, Icons.email, 'ای میل', 'mailto:city52news@gmail.com'),
        linkButton(context, Icons.facebook, 'فیس بک', facebook),
        linkButton(context, Icons.language, 'آفیشل ویب سائٹ', site),
        linkButton(context, Icons.smart_display, 'یوٹیوب چینل', youtube, Colors.red.shade800),
      ]);
}
