import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const PlusApp());

String S(dynamic v) => v == null ? '' : v.toString();
num N(dynamic v) => v is num ? v : num.tryParse(S(v)) ?? 0;
bool B(dynamic v) => v == true;
List L(dynamic v) => v is List ? v : [];
Map<String, dynamic> M(dynamic v) =>
    v is Map ? v.map((k, e) => MapEntry(k.toString(), e)) : {};
String nowT() {
  final d = DateTime.now();
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class ThemePlus {
  final String name;
  final Color primary;
  final Color accent;
  const ThemePlus(this.name, this.primary, this.accent);
}

const themes = [
  ThemePlus('Verde WhatsApp', Color(0xFF075E54), Color(0xFF25D366)),
  ThemePlus('Gris mate', Color(0xFF333333), Color(0xFFC4C4C4)),
  ThemePlus('Azul', Color(0xFF0D47A1), Color(0xFF42A5F5)),
  ThemePlus('Morado', Color(0xFF4A148C), Color(0xFFAB47BC)),
  ThemePlus('Rosa', Color(0xFF880E4F), Color(0xFFEC407A)),
  ThemePlus('Naranja', Color(0xFFE65100), Color(0xFFFF9800)),
  ThemePlus('Rojo', Color(0xFFB71C1C), Color(0xFFEF5350)),
  ThemePlus('Negro', Color(0xFF0F0F0F), Color(0xFF616161)),
];
const wallpapers = [
  Color(0xFFECE5DD), Color(0xFFF2F2F2), Color(0xFFE3F2FD),
  Color(0xFFFCE4EC), Color(0xFFE8F5E9), Color(0xFF212121),
];
const emojis = ['😀','😂','😍','👍','🙏','🔥','❤️','😮','😢','👏','🍽️','👨‍🍳'];

Map<String, dynamic> seed() => {
  'chats': [
    {'id':1,'name':'Equipo de cocina','group':true,'pinned':true,'muted':false,'archived':false,'fav':true,'unread':2,'locked':false,'temp':false,'color':0xFF128C7E},
    {'id':2,'name':'Catering Romero','group':true,'pinned':false,'muted':false,'archived':false,'fav':true,'unread':1,'locked':false,'temp':false,'color':0xFF6A1B9A},
    {'id':3,'name':'GO DELI','group':false,'pinned':false,'muted':true,'archived':false,'fav':false,'unread':0,'locked':false,'temp':false,'color':0xFFEF6C00},
    {'id':4,'name':'Adara Catering','group':false,'pinned':false,'muted':false,'archived':false,'fav':false,'unread':0,'locked':true,'temp':false,'color':0xFF1565C0},
    {'id':5,'name':'Proveedores','group':true,'pinned':false,'muted':false,'archived':true,'fav':false,'unread':0,'locked':false,'temp':false,'color':0xFF2E7D32},
  ],
  'messages': [
    {'id':1,'chatId':1,'text':'Mañana producción desde las 7, equipo.','mine':false,'time':'08:10','status':'read','star':false,'replyTo':'','reaction':'','image':'','voice':0},
    {'id':2,'chatId':1,'text':'Va, llevo la lista de compras.','mine':true,'time':'08:12','status':'read','star':true,'replyTo':'','reaction':'👍','image':'','voice':0},
    {'id':3,'chatId':1,'text':'Perfecto, revisamos escandallos al llegar.','mine':false,'time':'08:15','status':'read','star':false,'replyTo':'','reaction':'','image':'','voice':0},
    {'id':4,'chatId':2,'text':'Evento confirmado, luego paso menú y hora.','mine':false,'time':'09:02','status':'read','star':false,'replyTo':'','reaction':'','image':'','voice':0},
    {'id':5,'chatId':3,'text':'Fichas GO DELI actualizadas.','mine':false,'time':'Ayer','status':'read','star':false,'replyTo':'','reaction':'','image':'','voice':0},
    {'id':6,'chatId':4,'text':'Cotización en revisión.','mine':false,'time':'Ayer','status':'read','star':false,'replyTo':'','reaction':'','image':'','voice':0},
  ],
  'statuses': [
    {'id':1,'name':'Mi estado','text':'En producción 👨‍🍳','time':'Hoy','image':'','mine':true},
    {'id':2,'name':'Equipo de cocina','text':'Mise en place listo','time':'hace 1 h','image':'','mine':false},
    {'id':3,'name':'GO DELI','text':'Nuevo menú semanal','time':'hace 3 h','image':'','mine':false},
  ],
  'calls': [
    {'id':1,'name':'Equipo de cocina','video':false,'incoming':true,'missed':false,'time':'Hoy 08:00'},
    {'id':2,'name':'Catering Romero','video':true,'incoming':false,'missed':false,'time':'Ayer 18:30'},
    {'id':3,'name':'GO DELI','video':false,'incoming':true,'missed':true,'time':'Ayer 12:15'},
  ],
  'scheduled': [],
  'settings': {'theme':0,'dark':false,'wallpaper':0,'font':15.0,'hideOnline':false,
    'hideRead':false,'hideTyping':false,'antiDelete':true,'autoReply':true,'pin':'1991'},
};

class Store extends ChangeNotifier {
  Map<String, dynamic> d = seed();
  bool loaded = false;
  Timer? timer;
  Map<String, dynamic> get cfg => M(d['settings']);
  ThemePlus get theme => themes[N(cfg['theme']).toInt().clamp(0, themes.length - 1)];
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('whatsapp_plus_v1');
    if (raw != null) {
      try { d = M(jsonDecode(raw)); } catch (_) {}
    }
    loaded = true;
    timer = Timer.periodic(const Duration(seconds: 15), (_) => sendDue());
    notifyListeners();
  }
  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('whatsapp_plus_v1', jsonEncode(d));
    notifyListeners();
  }
  int nextId(String key) {
    var m = 0;
    for (final e in L(d[key])) { final i = N(M(e)['id']).toInt(); if (i > m) m = i; }
    return m + 1;
  }
  List chats() => L(d['chats']).map(M).toList();
  List msgs(int chatId) =>
      L(d['messages']).map(M).where((e) => N(e['chatId']) == chatId).toList();
  Map<String, dynamic>? chat(int id) {
    for (final c in chats()) { if (N(c['id']) == id) return c; }
    return null;
  }
  void putChat(Map<String, dynamic> c) {
    final list = L(d['chats']);
    final i = list.indexWhere((e) => N(M(e)['id']) == N(c['id']));
    if (i >= 0) { list[i] = c; } else { list.add(c); }
    d['chats'] = list; save();
  }
  void putMsg(Map<String, dynamic> m) {
    final list = L(d['messages']);
    final i = list.indexWhere((e) => N(M(e)['id']) == N(m['id']));
    if (i >= 0) { list[i] = m; } else { list.add(m); }
    d['messages'] = list; save();
  }
  void send(int chatId, String text, {String image = '', int voice = 0, String replyTo = ''}) {
    putMsg({'id': nextId('messages'), 'chatId': chatId, 'text': text, 'mine': true,
      'time': nowT(), 'status': B(cfg['hideRead']) ? 'delivered' : 'read',
      'star': false, 'replyTo': replyTo, 'reaction': '', 'image': image, 'voice': voice});
    if (B(cfg['autoReply'])) {
      Timer(const Duration(seconds: 2), () {
        putMsg({'id': nextId('messages'), 'chatId': chatId,
          'text': 'Recibido, gracias. 👍', 'mine': false, 'time': nowT(),
          'status': 'read', 'star': false, 'replyTo': '', 'reaction': '',
          'image': '', 'voice': 0});
      });
    }
  }
  void sendDue() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final due = L(d['scheduled']).map(M).where((e) => N(e['at']) <= now).toList();
    if (due.isEmpty) return;
    d['scheduled'] = L(d['scheduled']).map(M).where((e) => N(e['at']) > now).toList();
    for (final e in due) { send(N(e['chatId']).toInt(), S(e['text'])); }
    save();
  }
}

