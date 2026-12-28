// Mi Rosario · Recemos juntos
// Desarrollada por Christian Manuel Berasategui (christian.berasategui@gmail.com)
//
// Versión de prueba: las oraciones suenan con el motor de voz del teléfono.
// En la versión final se reemplazan por grabaciones de personas reales.

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show IsolateNameServer;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

// ---------------------------------------------------------------- colores
final ValueNotifier<bool> nocheVN = ValueNotifier(false);
bool get modoNoche => nocheVN.value;
// estilo Google Classroom
Color get cFondo =>
    modoNoche ? const Color(0xFF202124) : const Color(0xFFFFFFFF);
Color get cFondo2 =>
    modoNoche ? const Color(0xFF3C4043) : const Color(0xFFDADCE0);
Color get cTinta =>
    modoNoche ? const Color(0xFFE8EAED) : const Color(0xFF3C4043);
Color get cSuave =>
    modoNoche ? const Color(0xFF9AA0A6) : const Color(0xFF5F6368);
Color get cTarjeta =>
    modoNoche ? const Color(0xFF292A2D) : const Color(0xFFFFFFFF);
const cRojo = Color(0xFF1967D2); // acento (azul)
const cOro = Color(0xFF1967D2);
const cBoton = Color(0xFF1967D2);
const cAzulClaro = Color(0xFFE8F0FE);
const cAzulOscuro = Color(0xFF174EA6);
Color colorSerie(String s) =>
    const {
      'goz': Color(0xFF1967D2),
      'lum': Color(0xFFE8710A),
      'dol': Color(0xFF9334E6),
      'glo': Color(0xFF129EAF),
    }[s] ??
    const Color(0xFF1967D2);
const cMarco = Color(0xFFC97A4A);
const cVerde = Color(0xFF2E6F65);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RosarioApp());
}

/// Nombre del puerto por el que los botones de la notificación del rezo llegan a la app.
const puertoRezo = 'mi_rosario_rezo';

/// Los botones de la notificación (Pausar, Seguir, Detener) corren en otro
/// isolate: se pasa la orden a la app, que sigue abierta en el mismo proceso.
@pragma('vm:entry-point')
void accionRezoEnSegundoPlano(NotificationResponse r) {
  IsolateNameServer.lookupPortByName(puertoRezo)?.send(r.actionId);
}

/// Jaculatorias tradicionales después de cada Gloria (Fátima y la invocación muy rezada en Argentina).
const jaculatoriasTexto = [
  'Oh Jesús mío, perdona nuestros pecados, líbranos del fuego del infierno, lleva al cielo a todas las almas, especialmente a las más necesitadas de tu misericordia.',
  'María, Madre de gracia, Madre de piedad y misericordia, defiéndenos de nuestros enemigos y ampáranos ahora y en la hora de nuestra muerte. Amén.',
];

/// Letanías y oraciones finales (opcionales), en el orden de la página que eligió el autor.
const tresAve = [
  [
    "Dios te salve, María, Hija de Dios Padre, llena eres de gracia, el Señor es contigo; bendita tú eres entre todas las mujeres, y bendito es el fruto de tu vientre, Jesús.",
    "Santa María, Madre de Dios, ruega por nosotros, pecadores, ahora y en la hora de nuestra muerte. Amén."
  ],
  [
    "Dios te salve, María, Madre de Dios Hijo, llena eres de gracia, el Señor es contigo; bendita tú eres entre todas las mujeres, y bendito es el fruto de tu vientre, Jesús.",
    "Santa María, Madre de Dios, ruega por nosotros, pecadores, ahora y en la hora de nuestra muerte. Amén."
  ],
  [
    "Dios te salve, María, Esposa de Dios Espíritu Santo, llena eres de gracia, el Señor es contigo; bendita tú eres entre todas las mujeres, y bendito es el fruto de tu vientre, Jesús.",
    "Santa María, Madre de Dios, ruega por nosotros, pecadores, ahora y en la hora de nuestra muerte. Amén."
  ]
];
const bajoTuAmparo = [
  "Bajo tu amparo nos acogemos, santa Madre de Dios; no desprecies las súplicas que te dirigimos en nuestras necesidades;",
  "antes bien, líbranos siempre de todos los peligros, ¡oh Virgen gloriosa y bendita!"
];
const credoTexto = [
  'Creo en Dios, Padre todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de santa María Virgen, padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos.',
  'Creo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los pecados, la resurrección de la carne y la vida eterna. Amén.',
];

/// Intenciones de las tres Avemarías del comienzo tradicional.
const virtudesTexto = [
  'Para que Dios nos aumente la fe.',
  'Para que Dios nos aumente la esperanza.',
  'Para que Dios nos aumente la caridad.',
];

const letaniasTexto = [
  ["Señor, ten piedad.", "Señor, ten piedad."],
  ["Cristo, ten piedad.", "Cristo, ten piedad."],
  ["Señor, ten piedad.", "Señor, ten piedad."],
  ["Cristo, óyenos.", "Cristo, óyenos."],
  ["Cristo, escúchanos.", "Cristo, escúchanos."],
  ["Dios, Padre celestial,", "ten misericordia de nosotros."],
  ["Dios Hijo, Redentor del mundo,", "ten misericordia de nosotros."],
  ["Dios Espíritu Santo,", "ten misericordia de nosotros."],
  ["Trinidad Santa, un solo Dios,", "ten misericordia de nosotros."],
  ["Santa María,", "ruega por nosotros."],
  ["Santa Madre de Dios,", "ruega por nosotros."],
  ["Santa Virgen de las vírgenes,", "ruega por nosotros."],
  ["Madre de Cristo,", "ruega por nosotros."],
  ["Madre de la Iglesia,", "ruega por nosotros."],
  ["Madre de la misericordia,", "ruega por nosotros."],
  ["Madre de la divina gracia,", "ruega por nosotros."],
  ["Madre de la esperanza,", "ruega por nosotros."],
  ["Madre purísima,", "ruega por nosotros."],
  ["Madre castísima,", "ruega por nosotros."],
  ["Madre siempre virgen,", "ruega por nosotros."],
  ["Madre inmaculada,", "ruega por nosotros."],
  ["Madre amable,", "ruega por nosotros."],
  ["Madre admirable,", "ruega por nosotros."],
  ["Madre del buen consejo,", "ruega por nosotros."],
  ["Madre del Creador,", "ruega por nosotros."],
  ["Madre del Salvador,", "ruega por nosotros."],
  ["Virgen prudentísima,", "ruega por nosotros."],
  ["Virgen digna de veneración,", "ruega por nosotros."],
  ["Virgen digna de alabanza,", "ruega por nosotros."],
  ["Virgen poderosa,", "ruega por nosotros."],
  ["Virgen clemente,", "ruega por nosotros."],
  ["Virgen fiel,", "ruega por nosotros."],
  ["Espejo de justicia,", "ruega por nosotros."],
  ["Trono de la sabiduría,", "ruega por nosotros."],
  ["Causa de nuestra alegría,", "ruega por nosotros."],
  ["Vaso espiritual,", "ruega por nosotros."],
  ["Vaso digno de honor,", "ruega por nosotros."],
  ["Vaso de insigne devoción,", "ruega por nosotros."],
  ["Rosa mística,", "ruega por nosotros."],
  ["Torre de David,", "ruega por nosotros."],
  ["Torre de marfil,", "ruega por nosotros."],
  ["Casa de oro,", "ruega por nosotros."],
  ["Arca de la alianza,", "ruega por nosotros."],
  ["Puerta del cielo,", "ruega por nosotros."],
  ["Estrella de la mañana,", "ruega por nosotros."],
  ["Salud de los enfermos,", "ruega por nosotros."],
  ["Refugio de los pecadores,", "ruega por nosotros."],
  ["Consuelo de los migrantes,", "ruega por nosotros."],
  ["Consoladora de los afligidos,", "ruega por nosotros."],
  ["Auxilio de los cristianos,", "ruega por nosotros."],
  ["Reina de los ángeles,", "ruega por nosotros."],
  ["Reina de los patriarcas,", "ruega por nosotros."],
  ["Reina de los profetas,", "ruega por nosotros."],
  ["Reina de los apóstoles,", "ruega por nosotros."],
  ["Reina de los mártires,", "ruega por nosotros."],
  ["Reina de los confesores,", "ruega por nosotros."],
  ["Reina de las vírgenes,", "ruega por nosotros."],
  ["Reina de todos los santos,", "ruega por nosotros."],
  ["Reina concebida sin pecado original,", "ruega por nosotros."],
  ["Reina asunta a los cielos,", "ruega por nosotros."],
  ["Reina del santísimo Rosario,", "ruega por nosotros."],
  ["Reina de la familia,", "ruega por nosotros."],
  ["Reina de la paz,", "ruega por nosotros."],
  ["Cordero de Dios, que quitas el pecado del mundo,", "perdónanos, Señor."],
  ["Cordero de Dios, que quitas el pecado del mundo,", "escúchanos, Señor."],
  [
    "Cordero de Dios, que quitas el pecado del mundo,",
    "ten misericordia de nosotros."
  ],
  [
    "Ruega por nosotros, santa Madre de Dios,",
    "para que seamos dignos de alcanzar las promesas de nuestro Señor Jesucristo."
  ]
];
const rosaMisticaTexto = [
  'Virgen Inmaculada, Rosa Mística, en honor de tu Divino Hijo, nos postramos ante Ti implorando la misericordia de Dios. No por nuestros méritos, sino por la bondad de tu Corazón maternal, concédenos ayuda y gracia con la seguridad de escucharnos.',
  'Rosa Mística, Madre de Jesús, Reina del Santo Rosario y Madre de la Iglesia -del Cuerpo Místico de Cristo-, te pedimos que concedas al mundo, rasgado por la discordia, la unidad y la paz y todas aquellas gracias que puedan cambiar los corazones de todos tus hijos.',
  'Rosa Mística, Reina de los Apóstoles, haz que alrededor de los altares eucarísticos surjan muchas vocaciones sacerdotales y religiosas para que difundan con la santidad de sus vidas y con celo apostólico el Reino de tu Hijo Jesús por todo el mundo. Derrama sobre nosotros tus gracias celestiales.',
];

const rosaMisticaLectura =
    'Virgen Inmaculada, Rosa Mística, en honor de tu Divino Hijo, nos postramos ante Ti implorando la misericordia de Dios.\n\nNo por nuestros méritos, sino por la bondad de tu Corazón maternal, concédenos ayuda y gracia con la seguridad de escucharnos.\n\nAve María, etc.\n\nRosa Mística, Madre de Jesús, Reina del Santo Rosario y Madre de la Iglesia -del Cuerpo Místico de Cristo-, te pedimos que concedas al mundo, rasgado por la discordia, la unidad y la paz y todas aquellas gracias que puedan cambiar los corazones de todos tus hijos.\n\nAve María, etc.\n\nRosa Mística, Reina de los Apóstoles, haz que alrededor de los altares eucarísticos surjan muchas vocaciones sacerdotales y religiosas para que difundan con la santidad de sus vidas y con celo apostólico el Reino de tu Hijo Jesús por todo el mundo.\n\nDerrama sobre nosotros tus gracias celestiales.\n\nDios te salve, etc.';

