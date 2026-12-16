import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:thunder/thunder.dart';
import 'package:thunder_example/api_client.dart';
import 'package:thunder_example/ws.dart';

final _jsonPlaceholder = ApiClient(
  uri: Uri.parse('https://jsonplaceholder.typicode.com'),
  middlewares: [Thunder.middleware],
);

final _httpBin = ApiClient(
  uri: Uri.parse('https://httpbin.org'),
  middlewares: [Thunder.middleware],
);

const _samplePost = <String, Object?>{
  'title': 'Thunder',
  'body': 'Testing the network monitor',
  'userId': 1,
  'isFlutterCool': true,
  'score': 7.6,
  'socials': null,
  'hobbies': ['Music', 'Filmmaking'],
  'address': {'city': 'Tashkent', 'zip': '100000'},
};

/// One request per path through Thunder's HTTP tab.
final _testRequests = <Future<ApiClientResponse> Function()>[
  // JSON object, JSON list, query parameters.
  () => _jsonPlaceholder.get('/posts/1'),
  () => _jsonPlaceholder.get('/posts'),
  () => _jsonPlaceholder.get('/comments?postId=1&_limit=3'),

  // Every method with a JSON body; custom headers show up in cURL export.
  () => _jsonPlaceholder.post(
    '/posts',
    body: _samplePost,
    headers: {
      'Authorization': 'Bearer demo-token',
      'X-Request-Id': 'thunder-demo',
    },
  ),
  () => _jsonPlaceholder.put('/posts/1', body: _samplePost),
  () => _jsonPlaceholder.patch('/posts/1', body: {'title': 'Patched'}),
  () => _jsonPlaceholder.delete('/posts/1'),

  // ~1 MB body: shown behind the "Show large body" button.
  () => _jsonPlaceholder.get('/photos'),

  // Error statuses: 400, 401, 404, 500.
  () => _httpBin.get('/status/400'),
  () => _httpBin.get('/status/401'),
  () => _jsonPlaceholder.get('/unknown/route'),
  () => _httpBin.post('/status/500', body: {'retry': false}),

  // Empty 204 body, and a redirect chain followed by the client.
  () => _httpBin.delete('/status/204'),
  () => _httpBin.get('/redirect/2'),

  // Slow response: stays in the loading state for 3 seconds.
  () => _httpBin.get('/delay/3'),

  // Non-JSON bodies: HTML, XML, binary image.
  () => _httpBin.get('/html'),
  () => _httpBin.get('/xml'),
  () => _httpBin.get('/image/png'),

  // Multipart upload with a field and a file.
  () => _httpBin.upload(
    '/post',
    fields: {'description': 'Thunder multipart test'},
    files: [
      http.MultipartFile.fromString(
        'file',
        'Hello from Thunder!',
        filename: 'hello.txt',
      ),
    ],
  ),

  // Network failure: the host never resolves, so there is no status code.
  () => _jsonPlaceholder.get('https://thunder-demo.invalid/ping'),
];

void main() {
  // Sent before any Thunder widget exists: the middleware still records it
  // and the log is there once the panel mounts.
  _jsonPlaceholder.get('/users/1').ignore();

  runApp(const MyApp());
}

class const MyApp({super.key}) extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    ),
    darkTheme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    themeMode: ThemeMode.system,
    home: MyHomePage(),
    builder: (_, child) => Thunder(child: child ?? SizedBox.shrink()),
  );
}

class const MyHomePage({super.key}) extends StatefulWidget {
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  static const Color _greenDark = Color(0xFF49cc90);

  bool _running = false;

  /// Fires every test request at once. Several fail on purpose; the
  /// failures are swallowed here because Thunder is where they are shown.
  Future<void> _runTestRequests() async {
    setState(() => _running = true);
    await Future.wait(
      _testRequests.map(
        (send) => send().then<void>((_) {}, onError: (Object _) {}),
      ),
    );
    if (mounted) setState(() => _running = false);
  }

  void _openWebSocketExample() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WebSocketExamplePage()),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: _greenDark,
      title: Text(
        'Thunder interceptor example',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Run the test requests, then open Thunder from the handle '
              'on the left',
              style: TextStyle(
                color: Color(0xFF3b4151),
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _running ? null : _runTestRequests,
              style: FilledButton.styleFrom(backgroundColor: _greenDark),
              icon: _running
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _running
                    ? 'Running ${_testRequests.length} requests…'
                    : 'Run test requests',
              ),
            ),
            SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _openWebSocketExample,
              style: FilledButton.styleFrom(backgroundColor: Color(0xFF61affe)),
              icon: const Icon(Icons.cable),
              label: const Text('WebSocket Example'),
            ),
          ],
        ),
      ),
    ),
  );
}