final store = Store();

class PlusApp extends StatefulWidget {
  const PlusApp({super.key});
  @override State<PlusApp> createState() => _PlusAppState();
}
class _PlusAppState extends State<PlusApp> {
  @override void initState() {
    super.initState();
    store.addListener(() { if (mounted) setState(() {}); });
    store.load();
  }
  @override Widget build(BuildContext context) {
    final dark = B(store.cfg['dark']);
    final t = store.theme;
    return MaterialApp(
      title: 'WhatsApp Plus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: dark ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: t.primary,
            brightness: dark ? Brightness.dark : Brightness.light),
        appBarTheme: AppBarTheme(backgroundColor: t.primary,
            foregroundColor: Colors.white),
        floatingActionButtonTheme:
            FloatingActionButtonThemeData(backgroundColor: t.accent),
      ),
      home: store.loaded ? const Home() :
          const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

Widget avatar(String name, int color, {double r = 24}) => CircleAvatar(
  radius: r, backgroundColor: Color(color == 0 ? 0xFF128C7E : color),
  child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: r * 0.8)),
);

Future<String?> askText(BuildContext c, String title, {String hint = '', bool obscure = false}) {
  final ctrl = TextEditingController();
  return showDialog<String>(context: c, builder: (_) => AlertDialog(
    title: Text(title),
    content: TextField(controller: ctrl, obscureText: obscure,
        keyboardType: obscure ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(hintText: hint)),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
      FilledButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()),
          child: const Text('Aceptar')),
    ],
  ));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> {
  int tab = 0;
  @override Widget build(BuildContext context) {
    final pages = [const ChatsPage(), const StatusPage(), const CallsPage(), const SettingsPage()];
    return Scaffold(
      appBar: AppBar(title: const Text('WhatsApp Plus',
          style: TextStyle(fontWeight: FontWeight.bold)), actions: [
        IconButton(icon: const Icon(Icons.camera_alt_outlined),
            onPressed: () => setState(() => tab = 1)),
        IconButton(icon: const Icon(Icons.search),
            onPressed: () => setState(() => tab = 0)),
        PopupMenuButton<String>(
          onSelected: (v) { if (v == 'ajustes') setState(() => tab = 3); },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'grupo', child: Text('Nuevo grupo')),
            PopupMenuItem(value: 'ajustes', child: Text('Ajustes Plus')),
          ],
        ),
      ]),
      body: pages[tab],
      floatingActionButton: tab == 0 ? FloatingActionButton(
        onPressed: () async {
          final name = await askText(context, 'Nuevo chat', hint: 'Nombre');
          if (name == null || name.isEmpty) return;
          store.putChat({'id': store.nextId('chats'), 'name': name, 'group': false,
            'pinned': false, 'muted': false, 'archived': false, 'fav': false,
            'unread': 0, 'locked': false, 'temp': false, 'color': 0xFF128C7E});
        },
        child: const Icon(Icons.chat, color: Colors.white),
      ) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline),
              selectedIcon: Icon(Icons.chat_bubble), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.donut_large_outlined),
              selectedIcon: Icon(Icons.donut_large), label: 'Estados'),
          NavigationDestination(icon: Icon(Icons.call_outlined),
              selectedIcon: Icon(Icons.call), label: 'Llamadas'),
          NavigationDestination(icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings), label: 'Ajustes'),
        ],
      ),
    );
  }
}