const oremosTexto = [
  "Oremos. Infunde, Señor, tu gracia en nuestras almas, para que, los que hemos conocido por el anuncio del ángel la encarnación de tu Hijo Jesucristo, por su pasión y su cruz seamos llevados a la gloria de la resurrección.",
  "Por el mismo Jesucristo nuestro Señor. Amén."
];
const intencionesTexto = [
  ["Por las necesidades de la Iglesia y del Estado.", "pg"],
  ["Por el obispo de esta diócesis.", "pg"],
  ["Por las almas del purgatorio.", "pa"]
];
const descansoTexto = [
  ["Dales, Señor, el descanso eterno.", "Y brille para ellas la luz perpetua."],
  ["Descansen en paz.", "Amén."]
];

/// Clave de cada texto fijo; la misma cuenta se hace al generar los audios.
String fnv(String t) {
  var h = 0x811c9dc5;
  for (final c in t.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h.toRadixString(16).padLeft(8, '0');
}

class RosarioApp extends StatelessWidget {
  const RosarioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: nocheVN,
      builder: (context, noche, _) => MaterialApp(
        title: 'Mi Rosario',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: noche ? Brightness.dark : Brightness.light,
          scaffoldBackgroundColor: cFondo,
          colorScheme: ColorScheme.fromSeed(
              seedColor: cBoton,
              surface: cFondo,
              brightness: noche ? Brightness.dark : Brightness.light),
        ),
        home: const Inicio(),
      ),
    );
  }
}

// ---------------------------------------------------------------- datos
class Datos {
  final Map<String, dynamic> sets;
  final List<String> pn, ave, gl, cruz, pesame, salve, ord, dia;
  final Map<String, dynamic> lect, ref, pint;
  /// Lecturas de la Biblia Platense de Straubinger: se usan desde 2027.
  final Map<String, dynamic> lectS;
  final Map<String, String> nota;
  final Map<String, String> santoral;
  final List<List<dynamic>> fiestas;
  final Map<String, String> aut;
  /// Quién es cada autor: se muestra en pantalla y nunca se lee en voz alta.
  final Map<String, String> bio;
  /// Autores con derechos vigentes: sus reflexiones se escribieron para la app, inspiradas en ellos.
  final Set<String> inspirados;

  Datos(Map<String, dynamic> j)
      : sets = Map<String, dynamic>.from(j['SETS']),
        pn = List<String>.from(j['PN']),
        ave = List<String>.from(j['AVE']),
        gl = List<String>.from(j['GL']),
        cruz = List<String>.from(j['CRUZ']),
        pesame = List<String>.from(j['PESAME']),
        salve = List<String>.from(j['SALVE']),
        ord = List<String>.from(j['ORD']),
        dia = List<String>.from(j['DIA']),
        lect = Map<String, dynamic>.from(j['LECT']),
        lectS = Map<String, dynamic>.from(j['LECT_S'] ?? const {}),
        ref = Map<String, dynamic>.from(j['REF']),
        pint = Map<String, dynamic>.from(j['PINT']),
        aut = Map<String, String>.from(j['AUT']),
        bio = Map<String, String>.from(j['BIO'] ?? const {}),
        inspirados = Set<String>.from(j['INSP'] ?? const []),
        nota = Map<String, String>.from(j['NOTA'] ?? const {}),
        santoral = Map<String, String>.from(j['SANTORAL'] ?? const {}),
        fiestas = [
          for (final f in (j['FIESTAS'] as List? ?? const []))
            List<dynamic>.from(f)
        ];

  /// Santo o fiesta de ese día en el santoral.
  String santoDe(DateTime t) =>
      santoral[
          '${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}'] ??
      '';

  /// Fiesta mariana de ese día, o null.
  String? fiestaDe(DateTime t) {
    for (final f in fiestas) {
      if (f[0] == t.month && f[1] == t.day) return f[2] as String;
    }
    return null;
  }

  /// Próxima fiesta mariana después de ese día: [mes, día, nombre].
  List<dynamic>? proximaFiesta(DateTime t) {
    if (fiestas.isEmpty) return null;
    for (final f in fiestas) {
      final m = f[0] as int, dd = f[1] as int;
      if (m > t.month || (m == t.month && dd > t.day)) return f;
    }
    return fiestas.first;
  }

  static const series = ['goz', 'lum', 'dol', 'glo'];

  // DateTime.weekday: 1 lunes ... 7 domingo
  static String serieDelDia(int weekday) => const {
        1: 'goz',
        2: 'dol',
        3: 'glo',
        4: 'lum',
        5: 'dol',
        6: 'goz',
        7: 'glo'
      }[weekday]!;

  String nombreSerie(String s) => sets[s]['n'] as String;
  String diasSerie(String s) => sets[s]['d'] as String;
  String singular(String s) => sets[s]['sg'] as String;
  String misterio(String s, int n) => (sets[s]['it'] as List)[n - 1] as String;
  String cita(String s, int n) =>
      ((sets[s]['cit'] as List?) ?? const [])[n - 1]?.toString() ?? '';
  String titulo(String s, int n) => '${ord[n]} misterio ${singular(s)}';

  /// Desde el 1 de enero de 2027 la traducción de Straubinger es de dominio
  /// público en la Argentina (70 años después de su muerte, en 1956).
  static bool conStraubinger([DateTime? hoy]) =>
      !(hoy ?? DateTime.now()).isBefore(DateTime(2027, 1, 1));

  List<String>? lectura(String s, int n, {DateTime? hoy}) {
    final st = conStraubinger(hoy) ? lectS['$s-$n'] : null;
    final l = st ?? lect['$s-$n'] ?? (s == 'goz' ? lect['$n'] : null);
    return l == null ? null : List<String>.from(l);
  }

  /// Fruto del misterio (la virtud que se pide al rezarlo), o null.
  String? fruto(String s, int n) {
    final f = sets[s]['fr'] as List?;
    return f == null || f.length < n ? null : f[n - 1] as String;
  }

  /// Reflexión del misterio: solo la del autor elegido. Si ese autor no escribió sobre el misterio, no hay.
  ({String texto, String fuente, String autor})? reflexion(
      String s, int n, String autor) {
    final r = ref['$s-$n'];
    if (r == null) return null;
    final m = Map<String, dynamic>.from(r);
    if (!m.containsKey(autor)) return null;
    final v = Map<String, dynamic>.from(m[autor]);
    return (
      texto: v['t'] as String,
      fuente: v['s'] as String,
      autor: inspirados.contains(autor)
          ? 'Inspirada en ${(aut[autor] ?? autor).replaceFirst('San ', 'san ')}'
          : aut[autor] ?? autor
    );
  }

  /// Solo los autores con reflexión en los veinte misterios.
  static const ordenAutores = [
    'jp2',
    'guardini',
    'escriva',
    'agustin',
    'bernardo',
    'tomas',
    'leon13'
  ];
  List<String> get autores => [
        for (final a in ordenAutores)
          if (aut.containsKey(a)) a
      ];

  List<dynamic> pintura(String s, int n) => List<dynamic>.from(pint['$s-$n']);
}

// ---------------------------------------------------------------- pasos del rezo
enum Lado { guia, grupo }

class Paso {
  final String texto, quien;
  final Lado lado;
  final int misterio; // 0 inicio, 1-5 misterios, 6 Salve
  final int cuenta; // -1 sin cuenta, 0 Padrenuestro, 1-10 Avemarías, 11 Gloria
  // la reflexión la lee la voz contraria a la de la guía
  final bool otraVoz;
  // audios grabados (voces Julia y Carlfm)
  final List<String>? audio;
  // la reflexión la lee siempre Julia
  final bool reflexion;
  // quién es el autor de la reflexión: solo en pantalla
  final String bio;
  const Paso(this.texto, this.quien, this.lado, this.misterio, this.cuenta,
      {this.otraVoz = false, this.audio, this.reflexion = false, this.bio = ''});
}

/// Las dos partes del Avemaría tienen tres grabaciones por voz que se van turnando.
const turnoAvemaria = {'t-81fcd41b', 't-bac23939'};

/// Audios de un paso: los propios, o el de su texto (con el turno del Avemaría).
List<String> clavesDeAudio(Paso p) {
  if (p.audio != null) return p.audio!;
  final c = 't-${fnv(p.texto.trim())}';
  if (turnoAvemaria.contains(c)) {
    final i = (math.max(p.cuenta, 0) + math.max(p.misterio, 0)) % 3;
    return [i == 0 ? c : '$c-${i + 1}'];
  }
  return [c];
}

// ---------------------------------------------------------------- días de rezo
const mesesTexto = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre'
];

/// Fecha en formato yyyy-MM-dd.
String diaIso(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// Suma el día a la lista, sin repetir y guardando solo los últimos 800.
List<String> anotarDiaEn(List<String> dias, String dia) {
  final l = [...dias];
  if (!l.contains(dia)) l.add(dia);
  return l.length > 800 ? l.sublist(l.length - 800) : l;
}

/// Días seguidos rezados, contando desde hoy (o desde ayer si hoy todavía no).
int rachaDias(Set<String> dias, DateTime hoy) {
  var t = DateTime(hoy.year, hoy.month, hoy.day);
  if (!dias.contains(diaIso(t))) t = DateTime(t.year, t.month, t.day - 1);
  var r = 0;
  while (dias.contains(diaIso(t))) {
    r++;
    t = DateTime(t.year, t.month, t.day - 1);
  }
  return r;
}

/// Cuántos días del mes de [hoy] se rezó.
int diasDelMes(Set<String> dias, DateTime hoy) {
  final pre = diaIso(hoy).substring(0, 8);
  return dias.where((d) => d.startsWith(pre)).length;
}

String textoDiasRezo(Set<String> dias, DateTime hoy) {
  final n = diasDelMes(dias, hoy);
  if (n == 0) return 'Cuando termines un Rosario, el día queda marcado acá.';
  final r = rachaDias(dias, hoy);
  return 'En ${mesesTexto[hoy.month - 1]} rezaste el Rosario ${n == 1 ? 'un día' : '$n días'}${r > 1 ? '; llevás $r días seguidos.' : '.'}';
}

enum Modo { escuchar, rezar, silencio }

// ---------------------------------------------------------------- pantalla principal
class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  Datos? d;
  final tts = FlutterTts();
  // se crea recién cuando hace falta tocar un audio grabado
  AudioPlayer? _reproductor;
  AudioPlayer get reproductor => _reproductor ??= _nuevoReproductor();

  // la voz sigue sonando con la pantalla apagada
  static final _contextoAudio = AudioContext(
      android: const AudioContextAndroid(
          stayAwake: true,
          contentType: AndroidContentType.speech,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.gain));
  AudioPlayer _nuevoReproductor() {
    final r = AudioPlayer();
    r.setAudioContext(_contextoAudio).catchError((_) {});
    return r;
  }
  List<Map<String, String>> voces = [];

  // ajustes
  late String serie;
  int desde = 1;
  Modo modo = Modo.rezar;
  bool guiaHombre = false;
  bool inicioYSalve = true;
  bool conReflexion = true;
  bool reflBreve = false;
  bool jaculatorias = true;
  bool letanias = false;
  bool aperturaTradicional = false;
  bool credo = false;
  bool virtudes = false;
  bool get rezoCompleto =>
      inicioYSalve &&
      aperturaTradicional &&
      credo &&
      virtudes &&
      jaculatorias &&
      letanias;
  /// Activa todas las partes opcionales, o vuelve al rezo breve.
  void ponerCompleto(bool v) {
    if (v) inicioYSalve = true;
    aperturaTradicional = credo = virtudes = letanias = v;
    jaculatorias = true;
  }

  bool rosaMistica = false;
  int letra = 0; // 0 normal, 1 grande, 2 muy grande
  double get escala => const [1.0, 1.2, 1.4][letra];
  String autor = 'jp2';
  String? vozGuia, vozGrupo;
  int velocidad = 1; // 0 lenta, 1 normal, 2 rápida
  double get factorVel => const [0.8, 1.0, 1.2][velocidad];
  String intencion = '';
  bool recordatorio = false;
  TimeOfDay horaRecordatorio = const TimeOfDay(hour: 20, minute: 0);
  bool avisosFiestas = false;

  // registro de rosarios rezados (queda solo en el celular)
  int regTotal = 0;
  Map<String, int> regMeses = {};
  String regUltimo = '';
  // días en que se terminó un Rosario (yyyy-MM-dd)
  List<String> diasRezados = [];
  // false: la pantalla queda encendida mientras se reza
  bool pantallaApagable = false;

  // estado del rezo
  int misterio = 1;
  bool rezando = false;

  // pausa: el rezo queda congelado donde está y al continuar sigue desde ahí
  bool pausado = false;
  int nPausas = 0;
  Completer<void>? _espera;
  Future<void> _sigue() async {
    if (pausado) await (_espera ??= Completer<void>()).future;
  }

  void _soltarPausa() {
    pausado = false;
    _espera?.complete();
    _espera = null;
  }

  Future<void> _pausar() async {
    setState(() {
      pausado = true;
      nPausas++;
    });
    _pantalla(false);
    _notiRezo();
    try {
      if (_reproductor?.state == PlayerState.playing) {
        await _reproductor?.pause();
      }
      await tts.stop();
    } catch (_) {}
  }

  Future<void> _continuar() async {
    _pantalla(true);
    setState(_soltarPausa);
    _notiRezo();
    try {
      if (_reproductor?.state == PlayerState.paused) {
        await _reproductor?.resume();
      }
    } catch (_) {}
  }

  int corrida = 0;
  List<Paso> cola = [];
  int pos = 0;
  Paso? actual;
  final Set<int> decenasHechas = {};
  int cuentaActual = -2;
  bool origenAbierto = false;
  Color get _mc => coloresSerie[serie] ?? const Color(0xFF1967D2);

  @override
  void initState() {
    super.initState();
    serie = Datos.serieDelDia(DateTime.now().weekday);
    _activo = this;
    _cargar();
  }

  Future<void> _cargar() async {
    final j = jsonDecode(await rootBundle.loadString('assets/data.json'));
    final p = await SharedPreferences.getInstance();
    setState(() {
      d = Datos(j);
      // la clave es nueva para que san Juan Pablo II quede como autor inicial
      autor = p.getString('autor4') ?? 'jp2';
      // si quedó guardado un autor que ya no se ofrece, vuelve al inicial
      if (!Datos.ordenAutores.contains(autor)) autor = 'jp2';
      guiaHombre = false; // siempre arranca con guía mujer (Julia)
      inicioYSalve = p.getBool('inicioYSalve') ?? true;
      conReflexion = p.getBool('conReflexion') ?? true;
      reflBreve = p.getBool('reflBreve') ?? false;
      jaculatorias = p.getBool('jaculatorias') ?? true;
      letanias = p.getBool('letanias') ?? false;
      aperturaTradicional = p.getBool('aperturaTradicional') ?? false;
      credo = p.getBool('credo') ?? false;
      virtudes = p.getBool('virtudes') ?? false;
      rosaMistica = p.getBool('rosaMistica') ?? false;
      letra = (p.getInt('letra') ?? 0).clamp(0, 2);
      velocidad = (p.getInt('velocidad') ?? 1).clamp(0, 2);
      intencion = p.getString('intencion') ?? '';
      nocheVN.value = p.getBool('noche') ?? false;
      recordatorio = p.getBool('recordatorio') ?? false;
      horaRecordatorio = TimeOfDay(
          hour: p.getInt('recHora') ?? 20, minute: p.getInt('recMin') ?? 0);
      final m = Modo.values[p.getInt('modo') ?? 1];
      modo = m == Modo.escuchar ? Modo.rezar : m;
      vozGuia = p.getString('vozGuia');
      vozGrupo = p.getString('vozGrupo');
      avisosFiestas = p.getBool('avisosFiestas') ?? false;
      regTotal = p.getInt('regTotal') ?? 0;
      regUltimo = p.getString('regUltimo') ?? '';
      diasRezados = p.getStringList('diasRezados') ?? [];
      pantallaApagable = p.getBool('pantallaApagable') ?? false;
      try {
        regMeses = Map<String, int>.from(
            jsonDecode(p.getString('regMeses') ?? '{}') as Map);
      } catch (_) {
        regMeses = {};
      }
    });
    await _prepararVoz();
  }

  Future<void> _guardar() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('autor4', autor);
    await p.setBool('guiaHombre', guiaHombre);
    await p.setBool('inicioYSalve', inicioYSalve);
    await p.setBool('conReflexion', conReflexion);
    await p.setBool('reflBreve', reflBreve);
    await p.setBool('jaculatorias', jaculatorias);
    await p.setBool('letanias', letanias);
    await p.setBool('aperturaTradicional', aperturaTradicional);
    await p.setBool('credo', credo);
    await p.setBool('virtudes', virtudes);
    await p.setBool('rosaMistica', rosaMistica);
    await p.setInt('letra', letra);
    await p.setInt('velocidad', velocidad);
    await p.setString('intencion', intencion);
    await p.setBool('noche', modoNoche);
    await p.setBool('recordatorio', recordatorio);
    await p.setInt('recHora', horaRecordatorio.hour);
    await p.setInt('recMin', horaRecordatorio.minute);
    await p.setInt('modo', modo.index);
    await p.setBool('avisosFiestas', avisosFiestas);
    await p.setBool('pantallaApagable', pantallaApagable);
    if (vozGuia != null) await p.setString('vozGuia', vozGuia!);
    if (vozGrupo != null) await p.setString('vozGrupo', vozGrupo!);
  }

  // ------------------------------------------------ recordatorio diario
  static final FlutterLocalNotificationsPlugin notis =
      FlutterLocalNotificationsPlugin();
  static bool _notisListas = false;

  Future<void> _prepararNotis() async {
    if (_notisListas) return;
    tzdata.initializeTimeZones();
    try {
      final zona = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zona.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('America/Argentina/Cordoba'));
    }
    await _iniciarNotis();
    _notisListas = true;
  }

  // los mismos ajustes sirven para los avisos y para la notificación del rezo
  static bool _notisIniciadas = false;
  static Future<void> _iniciarNotis() async {
    if (_notisIniciadas) return;
    _escucharBotones();
    await notis.initialize(
      settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: (r) => _accionRezo(r.actionId),
      onDidReceiveBackgroundNotificationResponse: accionRezoEnSegundoPlano,
    );
    _notisIniciadas = true;
  }

  // ------------------------------------------------ notificación del rezo
  static _InicioState? _activo;
  static ReceivePort? _puerto;
  static const _idRezo = 7;

  static void _escucharBotones() {
    if (_puerto != null) return;
    try {
      final rp = ReceivePort();
      IsolateNameServer.removePortNameMapping(puertoRezo);
      IsolateNameServer.registerPortWithName(rp.sendPort, puertoRezo);
      rp.listen((m) => _accionRezo(m is String ? m : null));
      _puerto = rp;
    } catch (_) {}
  }

  static void _accionRezo(String? accion) {
    final e = _activo;
    if (e == null || !e.mounted || !e.rezando || e.modo == Modo.silencio) {
      return;
    }
    switch (accion) {
      case 'pausar':
        if (!e.pausado) e._pausar();
      case 'seguir':
        if (e.pausado) e._continuar();
      case 'detener':
        e._detener();
    }
  }

  bool _notiActiva = false, _servicio = false;
  String _notiUltima = '';
  Future<void> _colaNoti = Future.value();

  String _etapaRezo() {
    final m = actual?.misterio ?? misterio;
    if (m >= 1 && m <= 5) return d!.titulo(serie, m);
    return m == 0 ? 'Oraciones del comienzo' : 'Oraciones del final';
  }

  /// Muestra o actualiza la notificación con los botones del rezo (también en la pantalla bloqueada).
  void _notiRezo() {
    if (!rezando || modo == Modo.silencio || d == null) return;
    final cuerpo = '${_etapaRezo()}${pausado ? ' · en pausa' : ''}';
    final p = pausado;
    _colaNoti = _colaNoti.then((_) => _mostrarNotiRezo(cuerpo, p)).catchError((_) {});
  }

  Future<void> _mostrarNotiRezo(String cuerpo, bool enPausa) async {
    if (!rezando) return;
    if (_notiActiva && cuerpo == _notiUltima) return;
    final detalles = AndroidNotificationDetails('rezo', 'Rezo en curso',
        channelDescription:
            'Muestra el rezo en curso, con botones para pausar o detener',
        importance: Importance.low,
        priority: Priority.low,
        playSound: false,
        enableVibration: false,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        showWhen: false,
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.transport,
        actions: [
          AndroidNotificationAction(
              enPausa ? 'seguir' : 'pausar', enPausa ? 'Seguir' : 'Pausar',
              cancelNotification: false),
          const AndroidNotificationAction('detener', 'Detener',
              cancelNotification: false),
        ]);
    try {
      await _iniciarNotis();
      final android = notis.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      var hecho = false;
      // la primera vez arranca un servicio en primer plano, para que Android
      // no congele la app mientras reza con la pantalla apagada
      if (!_servicio && android != null) {
        try {
          await android.startForegroundService(
              id: _idRezo,
              title: 'Mi Rosario',
              body: cuerpo,
              notificationDetails: detalles,
              startType: AndroidServiceStartType.startNotSticky,
              foregroundServiceTypes: {
                AndroidServiceForegroundType.foregroundServiceTypeMediaPlayback
              });
          _servicio = hecho = true;
        } catch (_) {}
      }
      if (!hecho) {
        await notis.show(
            id: _idRezo,
            title: 'Mi Rosario',
            body: cuerpo,
            notificationDetails: NotificationDetails(android: detalles));
      }
      _notiActiva = true;
      _notiUltima = cuerpo;
    } catch (_) {}
    // si se detuvo mientras se mostraba
    if (!rezando) await _sacarNotiRezo();
  }

  void _quitarNotiRezo() {
    _colaNoti = _colaNoti.then((_) => _sacarNotiRezo()).catchError((_) {});
  }

  Future<void> _sacarNotiRezo() async {
    if (!_notiActiva && !_servicio) return;
    _notiActiva = false;
    _notiUltima = '';
    try {
      if (_servicio) {
        _servicio = false;
        await notis
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.stopForegroundService();
      }
      await notis.cancel(id: _idRezo);
    } catch (_) {}
  }

  /// Pide permiso para mostrar notificaciones (Android 13 o más nuevo).
  Future<void> pedirPermisoNotis() async {
    try {
      await _iniciarNotis();
      await notis
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {}
  }

  /// Programa (o quita) el aviso diario. Devuelve false si el teléfono no dio permiso.
  Future<bool> aplicarRecordatorio() async {
    try {
      await _prepararNotis();
      await notis.cancel(id: 1);
      if (!recordatorio) return true;
      final android = notis.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final ok = await android?.requestNotificationsPermission() ?? true;
      if (!ok) return false;
      final ahora = tz.TZDateTime.now(tz.local);
      var cuando = tz.TZDateTime(tz.local, ahora.year, ahora.month, ahora.day,
          horaRecordatorio.hour, horaRecordatorio.minute);
      if (!cuando.isAfter(ahora)) cuando = cuando.add(const Duration(days: 1));
      await notis.zonedSchedule(
        id: 1,
        title: 'Mi Rosario',
        body: 'Es la hora de rezar el Rosario. Recemos juntos.',
        scheduledDate: cuando,
        notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
                'recordatorio', 'Recordatorio diario',
                channelDescription: 'Aviso diario para rezar el Rosario',
                importance: Importance.defaultImportance)),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Programa (o quita) los avisos de fiestas marianas, cada año a las 9.
  Future<bool> aplicarFiestas() async {
    try {
      await _prepararNotis();
      final fs = d?.fiestas ?? const [];
      for (var i = 0; i < 40; i++) {
        await notis.cancel(id: 100 + i);
      }
      if (!avisosFiestas) return true;
      final android = notis.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final ok = await android?.requestNotificationsPermission() ?? true;
      if (!ok) return false;
      final ahora = tz.TZDateTime.now(tz.local);
      for (var i = 0; i < fs.length && i < 40; i++) {
        final f = fs[i];
        var cuando =
            tz.TZDateTime(tz.local, ahora.year, f[0] as int, f[1] as int, 9, 0);
        if (!cuando.isAfter(ahora)) {
          cuando = tz.TZDateTime(
              tz.local, ahora.year + 1, f[0] as int, f[1] as int, 9, 0);
        }
        await notis.zonedSchedule(
          id: 100 + i,
          title: 'Mi Rosario',
          body: 'Hoy es la fiesta de ${f[2]}. Recemos juntos.',
          scheduledDate: cuando,
          notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails('fiestas', 'Fiestas marianas',
                  channelDescription:
                      'Aviso el día de cada fiesta de la Virgen',
                  importance: Importance.defaultImportance)),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dateAndTime,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------ registro
  Future<void> borrarRegistro() async {
    regTotal = 0;
    regMeses = {};
    regUltimo = '';
    final p = await SharedPreferences.getInstance();
    await p.remove('regTotal');
    await p.remove('regMeses');
    await p.remove('regUltimo');
  }

  static String fechaLarga(int mes, int dia) =>
      '$dia de ${mesesTexto[mes - 1]}';

  /// Marca hoy como día rezado (queda solo en este celular).
  Future<void> _anotarDia() async {
    final l = anotarDiaEn(diasRezados, diaIso(DateTime.now()));
    if (mounted) setState(() => diasRezados = l);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList('diasRezados', l);
    } catch (_) {}
  }

  String textoRegistro() {
    if (regTotal == 0) {
      return 'Cuando termines un rosario, va a quedar anotado acá. El registro queda solo en este celular.';
    }
    final t = DateTime.now();
    final mes = '${t.year}-${t.month.toString().padLeft(2, '0')}';
    final n = regMeses[mes] ?? 0;
    final u = regUltimo.split('-');
    final ult = u.length == 3
        ? ' El último, el ${fechaLarga(int.parse(u[1]), int.parse(u[2]))}.'
        : '';
    return 'Rezaste $regTotal ${regTotal == 1 ? 'rosario' : 'rosarios'} con la app, $n este mes.$ult';
  }

  // ------------------------------------------------ ficha de la pintura
  void _abrirFicha() {
    final x = d;
    if (x == null) return;
    final clave = '$serie-$misterio';
    final p = x.pintura(serie, misterio);
    final tipo = p.length > 6 && p[6] == 3
        ? 'Imagen generada con IA'
        : p.length > 6 && p[6] == 2
            ? 'Pintura colonial novohispana'
            : (p.length > 6 && p[6] == 1
                ? 'Pintura colonial andina'
                : 'Pintura');
    final autor =
        [p[1], p[2]].where((v) => v.toString().isNotEmpty).join(' · ');
    showModalBottomSheet(
      context: context,
      backgroundColor: cTarjeta,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tipo.toUpperCase(),
                    style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: _mc)),
                const SizedBox(height: 6),
                Text(p[0].toString(),
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: cTinta,
                        height: 1.25)),
                if (autor.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(autor,
                        style: TextStyle(fontSize: 15, color: cTinta)),
                  ),
                if (p[3].toString().isNotEmpty)
                  Text(p[3].toString(),
                      style: TextStyle(fontSize: 14, color: cSuave)),
                if ((x.nota[clave] ?? '').isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.only(left: 12),
                    decoration: BoxDecoration(
                        border: Border(left: BorderSide(color: _mc, width: 4))),
                    child: Text(x.nota[clave]!,
                        style: TextStyle(
                            fontSize: 15, height: 1.5, color: cTinta)),
                  ),
                if (p[5].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(p[5].toString(),
                        style: TextStyle(fontSize: 12, color: cSuave)),
                  ),
                const SizedBox(height: 10),
                if (p[4].toString().isNotEmpty)
                  SelectableText('Fuente: ${p[4]}',
                      style: TextStyle(fontSize: 12, color: cSuave)),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: _mc),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cerrar'),
                  ),
                ),
              ]),
        ),
      ),
    );
  }

  // ------------------------------------------------ voz del teléfono
  Future<void> _prepararVoz() async {
    try {
      await tts.awaitSpeakCompletion(true);
      for (final l in ['es-AR', 'es-US', 'es-419', 'es-ES']) {
        final ok = await tts.isLanguageAvailable(l);
        if (ok == true) {
          await tts.setLanguage(l);
          break;
        }
      }
      final lista = await tts.getVoices;
      final vs = <Map<String, String>>[];
      if (lista is List) {
        for (final v in lista) {
          final m = Map<String, dynamic>.from(v as Map);
          final loc = (m['locale'] ?? '').toString();
          if (loc.toLowerCase().startsWith('es')) {
            vs.add({'name': m['name'].toString(), 'locale': loc});
          }
        }
      }
      int puntaje(Map<String, String> v) {
        var s = 0;
        final l = v['locale']!.replaceAll('_', '-').toLowerCase();
        if (l == 'es-ar') s += 30;
        if (l == 'es-us' || l == 'es-419') s += 15;
        if (!v['name']!.contains('network'))
          s += 5; // las locales no dependen de internet
        return s;
      }

      vs.sort((a, b) => puntaje(b).compareTo(puntaje(a)));
      setState(() {
        voces = vs;
        if (vs.isNotEmpty) {
          vozGuia ??= vs.first['name'];
          vozGrupo ??= vs.length > 1 ? vs[1]['name'] : vs.first['name'];
        }
      });
    } catch (_) {
      // sin motor de voz: el rezo avanza igual con los tiempos de cada oración
    }
  }

  Map<String, String>? _voz(String? nombre) {
    if (nombre == null) return null;
    for (final v in voces) {
      if (v['name'] == nombre) return v;
    }
    return null;
  }

  Future<void> _hablar(String texto, Lado lado, {bool otraVoz = false}) async {
    final esGuia = lado == Lado.guia && !otraVoz;
    final v = _voz(esGuia ? vozGuia : vozGrupo);
    try {
      if (v != null)
        await tts.setVoice({'name': v['name']!, 'locale': v['locale']!});
      // si las dos partes usan la misma voz, se distinguen apenas con el tono
      final misma = vozGuia == vozGrupo;
      await tts.setPitch(misma ? (esGuia ? 1.0 : 0.88) : 1.0);
      await tts.setSpeechRate((esGuia ? 0.47 : 0.45) * factorVel);
      final r = await tts.speak(texto);
      if (r != 1) await Future.delayed(_tiempo(texto));
    } catch (_) {
      await Future.delayed(_tiempo(texto));
    }
  }

  Duration _tiempo(String t) =>
      Duration(milliseconds: math.max(2000, t.length * 60));

  // ------------------------------------------------ armado del rezo
  List<Paso> _pasos() {
    final x = d!;
    final p = <Paso>[];
    String lab(Lado l) => l == Lado.guia ? 'Guía' : 'Vos';
    // otraVoz: la parte de la guía la lee la voz contraria (jaculatorias)
    void par(List<String> o, int m, int b, bool iniciaGuia,
        {bool otraVoz = false}) {
      final a = iniciaGuia ? Lado.guia : Lado.grupo;
      final z = iniciaGuia ? Lado.grupo : Lado.guia;
      p.add(Paso(o[0], lab(a), a, m, b,
          otraVoz: otraVoz && a == Lado.guia,
          audio: otraVoz ? const ['jac-0'] : null));
      p.add(Paso(o[1], lab(z), z, m, b,
          otraVoz: otraVoz && z == Lado.guia,
          audio: otraVoz ? const ['jac-1'] : null));
    }

    final it = intencion.trim().replaceAll(RegExp(r'[.\s]+$'), '');
    if (it.isNotEmpty) {
      p.add(Paso('Ofrecemos este Rosario por $it.', lab(Lado.guia), Lado.guia,
          inicioYSalve ? 0 : desde, -1));
    }
    if (inicioYSalve) {
      par(x.cruz, 0, -1, true);
      par(x.pesame, 0, -1, true);
      if (credo) par(credoTexto, 0, -1, true);
      // comienzo tradicional (opcional); si no, se pasa directo al anuncio
      if (aperturaTradicional) {
        par(x.pn, 0, 0, true);
        for (var i = 1; i <= 3; i++) {
          if (virtudes) {
            p.add(Paso(virtudesTexto[i - 1], 'Intención', Lado.guia, 0, i));
          }
          par(x.ave, 0, i, true);
        }
        par(x.gl, 0, -1, true);
      }
    }
    for (var m = desde; m <= 5; m++) {
      final iniciaGuia = m % 2 == 1; // se alternan en cada misterio
      final it = x.misterio(serie, m);
      final tit = x.titulo(serie, m);
      p.add(Paso('$tit: ${it[0].toLowerCase()}${it.substring(1)}.', 'Anuncio',
          Lado.guia, m, -1));
      final fruto = x.fruto(serie, m);
      if (fruto != null) {
        p.add(Paso('Fruto del misterio: $fruto.', 'Fruto', Lado.guia, m, -1));
      }
      final l = x.lectura(serie, m);
      if (l != null) p.add(Paso(l[1], l[0], Lado.guia, m, -1));
      final r = conReflexion ? x.reflexion(serie, m, autor) : null;
      if (r != null) {
        final np = reflBreve ? 1 : r.texto.split('\n\n').length;
        p.add(Paso(reflBreve ? r.texto.split('\n\n').first : r.texto,
            'Reflexión · ${r.autor}', Lado.guia, m, -1,
            reflexion: true,
            bio: x.bio[autor] ?? '',
            audio: [for (var i = 0; i < np; i++) '$serie-$m-$autor-$i']));
      }
      par(x.pn, m, 0, iniciaGuia);
      for (var i = 1; i <= 10; i++) {
        par(x.ave, m, i, iniciaGuia);
      }
      // cuando empieza el que reza, la guía avisa que sigue el Gloria
      if (!iniciaGuia) p.add(Paso('Gloria', lab(Lado.guia), Lado.guia, m, 11));
      par(x.gl, m, 11, iniciaGuia);
      if (jaculatorias) {
        par(jaculatoriasTexto, m, 11, iniciaGuia, otraVoz: true);
      }
    }
    if (letanias) {
      for (final a in tresAve) {
        par(a, 6, -1, true);
      }
    }
    if (letanias) {
      par(bajoTuAmparo, 6, -1, true);
      for (final l in letaniasTexto) {
        par(l, 6, -1, true);
      }
      par(oremosTexto, 6, -1, true);
      for (final i in intencionesTexto) {
        p.add(Paso(i[0], lab(Lado.guia), Lado.guia, 6, -1));
        par(x.pn, 6, -1, true);
        par(x.ave, 6, -1, true);
        if (i[1] == 'pg') {
          par(x.gl, 6, -1, true);
        } else {
          for (final dd in descansoTexto) {
            par(dd, 6, -1, true);
          }
        }
      }
    }
    if (rosaMistica) {
      final q = 'Rosa Mística · ${lab(Lado.guia)}';
      p.add(Paso(rosaMisticaTexto[0], q, Lado.guia, 6, -1));
      par(x.ave, 6, -1, true);
      p.add(Paso(rosaMisticaTexto[1], q, Lado.guia, 6, -1));
      par(x.ave, 6, -1, true);
      p.add(Paso(rosaMisticaTexto[2], q, Lado.guia, 6, -1));
    }
    // siempre se termina con la Salve y «En el nombre del Padre…»
    par(x.salve, 6, -1, true);
    p.add(Paso(x.cruz[1], lab(Lado.guia), Lado.guia, 6, -1));
    return p;
  }

  void _mostrar(Paso p) {
    setState(() {
      actual = p;
      if (p.misterio >= 1 && p.misterio <= 5) {
        for (var k = desde; k < p.misterio; k++) {
          decenasHechas.add(k);
        }
        misterio = p.misterio;
      }
      if (p.misterio == 6) {
        for (var k = desde; k <= 5; k++) {
          decenasHechas.add(k);
        }
      }
      cuentaActual = p.cuenta;
    });
    _notiRezo();
  }

  ({int m, int c})? saltoA;
  List<Paso> _saltar(List<Paso> p) {
    final s = saltoA;
    saltoA = null;
    if (s == null) return p;
    // desde el Padrenuestro se empieza por el anuncio del misterio
    final k =
        p.indexWhere((x) => x.misterio == s.m && (s.c == 0 || x.cuenta >= s.c));
    return k > 0 ? p.sublist(k) : p;
  }

  Future<void> _desdeCuenta(int c) async {
    final m = misterio.clamp(1, 5);
    if (rezando) await _detener();
    setState(() {
      desde = m;
      misterio = m;
    });
    saltoA = (m: m, c: c);
    await _empezar();
  }

  // mantiene la pantalla encendida mientras se reza, para que no se corte
  // salvo que en Ajustes se elija que se pueda apagar
  void _pantalla(bool encendida) {
    ((encendida && !pantallaApagable)
            ? WakelockPlus.enable()
            : WakelockPlus.disable())
        .catchError((_) {});
  }


  Future<void> _empezar() async {
    _pantalla(true);
    if (modo == Modo.silencio) {
      if (!rezando) {
        setState(() {
          rezando = true;
          cola = _saltar(_pasos());
          pos = 0;
          decenasHechas.clear();
        });
      }
      _avanzar();
      return;
    }
    final id = ++corrida;
    setState(() {
      rezando = true;
      decenasHechas.clear();
    });
    final p = _saltar(_pasos());
    for (final paso in p) {
      await _sigue();
      if (id != corrida) return;
      _mostrar(paso);
      const silencio = false;
      if (silencio) {
        await Future.delayed(
            Duration(milliseconds: math.max(2500, paso.texto.length * 55)));
      } else if (modo != Modo.silencio &&
          _claves(paso) != null &&
          await _tocar(_genDe(paso), _claves(paso)!, id)) {
        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        // si se pausa mientras habla la voz del teléfono, repite esa oración
        int n;
        do {
          await _sigue();
          if (id != corrida) return;
          n = nPausas;
          await _hablar(paso.texto, paso.lado, otraVoz: paso.otraVoz);
        } while (n != nPausas && id == corrida);
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
    if (id == corrida) _fin();
  }

  void _avanzar() {
    if (pos >= cola.length) {
      _fin();
      return;
    }
    _mostrar(cola[pos++]);
  }

  void _fin() {
    _soltarPausa();
    _pantalla(false);
    _anotarDia();
    setState(() {
      rezando = false;
      actual = Paso(
          'Rezaste los cinco misterios ${d!.nombreSerie(serie).toLowerCase()}.',
          'Fin del rosario',
          Lado.guia,
          6,
          -1);
      for (var k = desde; k <= 5; k++) {
        decenasHechas.add(k);
      }
      cuentaActual = -2;
    });
    _quitarNotiRezo();
  }

  // reproduce los audios grabados con la voz contraria a la guía;
  // devuelve false si no pudo, y entonces habla la voz del teléfono
  String _genDe(Paso p) {
    if (p.reflexion) return 'm';
    final esGuia = p.lado == Lado.guia && !p.otraVoz;
    return esGuia == guiaHombre ? 'h' : 'm';
  }

  // todo se escucha con Julia y Carlfm; la reflexión, siempre Julia
  List<String>? _claves(Paso p) => clavesDeAudio(p);

  // toca un audio y espera a que termine; si se traba, corta la espera
  Future<bool> _tocarUno(String ruta) async {
    final id = corrida;
    await _sigue();
    if (id != corrida) return true;
    final fin = Completer<void>();
    final sub = reproductor.onPlayerComplete.listen((_) {
      if (!fin.isCompleted) fin.complete();
    });
    try {
      await reproductor
          .play(AssetSource(ruta))
          .timeout(const Duration(seconds: 8));
      await reproductor.setPlaybackRate(factorVel);
      final dur = await reproductor.getDuration();
      final ms = ((dur?.inMilliseconds ?? 40000) / factorVel).round() + 5000;
      // si se pausó mientras cargaba
      if (pausado && id == corrida) await reproductor.pause();
      // el tiempo en pausa no cuenta para el límite de espera
      const tramo = Duration(milliseconds: 250);
      var resto = ms;
      while (!fin.isCompleted) {
        await Future.any([fin.future, Future.delayed(tramo)]);
        if (id != corrida) return true;
        if (!pausado) resto -= tramo.inMilliseconds;
        if (resto <= 0) throw TimeoutException('audio');
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      await sub.cancel();
    }
  }

  Future<bool> _tocar(String gen, List<String> claves, int id) async {
    for (final c in claves) {
      if (id != corrida) return true;
      final ruta = 'voz/$gen/$c.mp3';
      if (await _tocarUno(ruta)) continue;
      if (id != corrida) return true;
      // segundo intento con un reproductor nuevo
      try {
        await _reproductor?.dispose();
      } catch (_) {}
      _reproductor = null;
      if (await _tocarUno(ruta)) continue;
      if (id != corrida) return true;
      // si falta otra toma del Avemaría, suena la primera
      final base = c.replaceFirst(RegExp(r'-[23]$'), '');
      if (base != c &&
          turnoAvemaria.contains(base) &&
          await _tocarUno('voz/$gen/$base.mp3')) {
        continue;
      }
      return id != corrida;
    }
    return true;
  }

  Future<void> _detener() async {
    corrida++;
    _soltarPausa();
    _pantalla(false);
    try {
      await tts.stop();
      await _reproductor?.stop();
    } catch (_) {}
    setState(() {
      rezando = false;
      actual = null;
      decenasHechas.clear();
      cuentaActual = -2;
      misterio = desde;
    });
    _quitarNotiRezo();
  }

  @override
  void dispose() {
    _quitarNotiRezo();
    if (_activo == this) _activo = null;
    tts.stop();
    _reproductor?.dispose();
    super.dispose();
  }

  // ------------------------------------------------ interfaz
  @override
  Widget build(BuildContext context) {
    final x = d;
    if (x == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: cBoton)));
    }
    final hoy = DateTime.now().weekday;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _encabezado(x, hoy),
          _origen(),
          _fiestaHoy(x),
          Divider(height: 1, thickness: 1, color: cFondo2),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              // todo en una pantalla, sin scroll: la pintura toma el espacio que sobra
              child: LayoutBuilder(builder: (ctx, cons) {
                final altoRecuadro =
                    (cons.maxHeight * 0.28).clamp(76.0, 150.0).toDouble();
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _selectorSerie(x),
                      const SizedBox(height: 8),
                      _banner(x),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              border: Border.all(color: cFondo2),
                              borderRadius: BorderRadius.circular(8),
                              color: cTarjeta),
                          child: Center(
                              child: Semantics(
                            button: true,
                            label: 'Ver la ficha de la pintura',
                            child: GestureDetector(
                              onTap: _abrirFicha,
                              child: Cuadro(clave: '$serie-$misterio'),
                            ),
                          )),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        _decenas(),
                        const SizedBox(width: 6),
                        Expanded(child: _cuentas())
                      ]),
                      const SizedBox(height: 8),
                      SizedBox(height: altoRecuadro, child: _recuadro()),
                      const SizedBox(height: 10),
                      _botones(),
                    ]);
              }),
            ),
          ),
        ]),
      ),
    );
  }

  static const textoOrigen =
      'El Rosario de la Virgen María es una oración querida por los santos y recomendada por la Iglesia. Se difundió en Occidente durante el segundo milenio como una forma popular de la Liturgia de las Horas.';

  static const historiaRosario =
      'El Rosario de la Virgen María es una oración querida por los santos y recomendada por la Iglesia. Se difundió en Occidente durante el segundo milenio como una forma popular de la Liturgia de las Horas.\n\nEn el siglo X la liturgia era en latín, y en los monasterios los monjes recitaban o cantaban en el coro los 150 salmos de David. Los hermanos legos, que en general no sabían leer, y los laicos devotos rezaban en su lugar 150 Padrenuestros, y los contaban con una cuerda con nudos.\n\nA comienzos del siglo XII se hizo popular la primera parte del Avemaría, formada por el saludo del ángel y la bendición de Isabel. Los 150 Padrenuestros dejaron su lugar a 150 Avemarías, y ese conjunto se llamó Salterio de María.\n\nEn la segunda mitad del siglo XIV, el cartujo Enrique de Kalkar (1328-1408), de Colonia, dividió las 150 Avemarías en 15 decenas, cada una precedida por un Padrenuestro. Hacia 1410 otro cartujo, Domingo de Prusia (1384-1460), de Tréveris, propuso una versión de 50 Avemarías, cada una con un breve pensamiento bíblico después del nombre de Jesús.\n\nMás tarde el dominico Alano de Rupe (1428-1475) reunió estos aportes: fijó quince misterios, uno por decena, y fundó cofradías para difundir la oración. En esa época empezó a llamarse Rosario de la bienaventurada Virgen María.\n\nA fines del siglo XV se fue formando la segunda parte del Avemaría, el «Santa María, Madre de Dios», que terminó unida al saludo del ángel en una sola oración. Con la reforma litúrgica de 1568 el Avemaría se extendió a toda la Iglesia, al pedirse que antes de cada hora del Breviario se rezaran en silencio un Padrenuestro y un Avemaría.\n\nEn 1569 san Pío V describió la forma del Rosario en la bula Consueverunt Romani Pontifices: el saludo del ángel repetido 150 veces, tantas como los salmos de David, con el Padrenuestro entre cada decena y la meditación de la vida de Jesucristo. Desde entonces se rezó de manera uniforme y se difundió por todas partes.\n\nEn 1572 el mismo Papa instituyó la fiesta de Nuestra Señora de las Victorias, el primer domingo de octubre, en recuerdo de la victoria de Lepanto (7 de octubre de 1571), que se atribuyó al rezo del Rosario. Gregorio XIII la llamó fiesta de Nuestra Señora del Rosario; con el tiempo pasó al 7 de octubre, y todo ese mes quedó dedicado al Rosario.\n\nEn Lourdes (1858) y en Fátima (1917) la Virgen rezó el Rosario con los videntes, y la devoción tomó nuevo impulso. En 2002 la carta apostólica Rosarium Virginis Mariae sumó los cinco misterios luminosos, dedicados a la vida pública de Jesús, desde su bautismo hasta la institución de la Eucaristía. Fue el cambio más importante desde el siglo XVI.\n\nAunque es una oración mariana, su centro es Cristo: en los misterios gozosos, luminosos, dolorosos y gloriosos resume el Evangelio, y en cada uno repite diez veces el Avemaría. Se puede rezar en familia, en grupo o a solas, con un ritmo tranquilo para meditar la vida del Señor a través del corazón de María y llevar a la oración las penas y las alegrías de cada día.\n\nMuchos papas lo rezaron y lo recomendaron. Desde el Concilio Vaticano II se destacan san Juan XXIII, san Pablo VI, san Juan Pablo II, Benedicto XVI y Francisco.';

  Widget _fiestaHoy(Datos x) {
    final f = x.fiestaDe(DateTime.now());
    if (f == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: modoNoche ? const Color(0xFF3B3220) : const Color(0xFFFEF7E0),
          borderRadius: BorderRadius.circular(8)),
      child: Text('Hoy es la fiesta de $f.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: modoNoche
                  ? const Color(0xFFFDD663)
                  : const Color(0xFF7A4F01))),
    );
  }

  void _abrirHistoria() {
    showModalBottomSheet(
      context: context,
      backgroundColor: cTarjeta,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (c, sc) => ListView(
          controller: sc,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text('Historia del Rosario',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w500, color: cTinta)),
            const SizedBox(height: 12),
            for (final par in historiaRosario.split('\n\n'))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(par,
                    style:
                        TextStyle(fontSize: 15, height: 1.55, color: cTinta)),
              ),
            Text(
                'Basado en «Historia del Rosario», del P. César Ruiz, misionero comboniano, publicado en catecismo.blog.',
                style: TextStyle(fontSize: 12, color: cSuave)),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _mc),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cerrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _origen() {
    return InkWell(
      onTap: _abrirHistoria,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: 'Leer la historia del Rosario',
                  style: TextStyle(
                      color: _mc,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.underline)),
              const TextSpan(text: '  ·  $textoOrigen'),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, height: 1.4, color: cSuave)),
      ),
    );
  }

  Widget _encabezado(Datos x, int hoy) {
    final diaHoy = x.dia[hoy % 7]; // DIA empieza en domingo
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
      child: Row(children: [
        ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset('assets/logo.png', width: 40, height: 40)),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Mi Rosario',
                style: TextStyle(fontSize: 22, color: cSuave, height: 1.1)),
            Text('Recemos juntos',
                style: TextStyle(fontSize: 13, color: cSuave, height: 1.3)),
          ]),
        ),
        Text(
            'Hoy $diaHoy\n${x.nombreSerie(Datos.serieDelDia(hoy)).toLowerCase()}',
            textAlign: TextAlign.right,
            style: TextStyle(
                fontSize: 12,
                color: cSuave,
                height: 1.25,
                fontWeight: FontWeight.w500)),
        IconButton(
          tooltip: 'Ajustes',
          icon: Icon(Icons.tune, color: cSuave),
          onPressed: _abrirAjustes,
        ),
      ]),
    );
  }

  Widget _banner(Datos x) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration:
          BoxDecoration(color: _mc, borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(x.titulo(serie, misterio),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 21,
                color: Colors.white,
                height: 1.15)),
        const SizedBox(height: 3),
        Text('${x.misterio(serie, misterio)} · ${x.diasSerie(serie)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: Color(0xEBFFFFFF))),
        if (x.cita(serie, misterio).isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(x.cita(serie, misterio),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: Color(0xD9FFFFFF))),
        ],
      ]),
    );
  }

  Widget _selectorSerie(Datos x) {
    final hoy = Datos.serieDelDia(DateTime.now().weekday);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
          color: cTarjeta,
          border: Border.all(color: cFondo2),
          borderRadius: BorderRadius.circular(4)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: serie,
          isExpanded: true,
          isDense: true,
          style: TextStyle(fontSize: 15, color: cTinta),
          items: [
            for (final s in Datos.series)
              DropdownMenuItem(
                  value: s,
                  child: Text(
                      '${x.nombreSerie(s)} · ${x.diasSerie(s)}${s == hoy ? ' (hoy)' : ''}')),
          ],
          onChanged: (v) {
            if (v == null) return;
            _detener();
            setState(() {
              serie = v;
              misterio = desde;
            });
          },
        ),
      ),
    );
  }

  Widget _turno() {
    const g = 'la guía';
    const o = 'vos con la segunda voz';
    final ini = misterio % 2 == 1 ? g : o;
    final resp = misterio % 2 == 1 ? o : g;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: Color.lerp(cFondo, _mc, modoNoche ? 0.22 : 0.12)!,
          borderRadius: BorderRadius.circular(8)),
      child: Text.rich(TextSpan(
          style: TextStyle(
              fontSize: 14,
              color: (modoNoche
                  ? Color.lerp(_mc, Colors.white, 0.65)!
                  : Color.lerp(_mc, Colors.black, 0.25)!)),
          children: [
            TextSpan(text: 'En el $misterio° misterio inicia '),
            TextSpan(
                text: ini,
                style: TextStyle(
                    color: (modoNoche
                        ? Color.lerp(_mc, Colors.white, 0.65)!
                        : Color.lerp(_mc, Colors.black, 0.25)!),
                    fontWeight: FontWeight.w700)),
            const TextSpan(text: ' y responde '),
            TextSpan(
                text: resp,
                style: TextStyle(
                    color: (modoNoche
                        ? Color.lerp(_mc, Colors.white, 0.65)!
                        : Color.lerp(_mc, Colors.black, 0.25)!),
                    fontWeight: FontWeight.w700)),
            const TextSpan(text: '.'),
          ])),
    );
  }

  static const coloresSerie = {
    'goz': Color(0xFF1967D2),
    'lum': Color(0xFFE37400),
    'dol': Color(0xFF8430CE),
    'glo': Color(0xFFC5221F),
  };

  Widget _decenas() {
    return Row(children: [
      for (var i = 1; i <= 5; i++) _numeroMisterio(i, _mc),
    ]);
  }

  Widget _numeroMisterio(int i, Color c) {
    final sel = i == misterio;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Semantics(
        button: true,
        label: 'Rezar desde el misterio $i',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () async {
            if (rezando) await _detener();
            setState(() {
              desde = i;
              misterio = i;
            });
          },
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sel ? c : c.withValues(alpha: 0.55),
              border: sel ? Border.all(width: 2, color: Colors.white) : null,
              boxShadow: sel ? [BoxShadow(color: c, spreadRadius: 2)] : null,
            ),
            child: Text('$i',
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _cuentas() {
    final enMisterio =
        actual != null && actual!.misterio >= 1 && actual!.misterio <= 5;
    final c = enMisterio ? cuentaActual : -2;
    Widget cuenta(int i, double t) {
      var col = cFondo2;
      if (c >= 0 && i < c) col = Color.lerp(cFondo, _mc, 0.45)!;
      if (i == c) col = _mc;
      final tam = i == c ? t * 1.22 : t;
      final nombre = i == 0
          ? 'el Padrenuestro'
          : i == 11
              ? 'el Gloria'
              : 'el $i° Avemaría';
      return Semantics(
          button: true,
          label: 'Rezar desde $nombre',
          child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _desdeCuenta(i),
              child: Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Container(
                  width: tam,
                  height: tam,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.4),
                        radius: 0.9,
                        colors: [Color.lerp(col, Colors.white, .45)!, col]),
                  ),
                ),
              )));
    }

    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
      Padding(
          padding: EdgeInsets.only(right: 2),
          child: Icon(Icons.add, size: 16, color: cSuave)),
      cuenta(0, 14),
      for (var i = 1; i <= 10; i++) cuenta(i, 10),
      cuenta(11, 14),
    ]);
  }

  static const cDorado = Color(0xFFB5893C);

  /// Tarjeta «Mis días de rezo»: el mes en curso con los días rezados.
  /// Ocupa el lugar del texto mientras no se reza.
  Widget _diasRezo({String? fin}) {
    final hoy = DateTime.now();
    final dias = diasRezados.toSet();
    final off = (DateTime(hoy.year, hoy.month, 1).weekday + 6) % 7;
    final n = DateTime(hoy.year, hoy.month + 1, 0).day;
    final filas = 1 + ((off + n) / 7).ceil();
    final linea = textoDiasRezo(dias, hoy);
    return Semantics(
      container: true,
      label: 'Mis días de rezo. $linea',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          color: cTarjeta,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: cFondo2),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fin == null ? 'Mis días de rezo' : 'Fin del rosario',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: cTinta)),
                    const SizedBox(height: 4),
                    if (fin != null)
                      Text(fin,
                          style: TextStyle(
                              fontSize: 14 * escala,
                              height: 1.4,
                              color: cTinta)),
                    Text(linea,
                        style: TextStyle(
                            fontSize: 13 * escala,
                            height: 1.4,
                            color: cSuave)),
                  ]),
            ),
          ),
          const SizedBox(width: 10),
          ExcludeSemantics(
            child: LayoutBuilder(builder: (ctx, cons) {
              const sep = 2.0;
              final lado =
                  (cons.maxHeight / filas - sep).clamp(3.0, 22.0).toDouble();
              final conNumero = lado >= 12;
              final vacio =
                  modoNoche ? const Color(0xFF2A2622) : const Color(0xFFF1ECE4);
              Widget celda(Widget? hijo, {Color? color, bool marco = false}) =>
                  Container(
                    width: lado,
                    height: lado,
                    margin: const EdgeInsets.all(sep / 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                      border: marco
                          ? Border.all(color: cDorado, width: 1.5)
                          : null,
                    ),
                    child: hijo,
                  );
              final celdas = <Widget>[
                for (final c in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                  celda(conNumero
                      ? Text(c,
                          style: TextStyle(
                              fontSize: lado * 0.5,
                              height: 1,
                              fontWeight: FontWeight.w500,
                              color: cSuave))
                      : null),
                for (var i = 0; i < off; i++) celda(null),
                for (var i = 1; i <= n; i++)
                  Builder(builder: (_) {
                    final si = dias.contains(
                        diaIso(DateTime(hoy.year, hoy.month, i)));
                    return celda(
                        conNumero
                            ? Text('$i',
                                style: TextStyle(
                                    fontSize: lado * 0.5,
                                    height: 1,
                                    fontWeight: FontWeight.w500,
                                    color: si ? Colors.white : cTinta))
                            : null,
                        color: si ? cDorado : vacio,
                        marco: i == hoy.day);
                  }),
              ];
              return SizedBox(
                width: 7 * (lado + sep) + 0.5,
                child: Wrap(children: celdas),
              );
            }),
          ),
        ]),
      ),
    );
  }

  Widget _recuadro() {
    final p = actual;
    final fin = !rezando && p?.quien == 'Fin del rosario';
    if (!rezando && (p == null || fin)) {
      return _diasRezo(fin: fin ? p!.texto : null);
    }
    final tuyo =
        p != null && p.lado == Lado.grupo && modo != Modo.escuchar && rezando;
    return GestureDetector(
      onTap: () {
        if (modo == Modo.silencio && rezando) _avanzar();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: tuyo
              ? (modoNoche ? const Color(0xFF1E3527) : const Color(0xFFE6F4EA))
              : cTarjeta,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: tuyo ? const Color(0xFF1E8E3E) : cFondo2,
              width: tuyo ? 2 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
                radius: 14,
                backgroundColor: tuyo ? const Color(0xFF1E8E3E) : _mc,
                child: const Icon(Icons.person, size: 18, color: Colors.white)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  '${p?.quien ?? 'Listo para comenzar'}${pausado ? ' · en pausa' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: cTinta)),
            ),
          ]),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p != null && p.bio.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(p.bio,
                            style: TextStyle(
                                fontSize: 13, height: 1.4, color: cSuave)),
                      ),
                    Text(
                        p?.texto ??
                            'Elegí cómo rezar en Ajustes y tocá “Recemos juntos”.',
                        style: TextStyle(
                            fontSize: 16 * escala,
                            height: 1.5,
                            color: cTinta)),
                  ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _botones() {
    String etiqueta;
    if (modo == Modo.silencio) {
      etiqueta = !rezando
          ? 'Recemos juntos'
          : (pos >= cola.length ? 'Terminar' : 'Siguiente');
    } else {
      etiqueta = !rezando
          ? 'Recemos juntos'
          : (pausado ? 'Continuar' : 'Pausar');
    }
    return Row(children: [
      Expanded(
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: _mc,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4)),
              textStyle:
                  const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
          onPressed: (rezando && modo != Modo.silencio)
              ? (pausado ? _continuar : _pausar)
              : _empezar,
          child: Text(etiqueta),
        ),
      ),
      const SizedBox(width: 10),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
            foregroundColor: _mc,
            minimumSize: const Size(110, 48),
            side: BorderSide(color: cFondo2, width: 1),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
        onPressed: _detener,
        child: const Text('Detener'),
      ),
    ]);
  }

  Future<void> _abrirAjustes() async {
    await _detener();
    if (!mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => Ajustes(estado: this)));
    await _guardar();
    setState(() => misterio = desde);
  }

  void refrescar(VoidCallback f) {
    setState(f);
    _guardar();
  }

  Future<void> probarVoz(String? nombre) async {
    try {
      await tts.stop();
      final v = _voz(nombre);
      if (v != null)
        await tts.setVoice({'name': v['name']!, 'locale': v['locale']!});
      await tts.setPitch(1.0);
      await tts.speak(
          'Dios te salve, María, llena eres de gracia, el Señor es contigo.');
    } catch (_) {}
  }
}