class ChatsPage extends StatefulWidget {
  const ChatsPage({super.key});
  @override State<ChatsPage> createState() => _ChatsPageState();
}
class _ChatsPageState extends State<ChatsPage> {
  String filter = 'Todos';
  String q = '';
  static const filters = ['Todos', 'No leídos', 'Favoritos', 'Grupos', 'Archivados'];
  @override Widget build(BuildContext context) {
    var list = store.chats().where((c) {
      if (filter == 'Archivados') { if (!B(c['archived'])) return false; }
      else if (B(c['archived'])) return false;
      if (filter == 'No leídos' && N(c['unread']) == 0) return false;
      if (filter == 'Favoritos' && !B(c['fav'])) return false;
      if (filter == 'Grupos' && !B(c['group'])) return false;
      return S(c['name']).toLowerCase().contains(q.toLowerCase());
    }).toList();
    list.sort((a, b) => (B(b['pinned']) ? 1 : 0).compareTo(B(a['pinned']) ? 1 : 0));
    return Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: SearchBar(
        hintText: 'Buscar', leading: const Icon(Icons.search),
        onChanged: (v) => setState(() => q = v))),
      SizedBox(height: 42, child: ListView(scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: filters.map((f) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(label: Text(f), selected: filter == f,
              onSelected: (_) => setState(() => filter = f)),
        )).toList())),
      Expanded(child: list.isEmpty
          ? const Center(child: Text('Sin chats'))
          : ListView.builder(itemCount: list.length, itemBuilder: (_, i) {
              final c = list[i];
              final ms = store.msgs(N(c['id']).toInt());
              final last = ms.isEmpty ? '' :
                  (S(ms.last['image']).isNotEmpty ? '📷 Foto' :
                   N(ms.last['voice']) > 0 ? '🎤 Nota de voz' : S(ms.last['text']));
              return ListTile(
                leading: avatar(S(c['name']), N(c['color']).toInt()),
                title: Row(children: [
                  Expanded(child: Text(S(c['name']),
                      style: const TextStyle(fontWeight: FontWeight.w600))),
                  if (B(c['muted'])) const Icon(Icons.volume_off, size: 16),
                  if (B(c['pinned'])) const Icon(Icons.push_pin, size: 16),
                  if (B(c['locked'])) const Icon(Icons.lock, size: 16),
                ]),
                subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(ms.isEmpty ? '' : S(ms.last['time']),
                      style: TextStyle(fontSize: 12,
                          color: N(c['unread']) > 0 ? store.theme.accent : Colors.grey)),
                  if (N(c['unread']) > 0) Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: store.theme.accent,
                        borderRadius: BorderRadius.circular(12)),
                    child: Text('${N(c['unread']).toInt()}',
                        style: const TextStyle(color: Colors.white, fontSize: 12))),
                ]),
                onTap: () => openChat(context, c),
                onLongPress: () => chatMenu(context, c),
              );
            })),
    ]);
  }
}

Future<void> openChat(BuildContext context, Map<String, dynamic> c) async {
  if (B(c['locked'])) {
    final pin = await askText(context, 'Chat bloqueado', hint: 'PIN', obscure: true);
    if (pin != S(store.cfg['pin'])) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN incorrecto')));
      }
      return;
    }
  }
  c['unread'] = 0;
  store.putChat(c);
  if (context.mounted) {
    Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChatPage(chatId: N(c['id']).toInt())));
  }
}

void chatMenu(BuildContext context, Map<String, dynamic> c) {
  showModalBottomSheet(context: context, builder: (_) => SafeArea(child: Column(
    mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.push_pin),
          title: Text(B(c['pinned']) ? 'Desfijar' : 'Fijar'),
          onTap: () { c['pinned'] = !B(c['pinned']); store.putChat(c); Navigator.pop(context); }),
      ListTile(leading: const Icon(Icons.volume_off),
          title: Text(B(c['muted']) ? 'Activar sonido' : 'Silenciar'),
          onTap: () { c['muted'] = !B(c['muted']); store.putChat(c); Navigator.pop(context); }),
      ListTile(leading: const Icon(Icons.archive),
          title: Text(B(c['archived']) ? 'Desarchivar' : 'Archivar'),
          onTap: () { c['archived'] = !B(c['archived']); store.putChat(c); Navigator.pop(context); }),
      ListTile(leading: const Icon(Icons.favorite),
          title: Text(B(c['fav']) ? 'Quitar de favoritos' : 'Favorito'),
          onTap: () { c['fav'] = !B(c['fav']); store.putChat(c); Navigator.pop(context); }),
      ListTile(leading: const Icon(Icons.lock),
          title: Text(B(c['locked']) ? 'Desbloquear chat' : 'Bloquear chat con PIN'),
          onTap: () { c['locked'] = !B(c['locked']); store.putChat(c); Navigator.pop(context); }),
      ListTile(leading: const Icon(Icons.timer),
          title: Text(B(c['temp']) ? 'Mensajes temporales: activados' : 'Mensajes temporales'),
          onTap: () { c['temp'] = !B(c['temp']); store.putChat(c); Navigator.pop(context); }),
    ])));
}

class ChatPage extends StatefulWidget {
  final int chatId;
  const ChatPage({super.key, required this.chatId});
  @override State<ChatPage> createState() => _ChatPageState();
}
class _ChatPageState extends State<ChatPage> {
  final ctrl = TextEditingController();
  String replyTo = '';
  bool showEmoji = false;
  @override void initState() {
    super.initState();
    store.addListener(_refresh);
  }
  @override void dispose() { store.removeListener(_refresh); super.dispose(); }
  void _refresh() { if (mounted) setState(() {}); }