// ---------------------------------------------------------------- ajustes
class Ajustes extends StatefulWidget {
  final _InicioState estado;
  const Ajustes({super.key, required this.estado});
  @override
  State<Ajustes> createState() => _AjustesState();
}

class _AjustesState extends State<Ajustes> {
  _InicioState get e => widget.estado;

  // lo que cambia el contenido del rezo lo detiene, para que al empezar de nuevo se use lo elegido
  Future<void> _cambiarRezo(VoidCallback f) async {
    if (e.rezando) await e._detener();
    if (mounted) _cambiar(f);
  }

  void _cambiar(VoidCallback f) {
    e.refrescar(f);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final x = e.d!;
    final mc = e._mc;
    final h3 = TextStyle(
        fontSize: 12,
        letterSpacing: 2.2,
        fontWeight: FontWeight.w700,
        color: mc);
    final base = Theme.of(context);
    return Theme(
        data: base.copyWith(
          colorScheme: base.colorScheme.copyWith(
              primary: mc,
              secondaryContainer:
                  Color.lerp(cFondo, mc, modoNoche ? 0.3 : 0.14),
              onSecondaryContainer: modoNoche
                  ? Colors.white
                  : Color.lerp(mc, Colors.black, 0.25)),
          segmentedButtonTheme: SegmentedButtonThemeData(
              style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith((s) =>
                s.contains(WidgetState.selected)
                    ? Color.lerp(cFondo, mc, modoNoche ? 0.3 : 0.14)
                    : null),
            foregroundColor: WidgetStateProperty.resolveWith((s) =>
                s.contains(WidgetState.selected)
                    ? (modoNoche
                        ? Colors.white
                        : Color.lerp(mc, Colors.black, 0.25))
                    : null),
          )),
          checkboxTheme: CheckboxThemeData(
              fillColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected) ? mc : null)),
          switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected) ? mc : null)),
        ),
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: cFondo,
            foregroundColor: cTinta,
            title: const Text('Ajustes del rezo',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          body: ListView(padding: const EdgeInsets.all(18), children: [
            Text('CÓMO REZAR', style: h3),
            const SizedBox(height: 8),
            SegmentedButton<Modo>(
              segments: const [
                ButtonSegment(
                    value: Modo.rezar, label: Text('Rezo con la app')),
                ButtonSegment(value: Modo.silencio, label: Text('Sin audio')),
              ],
              selected: {e.modo},
              onSelectionChanged: (s) => _cambiar(() => e.modo = s.first),
            ),
            const SizedBox(height: 6),
            Text(
              {
                Modo.rezar:
                    'La app reza a dos voces y vos rezás junto con la segunda voz. En cada misterio se turnan quién empieza.',
                Modo.escuchar: '',
                Modo.silencio:
                    'Rezo personal sin sonido: tocá “Siguiente” o el texto para avanzar.',
              }[e.modo]!,
              style: TextStyle(color: cSuave),
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Guía hombre')),
                ButtonSegment(value: false, label: Text('Guía mujer')),
              ],
              selected: {e.guiaHombre},
              onSelectionChanged: (s) => _cambiar(() => e.guiaHombre = s.first),
            ),
            const SizedBox(height: 12),
            if (e.voces.isEmpty)
              Text(
                  'El teléfono no tiene voces en castellano instaladas. Instalá el idioma español en Ajustes > Salida de texto a voz. Mientras tanto el rezo avanza con el texto.',
                  style: TextStyle(color: cSuave))
            else ...[
              _vozFila('Voz de la guía', e.vozGuia,
                  (v) => _cambiar(() => e.vozGuia = v)),
              const SizedBox(height: 8),
              _vozFila('Voz del grupo', e.vozGrupo,
                  (v) => _cambiar(() => e.vozGrupo = v)),
              const SizedBox(height: 6),
              Text(
                  'Voces del teléfono, provisorias. En la app final las oraciones van grabadas por personas reales.',
                  style: TextStyle(color: cSuave, fontSize: 13)),
            ],
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Con reflexiones')),
                ButtonSegment(value: false, label: Text('Sin reflexiones')),
              ],
              selected: {e.conReflexion},
              onSelectionChanged: (s) =>
                  _cambiarRezo(() => e.conReflexion = s.first),
            ),
            if (e.conReflexion) ...[
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: x.autores.contains(e.autor) ? e.autor : x.autores.first,
                isExpanded: true,
                items: [
                  for (final a in x.autores)
                    DropdownMenuItem(value: a, child: Text(x.aut[a]!))
                ],
                onChanged: (v) => _cambiarRezo(() => e.autor = v ?? 'jp2'),
              ),
              Text(x.bio[e.autor] ?? '',
                  style: TextStyle(color: cSuave, fontSize: 13)),
              const SizedBox(height: 6),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                      value: false, label: Text('Reflexión completa')),
                  ButtonSegment(value: true, label: Text('Breve')),
                ],
                selected: {e.reflBreve},
                onSelectionChanged: (s) =>
                    _cambiarRezo(() => e.reflBreve = s.first),
              ),
              Text(
                  x.inspirados.contains(e.autor)
                      ? 'Reflexiones escritas para Mi Rosario, inspiradas en este autor. No son citas.'
                      : 'Suena solo la reflexión del autor elegido.',
                  style: TextStyle(color: cSuave, fontSize: 13)),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              icon: Icon(e.rezoCompleto ? Icons.undo : Icons.done_all),
              label: Text(e.rezoCompleto
                  ? 'Volver al rezo breve'
                  : 'Activar el rezo completo'),
              onPressed: () =>
                  _cambiarRezo(() => e.ponerCompleto(!e.rezoCompleto)),
            ),
            Text(
                'Con un toque activa el comienzo tradicional, el Credo, las intenciones, las jaculatorias y las letanías.',
                style: TextStyle(color: cSuave, fontSize: 13)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Comienzo breve')),
                ButtonSegment(value: true, label: Text('Tradicional')),
              ],
              selected: {e.aperturaTradicional},
              onSelectionChanged: (s) => _cambiarRezo(() {
                e.aperturaTradicional = s.first;
                // necesita las oraciones de inicio, así que las activa
                if (s.first) e.inicioYSalve = true;
                if (!s.first) e.virtudes = false;
              }),
            ),
            Text(
                'El tradicional suma, después del Pésame, un Padrenuestro, tres Avemarías y un Gloria.',
                style: TextStyle(color: cSuave, fontSize: 13)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Con Credo')),
                ButtonSegment(value: false, label: Text('Sin Credo')),
              ],
              selected: {e.credo},
              onSelectionChanged: (s) => _cambiarRezo(() {
                e.credo = s.first;
                if (s.first) e.inicioYSalve = true;
              }),
            ),
            Text(
                'Se reza después del Pésame.',
                style: TextStyle(color: cSuave, fontSize: 13)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Con intenciones')),
                ButtonSegment(value: false, label: Text('Sin intenciones')),
              ],
              selected: {e.virtudes},
              onSelectionChanged: (s) => _cambiarRezo(() {
                e.virtudes = s.first;
                if (s.first) e.inicioYSalve = e.aperturaTradicional = true;
              }),
            ),
            Text(
                'La guía pide la fe, la esperanza y la caridad antes de cada una de las tres Avemarías del comienzo tradicional.',
                style: TextStyle(color: cSuave, fontSize: 13)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Con jaculatorias')),
                ButtonSegment(value: false, label: Text('Sin jaculatorias')),
              ],
              selected: {e.jaculatorias},
              onSelectionChanged: (s) =>
                  _cambiarRezo(() => e.jaculatorias = s.first),
            ),
            Text(
                'Después de cada Gloria: «Oh Jesús mío…» y «María, Madre de gracia…».',
                style: TextStyle(color: cSuave, fontSize: 13)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Con letanías')),
                ButtonSegment(value: false, label: Text('Sin letanías')),
              ],
              selected: {e.letanias},
              onSelectionChanged: (s) => _cambiar(() => e.letanias = s.first),
            ),
            Text(
                'Tres Avemarías, Bajo tu amparo, letanías, oración final e intenciones.',
                style: TextStyle(color: cSuave, fontSize: 13)),
            const SizedBox(height: 14),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Letra normal')),
                ButtonSegment(value: 1, label: Text('Grande')),
                ButtonSegment(value: 2, label: Text('Muy grande')),
              ],
              selected: {e.letra},
              onSelectionChanged: (s) => _cambiar(() => e.letra = s.first),
            ),
            const SizedBox(height: 14),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Voz lenta')),
                ButtonSegment(value: 1, label: Text('Normal')),
                ButtonSegment(value: 2, label: Text('Rápida')),
              ],
              selected: {e.velocidad},
              onSelectionChanged: (s) => _cambiar(() => e.velocidad = s.first),
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Modo claro')),
                ButtonSegment(value: true, label: Text('Modo nocturno')),
              ],
              selected: {modoNoche},
              onSelectionChanged: (s) =>
                  _cambiar(() => nocheVN.value = s.first),
            ),
            const SizedBox(height: 14),
            Text('Pantalla mientras rezo',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w500, color: cTinta)),
            const SizedBox(height: 6),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Encendida')),
                ButtonSegment(value: true, label: Text('Se puede apagar')),
              ],
              selected: {e.pantallaApagable},
              onSelectionChanged: (s) {
                _cambiar(() => e.pantallaApagable = s.first);
                if (s.first) e.pedirPermisoNotis();
              },
            ),
            Text(
                e.pantallaApagable
                    ? 'Podés bloquear el celular: el rezo sigue sonando y en la pantalla bloqueada aparecen los botones para pausar o detener.'
                    : 'La pantalla queda encendida mientras rezás con la app.',
                style: TextStyle(color: cSuave, fontSize: 13)),
            const SizedBox(height: 14),
            TextFormField(
              initialValue: e.intencion,
              maxLength: 160,
              maxLines: 2,
              minLines: 1,
              decoration: const InputDecoration(
                labelText: 'Intención personal',
                hintText: 'Por ejemplo: por la salud de mi mamá',
                helperText: 'La guía la dice al empezar el Rosario.',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => e.refrescar(() => e.intencion = v),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: mc,
              title: const Text('Recordatorio diario'),
              subtitle: Text(e.recordatorio
                  ? 'Todos los días a las ${e.horaRecordatorio.format(context)}'
                  : 'Un aviso en el celular para rezar'),
              value: e.recordatorio,
              onChanged: (v) async {
                _cambiar(() => e.recordatorio = v);
                final ok = await e.aplicarRecordatorio();
                if (!ok && mounted) {
                  _cambiar(() => e.recordatorio = false);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(
                          'Para el recordatorio, permití las notificaciones de Mi Rosario en el celular.')));
                }
              },
            ),
            if (e.recordatorio)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule),
                  label: Text(
                      'Cambiar hora: ${e.horaRecordatorio.format(context)}'),
                  onPressed: () async {
                    final h = await showTimePicker(
                        context: context, initialTime: e.horaRecordatorio);
                    if (h == null) return;
                    _cambiar(() => e.horaRecordatorio = h);
                    await e.aplicarRecordatorio();
                  },
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: mc,
              title: const Text('Avisos de fiestas marianas'),
              subtitle: Text(() {
                final pf = x.proximaFiesta(DateTime.now());
                return pf == null
                    ? 'Un aviso el día de cada fiesta de la Virgen'
                    : 'Próxima: ${_InicioState.fechaLarga(pf[0] as int, pf[1] as int)}, ${pf[2]}';
              }()),
              value: e.avisosFiestas,
              onChanged: (v) async {
                _cambiar(() => e.avisosFiestas = v);
                final ok = await e.aplicarFiestas();
                if (!ok && mounted) {
                  _cambiar(() => e.avisosFiestas = false);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(
                          'Para los avisos, permití las notificaciones de Mi Rosario en el celular.')));
                }
              },
            ),
            const SizedBox(height: 18),
            Text('ORACIÓN A MARÍA ROSA MÍSTICA', style: h3),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: mc,
              title: const Text('Rezarla al final del Rosario'),
              subtitle: const Text('Con dos Avemarías'),
              value: e.rosaMistica,
              onChanged: (v) => _cambiar(() => e.rosaMistica = v),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Leer la oración'),
              children: [
                Text(rosaMisticaLectura,
                    style: TextStyle(fontSize: 14, height: 1.5, color: cTinta)),
                const SizedBox(height: 8),
              ],
            ),
            const SizedBox(height: 18),
            Text('SANTORAL', style: h3),
            const SizedBox(height: 6),
            Builder(builder: (_) {
              final hoy = DateTime.now();
              final man = DateTime(hoy.year, hoy.month, hoy.day + 1);
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                        TextSpan(children: [
                          TextSpan(
                              text:
                                  'Hoy, ${_InicioState.fechaLarga(hoy.month, hoy.day)}: ',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          TextSpan(text: x.santoDe(hoy)),
                        ]),
                        style: TextStyle(fontSize: 15, color: cTinta)),
                    const SizedBox(height: 4),
                    Text(
                        'Mañana, ${_InicioState.fechaLarga(man.month, man.day)}: ${x.santoDe(man)}.',
                        style: TextStyle(fontSize: 13, color: cSuave)),
                  ]);
            }),
            const SizedBox(height: 18),
            Text('MISTERIOS', style: h3),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              const Text('Empezar en el'),
              const SizedBox(width: 10),
              DropdownButton<int>(
                value: e.desde,
                items: [
                  for (var i = 1; i <= 5; i++)
                    DropdownMenuItem(value: i, child: Text('$i°'))
                ],
                onChanged: (v) => _cambiar(() => e.desde = v ?? 1),
              ),
              const Text(' misterio'),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: mc,
              title: const Text('Oraciones de inicio'),
              subtitle: const Text(
                  'Señal de la cruz y Pésame al comenzar'),
              value: e.inicioYSalve,
              onChanged: (v) => _cambiar(() {
                e.inicioYSalve = v;
                if (!v) {
                  e.aperturaTradicional = e.credo = e.virtudes = false;
                }
              }),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              icon: const Icon(Icons.info_outline),
              label: const Text('Acerca de'),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => Acerca(datos: x))),
            ),
          ]),
        ));
  }

  Widget _vozFila(String titulo, String? valor, ValueChanged<String?> cambiar) {
    final nombres = e.voces.map((v) => v['name']!).toList();
    return Row(children: [
      Expanded(
        child: DropdownButtonFormField<String>(
          initialValue: nombres.contains(valor) ? valor : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: titulo),
          items: [
            for (final v in e.voces)
              DropdownMenuItem(
                  value: v['name'],
                  child: Text('${v['name']} · ${v['locale']}',
                      overflow: TextOverflow.ellipsis)),
          ],
          onChanged: cambiar,
        ),
      ),
      TextButton(
          onPressed: () => e.probarVoz(valor), child: const Text('Probar')),
    ]);
  }
}