  Future<void> pickPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final dest = '${dir.path}/plus_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(x.path).copy(dest);
    store.send(widget.chatId, '', image: dest);
  }
  Future<void> voiceNote() async {
    var sec = 0;
    Timer? vt;
    final ok = await showDialog<bool>(context: context, builder: (_) {
      return StatefulBuilder(builder: (c, setS) {
        vt ??= Timer.periodic(const Duration(seconds: 1), (t) {
          if (!c.mounted) { t.cancel(); return; }
          setS(() => sec++);
        });
        return AlertDialog(title: const Text('Nota de voz'),
          content: Text('Grabando… 0:${sec.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 22)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true),
                child: const Text('Enviar')),
          ]);
      });
    });
    vt?.cancel();
    if (ok == true) store.send(widget.chatId, '', voice: sec < 1 ? 1 : sec);
  }
  void schedule() async {
    final text = ctrl.text.trim();
    if (text.isEmpty) return;
    final mins = await askText(context, 'Programar mensaje',
        hint: 'Minutos desde ahora (ej. 5)');
    final m = int.tryParse(mins ?? '');
    if (m == null) return;
    final list = L(store.d['scheduled']);
    list.add({'id': store.nextId('scheduled'), 'chatId': widget.chatId,
      'text': text,
      'at': DateTime.now().add(Duration(minutes: m)).millisecondsSinceEpoch});
    store.d['scheduled'] = list;
    ctrl.clear();
    store.save();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Mensaje programado en $m min')));
    }
  }
  void msgMenu(Map<String, dynamic> m) {
    showModalBottomSheet(context: context, builder: (_) => SafeArea(child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        Padding(padding: const EdgeInsets.all(12), child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['❤️','👍','😂','😮','😢','🙏'].map((e) => InkWell(
            onTap: () { m['reaction'] = e; store.putMsg(m); Navigator.pop(context); },
            child: Text(e, style: const TextStyle(fontSize: 28)))).toList())),
        ListTile(leading: const Icon(Icons.reply), title: const Text('Responder'),
            onTap: () { setState(() => replyTo = S(m['text'])); Navigator.pop(context); }),
        ListTile(leading: const Icon(Icons.star),
            title: Text(B(m['star']) ? 'Quitar destacado' : 'Destacar'),
            onTap: () { m['star'] = !B(m['star']); store.putMsg(m); Navigator.pop(context); }),
        ListTile(leading: const Icon(Icons.copy), title: const Text('Copiar'),
            onTap: () { Clipboard.setData(ClipboardData(text: S(m['text'])));
              Navigator.pop(context); }),
        ListTile(leading: const Icon(Icons.delete), title: const Text('Eliminar'),
            onTap: () {
              if (B(store.cfg['antiDelete']) && !B(m['mine'])) {
                m['text'] = '🚫 Mensaje eliminado (anti-eliminar: ${S(m['text'])})';
              } else {
                m['text'] = '🚫 Este mensaje fue eliminado';
                m['image'] = ''; m['voice'] = 0;
              }
              store.putMsg(m); Navigator.pop(context);
            }),
      ])));
  }

  @override Widget build(BuildContext context) {
    final c = store.chat(widget.chatId) ?? {'name': 'Chat', 'color': 0xFF128C7E};
    final ms = store.msgs(widget.chatId);
    final wall = wallpapers[N(store.cfg['wallpaper']).toInt().clamp(0, wallpapers.length - 1)];
    final font = N(store.cfg['font']).toDouble();
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          avatar(S(c['name']), N(c['color']).toInt(), r: 18),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S(c['name']), style: const TextStyle(fontSize: 17)),
            Text(B(store.cfg['hideOnline']) ? '' : 'en línea',
                style: const TextStyle(fontSize: 12)),
          ])),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.videocam),
              onPressed: () => startCall(context, S(c['name']), true)),
          IconButton(icon: const Icon(Icons.call),
              onPressed: () => startCall(context, S(c['name']), false)),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'temp') { c['temp'] = !B(c['temp']); store.putChat(c); }
              if (v == 'lock') { c['locked'] = !B(c['locked']); store.putChat(c); }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'temp',
                  child: Text(B(c['temp']) ? 'Temporales: activados' : 'Mensajes temporales')),
              PopupMenuItem(value: 'lock',
                  child: Text(B(c['locked']) ? 'Desbloquear chat' : 'Bloquear chat')),
            ]),
        ],
      ),
      body: Container(color: B(store.cfg['dark']) ? const Color(0xFF0B141A) : wall,
        child: Column(children: [
          if (B(c['temp'])) const Padding(padding: EdgeInsets.all(8),
              child: Chip(label: Text('⏱ Mensajes temporales activados'))),
          Expanded(child: ListView.builder(
            padding: const EdgeInsets.all(12), itemCount: ms.length,
            itemBuilder: (_, i) {
              final m = ms[i];
              final mine = B(m['mine']);
              return Align(
                alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                child: GestureDetector(
                  onLongPress: () => msgMenu(m),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.78),
                    decoration: BoxDecoration(
                      color: mine
                          ? (B(store.cfg['dark']) ? const Color(0xFF005C4B)
                              : const Color(0xFFD9FDD3))
                          : (B(store.cfg['dark']) ? const Color(0xFF1F2C34)
                              : Colors.white),
                      borderRadius: BorderRadius.circular(12)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (S(m['replyTo']).isNotEmpty) Container(
                        padding: const EdgeInsets.all(6),
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(color: Colors.black12,
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(S(m['replyTo']),
                            style: const TextStyle(fontStyle: FontStyle.italic))),
                      if (S(m['image']).isNotEmpty && File(S(m['image'])).existsSync())
                        ClipRRect(borderRadius: BorderRadius.circular(10),
                            child: Image.file(File(S(m['image'])), width: 220)),
                      if (N(m['voice']) > 0) Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.play_arrow),
                        const SizedBox(width: 6),
                        Text('🎤 0:${N(m['voice']).toInt().toString().padLeft(2, '0')}'),
                      ]),
                      if (S(m['text']).isNotEmpty)
                        Text(S(m['text']), style: TextStyle(fontSize: font)),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        if (B(m['star'])) const Icon(Icons.star, size: 14, color: Colors.amber),
                        Text(S(m['time']),
                            style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        if (mine) Icon(
                          S(m['status']) == 'sent' ? Icons.check : Icons.done_all,
                          size: 16,
                          color: S(m['status']) == 'read' && !B(store.cfg['hideRead'])
                              ? const Color(0xFF53BDEB) : Colors.grey),
                        if (S(m['reaction']).isNotEmpty) Text(' ${S(m['reaction'])}'),
                      ]),
                    ]),
                  ),
                ),
              );
            })),
          if (replyTo.isNotEmpty) Container(
            color: Colors.black12, padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(child: Text('Respondiendo: $replyTo',
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
              IconButton(icon: const Icon(Icons.close),
                  onPressed: () => setState(() => replyTo = '')),
            ])),
          if (showEmoji) SizedBox(height: 90, child: GridView.count(
            crossAxisCount: 8,
            children: emojis.map((e) => InkWell(
              onTap: () => setState(() => ctrl.text += e),
              child: Center(child: Text(e, style: const TextStyle(fontSize: 26))),
            )).toList())),
          SafeArea(child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
            Expanded(child: TextField(controller: ctrl,
              decoration: InputDecoration(
                hintText: 'Mensaje', filled: true,
                fillColor: B(store.cfg['dark']) ? const Color(0xFF1F2C34) : Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none),
                prefixIcon: IconButton(icon: const Icon(Icons.emoji_emotions_outlined),
                    onPressed: () => setState(() => showEmoji = !showEmoji)),
                suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.attach_file), onPressed: pickPhoto),
                  IconButton(icon: const Icon(Icons.schedule), onPressed: schedule),
                  IconButton(icon: const Icon(Icons.camera_alt), onPressed: pickPhoto),
                ]),
              ))),
            const SizedBox(width: 6),
            FloatingActionButton.small(
              onPressed: () {
                final t = ctrl.text.trim();
                if (t.isEmpty) { voiceNote(); return; }
                store.send(widget.chatId, t, replyTo: replyTo);
                ctrl.clear();
                setState(() => replyTo = '');
              },
              child: Icon(ctrl.text.isEmpty ? Icons.mic : Icons.send, color: Colors.white),
            ),
          ]))),
        ])),
    );
  }
}

void startCall(BuildContext context, String name, bool video) {
  final list = L(store.d['calls']);
  list.insert(0, {'id': store.nextId('calls'), 'name': name, 'video': video,
    'incoming': false, 'missed': false, 'time': 'Hoy ${nowT()}'});
  store.d['calls'] = list;
  store.save();
  Navigator.push(context, MaterialPageRoute(
      builder: (_) => CallPage(name: name, video: video)));
}

class CallPage extends StatefulWidget {
  final String name; final bool video;
  const CallPage({super.key, required this.name, required this.video});
  @override State<CallPage> createState() => _CallPageState();
}
class _CallPageState extends State<CallPage> {
  int sec = 0; Timer? t;
  @override void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => sec++);
    });
  }
  @override void dispose() { t?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0B141A),
    body: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      avatar(widget.name, 0xFF128C7E, r: 56),
      const SizedBox(height: 16),
      Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 26)),
      Text(widget.video ? 'Videollamada' : 'Llamada de voz',
          style: const TextStyle(color: Colors.white70)),
      Text('${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}',
          style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 48),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        const CircleAvatar(radius: 28, backgroundColor: Color(0xFF1F2C34),
            child: Icon(Icons.mic_off, color: Colors.white)),
        FloatingActionButton(backgroundColor: Colors.red,
            onPressed: () => Navigator.pop(context),
            child: const Icon(Icons.call_end, color: Colors.white)),
        const CircleAvatar(radius: 28, backgroundColor: Color(0xFF1F2C34),
            child: Icon(Icons.volume_up, color: Colors.white)),
      ]),
    ])),
  );
}