// ---------------------------------------------------------------- acerca de
class Acerca extends StatelessWidget {
  final Datos datos;
  const Acerca({super.key, required this.datos});

  @override
  Widget build(BuildContext context) {
    final nombres = {
      'goz': 'Gozosos',
      'lum': 'Luminosos',
      'dol': 'Dolorosos',
      'glo': 'Gloriosos'
    };
    return Scaffold(
      appBar: AppBar(
          backgroundColor: cFondo,
          foregroundColor: cTinta,
          title: const Text('Acerca de')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Text('Mi Rosario · Recemos juntos',
            style: TextStyle(
                fontWeight: FontWeight.w800, fontSize: 22, color: cTinta)),
        const SizedBox(height: 8),
        const Text(
            'Desarrollada por Christian Manuel Berasategui, Rosario, Argentina.'),
        const SelectableText(
            'Contacto y sugerencias: christian.berasategui@gmail.com'),
        const SizedBox(height: 12),
        Text(
            'Oraciones tradicionales. Reflexiones de autores de dominio público (traducciones propias) y reflexiones escritas para Mi Rosario con ayuda de IA, inspiradas en san Juan Pablo II, Romano Guardini y san Josemaría Escrivá (no son citas). ${Datos.conStraubinger() ? 'Las lecturas bíblicas de los veinte misterios son de la Biblia Platense de Juan Straubinger (1948), de dominio público desde 2027.' : 'Lecturas bíblicas de los veinte misterios: traducción de Félix Torres Amat, 1825.'} Pinturas de dominio público (Wikimedia Commons) e imágenes propias generadas con IA en Canva; créditos abajo. El rosario usa voces neuronales libres de Piper: Carlfm (España, datos de dominio público) y Julia (publicada por PabloLXX en Hugging Face, licencia MIT).',
            style: TextStyle(color: cSuave)),
        const SizedBox(height: 18),
        const Text('CRÉDITOS DE LAS IMÁGENES',
            style: TextStyle(
                fontSize: 12,
                letterSpacing: 2.2,
                fontWeight: FontWeight.w700,
                color: cBoton)),
        const SizedBox(height: 6),
        for (final s in Datos.series)
          for (var n = 1; n <= 5; n++)
            Builder(builder: (_) {
              final p = datos.pintura(s, n);
              final det = [p[1], p[2], p[3], p[5]]
                  .where((v) => v.toString().isNotEmpty)
                  .join(' · ');
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: SelectableText(
                    '${nombres[s]} $n: ${p[0]}${det.isEmpty ? '' : ' · $det'}${p[4].toString().isEmpty ? '' : '\n${p[4]}'}',
                    style: TextStyle(fontSize: 13, color: cTinta)),
              );
            }),
        const SizedBox(height: 12),
        Text('Tipografía Alegreya (SIL Open Font License).',
            style: TextStyle(fontSize: 12, color: cSuave)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- piezas visuales
class Cuadro extends StatelessWidget {
  final String clave;
  const Cuadro({super.key, required this.clave});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 400 / 470,
      child: LayoutBuilder(builder: (context, c) {
        return Stack(children: [
          // marco fino dorado que se ajusta al formato de cada cuadro
          Positioned.fill(
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: FittedBox(
                  key: ValueKey(clave),
                  fit: BoxFit.contain,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: Color(0xFF7A5628),
                        boxShadow: [
                          BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 14,
                              offset: Offset(0, 6)),
                        ]),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      color: const Color(0xFFD4A852),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        color: const Color(0xFF966C30),
                        child: Image.asset('assets/pinturas/$clave.jpg'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

class Banda extends StatelessWidget {
  const Banda({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      decoration: const BoxDecoration(
        image: DecorationImage(
            image: AssetImage('assets/banda.png'),
            repeat: ImageRepeat.repeatX,
            fit: BoxFit.fitHeight),
      ),
    );
  }
}

/// Sol de cuentas sobre la bandera argentina: el ícono de la app.
class SolPainter extends CustomPainter {
  const SolPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 120;
    canvas.scale(k);
    const celeste = Color(0xFF74ACDF), oro = Color(0xFFF6B40E);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 120, 120), const Radius.circular(26)));
    canvas.drawRect(
        const Rect.fromLTWH(0, 0, 120, 120), Paint()..color = Colors.white);
    canvas.drawRect(
        const Rect.fromLTWH(0, 0, 120, 40), Paint()..color = celeste);
    canvas.drawRect(
        const Rect.fromLTWH(0, 80, 120, 40), Paint()..color = celeste);
    canvas.restore();
    const cx = 60.0, cy = 60.0, r = 11.0, rr = 30.0;
    final rayo = Paint()
      ..color = oro
      ..strokeWidth = 2.6;
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      final l = i.isOdd ? 17.0 : 19.0;
      canvas.drawLine(
          Offset(cx + (r - 1) * math.cos(a), cy + (r - 1) * math.sin(a)),
          Offset(cx + l * math.cos(a), cy + l * math.sin(a)),
          rayo);
    }
    canvas.drawCircle(const Offset(cx, cy), r, Paint()..color = oro);
    final p2 = Paint()..color = const Color(0xFFC83E37);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 - math.pi / 2;
      canvas.drawCircle(Offset(cx + rr * math.cos(a), cy + rr * math.sin(a)),
          i % 3 == 0 ? 5 : 4, p2);
    }
    final p3 = Paint()..color = cVerde;
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(cx - 3, cy + rr + 6, 6, 18),
            const Radius.circular(2)),
        p3);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(cx - 9, cy + rr + 11, 18, 5),
            const Radius.circular(2)),
        p3);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