class StatusPage extends StatelessWidget {
  const StatusPage({super.key});
  @override Widget build(BuildContext context) {
    final list = L(store.d['statuses']).map(M).toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      ListTile(
        leading: Stack(children: [
          avatar('Yo', 0xFF128C7E),
          Positioned(right: 0, bottom: 0, child: CircleAvatar(radius: 10,
              backgroundColor: store.theme.accent,
              child: const Icon(Icons.add, size: 14, color: Colors.white))),
        ]),
        title: const Text('Mi estado', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text('Toca para añadir una actualización'),
        onTap: () async {
          final t = await askText(context, 'Nuevo estado', hint: 'Texto del estado');
          if (t == null || t.isEmpty) return;
          final l = L(store.d['statuses']);
          l.insert(0, {'id': store.nextId('statuses'), 'name': 'Mi estado',
            'text': t, 'time': 'Ahora', 'image': '', 'mine': true});
          store.d['statuses'] = l; store.save();
        },
      ),
      const Divider(),
      const Padding(padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('Actualizaciones recientes',
              style: TextStyle(fontWeight: FontWeight.bold))),
      ...list.map((s) => ListTile(
        leading: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(shape: BoxShape.circle,
              border: Border.all(color: store.theme.accent, width: 3)),
          child: avatar(S(s['name']), 0xFF128C7E, r: 22)),
        title: Text(S(s['name'])),
        subtitle: Text('${S(s['text'])} · ${S(s['time'])}'),
        onTap: () => showDialog(context: context, builder: (_) => Dialog(
          backgroundColor: store.theme.primary,
          child: SizedBox(height: 420, child: Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(S(s['text']), textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 28))))),
        )),
      )),
    ]);
  }
}

class CallsPage extends StatelessWidget {
  const CallsPage({super.key});
  @override Widget build(BuildContext context) {
    final list = L(store.d['calls']).map(M).toList();
    return ListView.builder(itemCount: list.length, itemBuilder: (_, i) {
      final c = list[i];
      return ListTile(
        leading: avatar(S(c['name']), 0xFF128C7E),
        title: Text(S(c['name']),
            style: TextStyle(color: B(c['missed']) ? Colors.red : null)),
        subtitle: Row(children: [
          Icon(B(c['incoming']) ? Icons.call_received : Icons.call_made,
              size: 16, color: B(c['missed']) ? Colors.red : Colors.green),
          const SizedBox(width: 4), Text(S(c['time'])),
        ]),
        trailing: IconButton(
          icon: Icon(B(c['video']) ? Icons.videocam : Icons.call,
              color: store.theme.primary),
          onPressed: () => startCall(context, S(c['name']), B(c['video']))),
      );
    });
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  void setSet(String k, dynamic v) {
    final s = store.cfg; s[k] = v; store.d['settings'] = s; store.save();
  }
  @override Widget build(BuildContext context) {
    final s = store.cfg;
    final scheduled = L(store.d['scheduled']).map(M).toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      const ListTile(leading: CircleAvatar(radius: 28,
          backgroundColor: Color(0xFF128C7E),
          child: Icon(Icons.person, color: Colors.white)),
        title: Text('Cristhian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        subtitle: Text('WhatsApp Plus · en el teléfono')),
      const Divider(),
      const Text('Temas Plus', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (var i = 0; i < themes.length; i++)
          InkWell(onTap: () => setSet('theme', i), child: Column(children: [
            Container(width: 52, height: 52,
              decoration: BoxDecoration(color: themes[i].primary, shape: BoxShape.circle,
                border: Border.all(
                    color: N(s['theme']) == i ? themes[i].accent : Colors.transparent,
                    width: 4)),
              child: N(s['theme']) == i
                  ? const Icon(Icons.check, color: Colors.white) : null),
            SizedBox(width: 64, child: Text(themes[i].name,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
          ])),
      ]),
      SwitchListTile(title: const Text('Modo oscuro'), value: B(s['dark']),
          onChanged: (v) => setSet('dark', v)),
      const Text('Fondo de chat', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 10, children: [
        for (var i = 0; i < wallpapers.length; i++)
          InkWell(onTap: () => setSet('wallpaper', i), child: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: wallpapers[i],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: N(s['wallpaper']) == i ? store.theme.accent : Colors.grey,
                  width: 3)))),
      ]),
      ListTile(title: const Text('Tamaño de fuente'),
          subtitle: Slider(value: N(s['font']).toDouble().clamp(12, 22),
              min: 12, max: 22, divisions: 10,
              label: '${N(s['font']).round()}',
              onChanged: (v) => setSet('font', v))),
      const Divider(),
      const Text('Privacidad Plus',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      SwitchListTile(title: const Text('Ocultar en línea'), value: B(s['hideOnline']),
          onChanged: (v) => setSet('hideOnline', v)),
      SwitchListTile(title: const Text('Ocultar visto (ticks azules)'),
          value: B(s['hideRead']), onChanged: (v) => setSet('hideRead', v)),
      SwitchListTile(title: const Text('Ocultar escribiendo…'),
          value: B(s['hideTyping']), onChanged: (v) => setSet('hideTyping', v)),
      SwitchListTile(title: const Text('Anti-eliminar mensajes'),
          value: B(s['antiDelete']), onChanged: (v) => setSet('antiDelete', v)),
      SwitchListTile(title: const Text('Respuesta automática de ejemplos'),
          value: B(s['autoReply']), onChanged: (v) => setSet('autoReply', v)),
      ListTile(leading: const Icon(Icons.lock),
          title: const Text('PIN de bloqueo de chat'),
          subtitle: Text('Actual: ${S(s['pin'])} · toca para cambiar'),
          onTap: () async {
            final p = await askText(context, 'Nuevo PIN', hint: 'PIN', obscure: true);
            if (p != null && p.length >= 4) setSet('pin', p);
          }),
      const Divider(),
      Text('Mensajes programados (${scheduled.length})',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ...scheduled.map((e) => ListTile(
        leading: const Icon(Icons.schedule),
        title: Text(S(e['text'])),
        subtitle: Text(DateTime.fromMillisecondsSinceEpoch(N(e['at']).toInt())
            .toString().substring(0, 16)),
        trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () {
          store.d['scheduled'] = L(store.d['scheduled']).map(M)
              .where((x) => N(x['id']) != N(e['id'])).toList();
          store.save();
        }),
      )),
      const Divider(),
      ListTile(leading: const Icon(Icons.backup), title: const Text('Respaldo'),
          subtitle: const Text('Copiar respaldo en JSON'),
          onTap: () {
            Clipboard.setData(ClipboardData(text: jsonEncode(store.d)));
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Respaldo copiado')));
          }),
      ListTile(leading: const Icon(Icons.delete_sweep),
          title: const Text('Eliminar chats de ejemplo'),
          onTap: () async {
            final ok = await showDialog<bool>(context: context,
                builder: (_) => AlertDialog(
                  title: const Text('¿Eliminar ejemplos?'),
                  content: const Text('Se borran chats, mensajes, estados y llamadas de ejemplo.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar')),
                    FilledButton(onPressed: () => Navigator.pop(context, true),
                        child: const Text('Eliminar')),
                  ]));
            if (ok == true) {
              final keep = store.cfg;
              store.d = seed();
              store.d['chats'] = []; store.d['messages'] = [];
              store.d['statuses'] = []; store.d['calls'] = [];
              store.d['scheduled'] = []; store.d['settings'] = keep;
              store.save();
            }
          }),
      const SizedBox(height: 24),
      const Center(child: Text('WhatsApp Plus · clon en tu teléfono',
          style: TextStyle(color: Colors.grey))),
    ]);
  }
}
