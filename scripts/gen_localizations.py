#!/usr/bin/env python3
"""
Generates Resources/<lang>.lproj/Localizable.strings for Check:
English (en), Polish (pl), German (de), plus 10 most-used global languages:
Spanish (es), Simplified Chinese (zh-Hans), Hindi (hi), Arabic (ar),
French (fr), Portuguese (pt), Russian (ru), Japanese (ja), Korean (ko), Italian (it).
"""

import os

RES = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "Resources"))

LANGS = [
    "en", "pl", "de", "es", "zh-Hans", "hi", "ar", "fr", "pt", "ru", "ja", "ko", "it"
]

APP_NAMES = {
    "en": "Check (Original)",
    "pl": "Szach",
    "de": "Schach",
    "es": "Jaque",
    "zh-Hans": "将军",
    "hi": "शह",
    "ar": "كش ملك",
    "fr": "Check",
    "pt": "Xeque",
    "ru": "Шах",
    "ja": "チェック",
    "ko": "체크",
    "it": "Scacco",
}

# Key -> [en, pl, de, es, zh-Hans, hi, ar, fr, pt, ru, ja, ko, it]
STRINGS = {
    "Play": ["Play", "Graj", "Spielen", "Jugar", "对弈", "खेलें", "لعب", "Jouer", "Jogar", "Играть", "対局", "대국", "Gioca"],
    "Puzzles": ["Puzzles", "Zadania", "Aufgaben", "Problemas", "谜题", "पहेलियाँ", "ألغاز", "Problèmes", "Quebra-cabeças", "Задачи", "詰将棋・問題", "퍼즐", "Problemi"],
    "Watch": ["Watch", "Oglądaj", "Zusehen", "Ver", "观战", "देखें", "مشاهدة", "Regarder", "Assistir", "Смотреть", "観戦", "관전", "Guarda"],
    "Analyze": ["Analyze", "Analiza", "Analysieren", "Analizar", "分析", "विश्लेषण", "تحليل", "Analyser", "Analisar", "Анализ", "解析", "분석", "Analizza"],
    "Club": ["Club", "Klub", "Klub", "Club", "俱乐部", "क्लब", "النادي", "Club", "Clube", "Клуб", "クラブ", "클럽", "Club"],
    "Atelier": ["Atelier", "Atelier", "Atelier", "Taller", "工坊", "स्टूडियो", "المرسم", "Atelier", "Ateliê", "Ателье", "アトリエ", "아틀리에", "Atelier"],
    "Live Game": ["Live Game", "Partia na żywo", "Laufendes Spiel", "Partida en vivo", "实时对局", "लाइव गेम", "مباراة حية", "Partie en cours", "Jogo ao vivo", "Идёт игра", "対局中", "진행 중", "Partita live"],
    "Sign In to Lichess": ["Sign In to Lichess", "Zaloguj się do Lichess", "Bei Lichess anmelden", "Iniciar sesión en Lichess", "登录 Lichess", "Lichess में साइन इन करें", "تسجيل الدخول إلى Lichess", "Connexion à Lichess", "Entrar no Lichess", "Войти в Lichess", "Lichessにログイン", "Lichess 로그인", "Accedi a Lichess"],
    "Sign Out": ["Sign Out", "Wyloguj", "Abmelden", "Cerrar sesión", "退出登录", "साइन आउट", "تسجيل الخروج", "Déconnexion", "Sair", "Выйти", "ログアウト", "로그아웃", "Esci"],
    "Import": ["Import", "Importuj", "Importieren", "Importar", "导入", "आयात", "استيراد", "Importer", "Importar", "Импорт", "インポート", "가져오기", "Importa"],
    "Online Lichess Parlor": ["Online Lichess Parlor", "Salon Online Lichess", "Online-Lichess-Salon", "Salón Online Lichess", "Lichess 在线大厅", "ऑनलाइन Lichess पार्लर", "صالة Lichess عبر الإنترنت", "Salon en ligne Lichess", "Salão Online Lichess", "Онлайн-зал Lichess", "Lichess オンライン対局", "Lichess 온라인 대국실", "Salone Online Lichess"],
    "Offline & Stockfish 11 Studio": ["Offline & Stockfish 11 Studio", "Studio Offline i Stockfish 11", "Offline & Stockfish 11 Studio", "Estudio Offline y Stockfish 11", "离线与 Stockfish 11 工作室", "ऑफ़लाइन और Stockfish 11 स्टूडियो", "الوضع غير المتصل و Stockfish 11", "Hors ligne & Stockfish 11", "Offline e Stockfish 11", "Офлайн и Stockfish 11", "オフライン & Stockfish 11", "오프라인 & Stockfish 11", "Offline e Stockfish 11"],
    "Rated": ["Rated", "Rankingowa", "Gewertet", "Puntuada", "排位赛", "रेटेड", "مصنفة", "Classée", "Valendo rating", "Рейтинговая", "レート戦", "레이팅", "Classificata"],
    "Casual": ["Casual", "Towarzyska", "Ungewertet", "Amistosa", "休闲赛", "कैज़ुअल", "ودية", "Amicale", "Casual", "Товарищеская", "カジュアル", "친선", "Amichevole"],
    "Random": ["Random", "Losowy", "Zufall", "Aleatorio", "随机", "रैंडम", "عشوائي", "Aléatoire", "Aleatório", "Случайный", "ランダム", "무작위", "Casuale"],
    "White": ["White", "Białe", "Weiß", "Blancas", "白方", "सफ़ेद", "أبيض", "Blancs", "Brancas", "Белые", "白", "백", "Bianco"],
    "Black": ["Black", "Czarne", "Schwarz", "Negras", "黑方", "काला", "أسود", "Noirs", "Pretas", "Чёрные", "黒", "흑", "Nero"],
    "Rapid": ["Rapid", "Szybkie", "Schnell", "Rápidas", "快棋", "रैपिड", "سريع", "Rapide", "Rápidas", "Рапид", "ラピッド", "래피드", "Rapide"],
    "Classical": ["Classical", "Klasyczne", "Klassisch", "Clásicas", "慢棋", "क्लासिकल", "كلاسيكي", "Classique", "Clássicas", "Классика", "クラシカル", "클래식", "Classiche"],
    "Corresp.": ["Corresp.", "Koresp.", "Fernschach", "Corresp.", "通讯棋", "पत्राचार", "مراسلة", "Corresp.", "Corresp.", "Заочные", "通信戦", "통신", "Corrisp."],
    "Custom Seek...": ["Custom Seek...", "Własne wyzwanie...", "Eigene Suche...", "Partida personalizada...", "自定义匹配...", "कस्टम खोज...", "بحث مخصص...", "Partie personnalisée...", "Desafio personalizado...", "Свой вызов...", "カスタム対局...", "맞춤 대국...", "Sfida personalizzata..."],
    "Cancel Seek": ["Cancel Seek", "Anuluj szukanie", "Suche abbrechen", "Cancelar búsqueda", "取消匹配", "खोज रद्द करें", "إلغاء البحث", "Annuler la recherche", "Cancelar busca", "Отменить поиск", "検索をキャンセル", "찾기 취소", "Annulla ricerca"],
    "Challenge a Friend": ["Challenge a Friend", "Wyzwij znajomego", "Freund herausfordern", "Retar a un amigo", "挑战好友", "मित्र को चुनौती दें", "تحدي صديق", "Défier un ami", "Desafiar um amigo", "Вызвать друга", "友達に挑戦", "친구에게 도전", "Sfida un amico"],
    "Create Open Link": ["Create Open Link", "Utwórz otwarty link", "Offenen Link erstellen", "Crear enlace abierto", "创建公开链接", "खुला लिंक बनाएं", "إنشاء رابط مفتوح", "Créer un lien ouvert", "Criar link aberto", "Создать ссылку", "公開リンクを作成", "공개 링크 만들기", "Crea link aperto"],
    "Lichess Server AI Level": ["Lichess Server AI Level", "Poziom AI serwera Lichess", "Lichess-Server-KI-Stufe", "Nivel de IA Lichess", "Lichess 服务器 AI 等级", "Lichess सर्वर AI स्तर", "مستوى ذكاء Lichess", "Niveau IA Lichess", "Nível da IA Lichess", "Уровень ИИ Lichess", "Lichess サーバーAIレベル", "Lichess 서버 AI 레벨", "Livello IA Lichess"],
    "Play vs. Lichess AI": ["Play vs. Lichess AI", "Graj z AI Lichess", "Gegen Lichess-KI spielen", "Jugar contra IA Lichess", "对战 Lichess AI", "Lichess AI के विरुद्ध खेलें", "العب ضد ذكاء Lichess", "Jouer contre l'IA Lichess", "Jogar contra IA Lichess", "Играть против ИИ Lichess", "Lichess AIと対局", "Lichess AI와 대국", "Gioca contro IA Lichess"],
    "Stockfish 11 Elo": ["Stockfish 11 Elo", "Stockfish 11 Elo", "Stockfish 11 Elo", "Stockfish 11 Elo", "Stockfish 11 等级分", "Stockfish 11 ईलो", "تصنيف Stockfish 11", "Elo Stockfish 11", "Elo Stockfish 11", "Эло Stockfish 11", "Stockfish 11 Elo", "Stockfish 11 레이팅", "Elo Stockfish 11"],
    "Play vs. Stockfish 11": ["Play vs. Stockfish 11", "Graj ze Stockfish 11", "Gegen Stockfish 11 spielen", "Jugar contra Stockfish 11", "对战 Stockfish 11", "Stockfish 11 के विरुद्ध खेलें", "العب ضد Stockfish 11", "Jouer contre Stockfish 11", "Jogar contra Stockfish 11", "Играть против Stockfish 11", "Stockfish 11と対局", "Stockfish 11과 대국", "Gioca contro Stockfish 11"],
    "Tabletop Pass & Play": ["Tabletop Pass & Play", "Gra przy jednym stole", "Tischmodus (2 Spieler)", "Modo mesa (2 jugadores)", "双人同屏对弈", "टेबलटॉप पास एंड प्ले", "لعب ثنائي على نفس الجهاز", "Passe et joue", "Passar e Jogar", "Игра вдвоём на одном экране", "対面パス＆プレイ", "테이블탑 2인용", "Passa e Gioca"],
    "Tabletop 180° Black Pieces": ["Tabletop 180° Black Pieces", "Obróć czarne figury o 180°", "Schwarze Figuren um 180° drehen", "Girar piezas negras 180°", "黑方棋子旋转 180°", "काले मोहरे 180° घुमाएँ", "تدوير القطع السوداء 180°", "Pièces noires à 180°", "Girar peças pretas 180°", "Повернуть чёрные на 180°", "黒駒を180°回転", "흑 기물 180° 회전", "Ruota pezzi neri 180°"],
    "Start Tabletop Game": ["Start Tabletop Game", "Rozpocznij grę przy stole", "Tischspiel starten", "Iniciar partida de mesa", "开始双人对弈", "टेबलटॉप गेम शुरू करें", "بدء لعبة ثنائية", "Démarrer la partie", "Iniciar jogo de mesa", "Начать игру вдвоём", "対面対局を開始", "테이블탑 시작", "Avvia partita da tavolo"],
    "Guest Mode — Sign in to Lichess to play online, challenge friends, and sync ratings.": [
        "Guest Mode — Sign in to Lichess to play online, challenge friends, and sync ratings.",
        "Tryb gościa — Zaloguj się do Lichess, aby grać online i wyzywać znajomych.",
        "Gastmodus — Bei Lichess anmelden, um online zu spielen und Freunde herauszufordern.",
        "Modo invitado — Inicia sesión en Lichess para jugar en línea y retar amigos.",
        "访客模式 — 登录 Lichess 即可在线对弈、挑战好友并同步等级分。",
        "अतिथि मोड — ऑनलाइन खेलने के लिए Lichess में साइन इन करें।",
        "وضع الضيف — سجّل الدخول إلى Lichess للعب عبر الإنترنت وتحدي الأصدقاء.",
        "Mode invité — Connectez-vous à Lichess pour jouer en ligne et défier vos amis.",
        "Modo visitante — Entre no Lichess para jogar online e desafiar amigos.",
        "Гостевой режим — Войдите в Lichess для онлайн-игры и вызовов друзей.",
        "ゲストモード — Lichessにログインしてオンライン対局や友達への挑戦を楽しめます。",
        "게스트 모드 — Lichess에 로그인하여 온라인 대국과 친구 도전을 이용하세요.",
        "Modalità ospite — Accedi a Lichess per giocare online e sfidare gli amici."
    ],
    "Player": ["Player", "Gracz", "Spieler", "Jugador", "棋手", "खिलाड़ी", "لاعب", "Joueur", "Jogador", "Игрок", "プレイヤー", "플레이어", "Giocatore"],
    "Opponent": ["Opponent", "Przeciwnik", "Gegner", "Rival", "对手", "प्रतिद्वंद्वी", "الخصم", "Adversaire", "Oponente", "Соперник", "対戦相手", "상대", "Avversario"],
    "Signed in as %@ — Fetching ongoing games...": [
        "Signed in as %@ — Fetching ongoing games...",
        "Zalogowano jako %@ — Pobieranie partii...",
        "Angemeldet als %@ — Lade laufende Partien...",
        "Conectado como %@ — Buscando partidas...",
        "已登录 %@ — 正在获取进行中的对局...",
        "%@ के रूप में साइन इन — गेम लोड हो रहे हैं...",
        "تم الدخول كـ %@ — جارٍ جلب المباريات...",
        "Connecté en tant que %@ — Chargement...",
        "Conectado como %@ — Buscando jogos...",
        "Вы вошли как %@ — Загрузка партий...",
        "%@ としてログイン中 — 対局を取得しています...",
        "%@ 로그인됨 — 진행 중인 대국 불러오는 중...",
        "Accesso come %@ — Caricamento partite..."
    ],
    "Signed in as %@ • No active games right now.": [
        "Signed in as %@ • No active games right now.",
        "Zalogowano jako %@ • Brak aktywnych partii.",
        "Angemeldet als %@ • Keine aktiven Partien.",
        "Conectado como %@ • Sin partidas activas.",
        "已登录 %@ • 当前没有进行中的对局。",
        "%@ के रूप में साइन इन • कोई सक्रिय गेम नहीं।",
        "تم الدخول كـ %@ • لا توجد مباريات نشطة الآن.",
        "Connecté en tant que %@ • Aucune partie active.",
        "Conectado como %@ • Sem jogos ativos agora.",
        "Вы вошли как %@ • Нет активных партий.",
        "%@ としてログイン中 • 進行中の対局はありません。",
        "%@ 로그인됨 • 진행 중인 대국이 없습니다.",
        "Accesso come %@ • Nessuna partita attiva."
    ],
    "Sign In Required": ["Sign In Required", "Wymagane logowanie", "Anmeldung erforderlich", "Inicio de sesión requerido", "需要登录", "साइन इन आवश्यक", "تسجيل الدخول مطلوب", "Connexion requise", "Login necessário", "Требуется вход", "ログインが必要です", "로그인이 필요합니다", "Accesso richiesto"],
    "OK": ["OK", "OK", "OK", "Aceptar", "确定", "ठीक है", "حسناً", "OK", "OK", "ОК", "OK", "확인", "OK"],
    "Cancel": ["Cancel", "Anuluj", "Abbrechen", "Cancelar", "取消", "रद्द करें", "إلغاء", "Annuler", "Cancelar", "Отмена", "キャンセル", "취소", "Annulla"],
    "Next": ["Next", "Dalej", "Weiter", "Siguiente", "下一步", "अगला", "التالي", "Suivant", "Avançar", "Далее", "次へ", "다음", "Avanti"],
    "Go to Club": ["Go to Club", "Przejdź do Klubu", "Zum Klub", "Ir al Club", "前往俱乐部", "क्लब जाएं", "الذهاب للنادي", "Aller au Club", "Ir ao Clube", "В Клуб", "クラブへ", "클럽으로 이동", "Vai al Club"],
    "Craftsmanship & Theme": ["Craftsmanship & Theme", "Rzemiosło i Motyw", "Handwerk & Design", "Artesanía y Tema", "工艺与主题", "शिल्प और थीम", "الحرفية والمظهر", "Artisanat & Thème", "Acabamento e Tema", "Оформление и тема", "デザインとテーマ", "디자인 및 테마", "Artigianato e Tema"],
    "Board & Gameplay": ["Board & Gameplay", "Szachownica i Rozgrywka", "Brett & Spielweise", "Tablero y Juego", "棋盘与玩法", "बोर्ड और गेमप्ले", "الرقعة واللعب", "Échiquier & Jeu", "Tabuleiro e Jogo", "Доска и игра", "盤面とゲームプレイ", "보드 및 게임플레이", "Scacchiera e Gioco"],
    "Storage & Licenses": ["Storage & Licenses", "Pamięć i Licencje", "Speicher & Lizenzen", "Almacenamiento y Licencias", "存储与许可", "संग्रहण और लाइसेंस", "التخزين والتراخيص", "Stockage & Licences", "Armazenamento e Licenças", "Память и лицензии", "ストレージとライセンス", "저장소 및 라이선스", "Archiviazione e Licenze"],
    "App Skin": ["App Skin", "Motyw aplikacji", "App-Design", "Estilo de la app", "应用皮肤", "ऐप स्किन", "مظهر التطبيق", "Apparence", "Tema do App", "Тема приложения", "アプリスキン", "앱 스킨", "Tema App"],
    "Board Texture": ["Board Texture", "Tekstura szachownicy", "Brett-Textur", "Textura del tablero", "棋盘纹理", "बोर्ड बनावट", "ملمس الرقعة", "Texture d'échiquier", "Textura do tabuleiro", "Текстура доски", "盤面テクスチャ", "보드 질감", "Stile Scacchiera"],
    "Piece Set": ["Piece Set", "Zestaw figur", "Figurensatz", "Juego de piezas", "棋子样式", "मोहरों का सेट", "طقم القطع", "Jeu de pièces", "Conjunto de peças", "Набор фигур", "駒セット", "기물 세트", "Set di Pezzi"],
    "Sound Pack": ["Sound Pack", "Zestaw dźwięków", "Soundpaket", "Paquete de sonidos", "音效包", "ध्वनि पैक", "حزمة الأصوات", "Pack sonore", "Pacote de som", "Звуковой пакет", "サウンドパック", "사운드 팩", "Pacchetto Suoni"],
    "Auto-Queen Promotion": ["Auto-Queen Promotion", "Automatyczna promocja na hetmana", "Automatische Damen-Umwandlung", "Coronación automática a dama", "自动升变皇后", "ऑटो-क्वीन प्रमोशन", "ترقية تلقائية للوزير", "Promotion auto en Dame", "Promoção automática para Dama", "Автоферзь", "自動でクイーンに昇格", "자동 퀸 승진", "Promozione automatica a Donna"],
    "Show Legal Moves": ["Show Legal Moves", "Pokaż legalne ruchy", "Gültige Züge anzeigen", "Mostrar jugadas legales", "显示合法走法", "वैध चालें दिखाएं", "إظهار النقلات القانونية", "Afficher les coups légaux", "Mostrar lances legais", "Показывать возможные ходы", "合法手を表示", "가능한 수 표시", "Mostra mosse legali"],
    "Highlight Last Move": ["Highlight Last Move", "Podświetl ostatni ruch", "Letzten Zug hervorheben", "Resaltar última jugada", "高亮上一步", "पिछली चाल हाइलाइट करें", "تمييز آخر نقلة", "Surligner le dernier coup", "Destacar último lance", "Подсвечивать последний ход", "最終手をハイライト", "마지막 수 강조", "Evidenzia ultima mossa"],
    "Highlight Check": ["Highlight Check", "Podświetl szach", "Schach hervorheben", "Resaltar jaque", "高亮将军", "शह हाइलाइट करें", "تمييز الكش", "Surligner l'échec", "Destacar xeque", "Подсвечивать шах", "王手をハイライト", "체크 강조", "Evidenzia scacco"],
    "Show Material Delta": ["Show Material Delta", "Pokaż przewagę materiału", "Materialvorteil anzeigen", "Mostrar ventaja de material", "显示子力差", "सामग्री अंतर दिखाएं", "إظهار فارق القطع", "Afficher l'écart matériel", "Mostrar vantagem material", "Показывать перевес материала", "駒得差を表示", "기물 점수 차이 표시", "Mostra vantaggio materiale"],
    "Enable Client Premoves": ["Enable Client Premoves", "Włącz ruchy z wyprzedzeniem", "Vorauszüge (Premoves) aktivieren", "Activar premoves", "启用预走棋", "प्रीमूव सक्षम करें", "تفعيل النقلات المسبقة", "Activer les pré-coups", "Ativar pré-lances", "Включить предходы", "プリムーブを有効化", "프리무브 활성화", "Abilita premosse"],
    "Left-Handed iPad Layout": ["Left-Handed iPad Layout", "Układ leworęczny na iPadzie", "Linkshänder-Layout (iPad)", "Diseño para zurdos (iPad)", "iPad 左手布局", "बाएं हाथ का iPad लेआउट", "تخطيط اليد اليسرى للآيباد", "Disposition gaucher iPad", "Layout canhoto no iPad", "Режим для левшей (iPad)", "iPad 左利きレイアウト", "iPad 왼손잡이 레이아웃", "Layout mancini iPad"],
    "Coordinates": ["Coordinates", "Współrzędne", "Koordinaten", "Coordenadas", "棋盘坐标", "निर्देशांक", "الإحداثيات", "Coordonnées", "Coordenadas", "Координаты", "座標表示", "좌표 표시", "Coordinate"],
    "Move Input": ["Move Input", "Sposób wykonywania ruchu", "Zugeingabe", "Entrada de jugadas", "走棋方式", "चाल इनपुट", "إدخال النقلة", "Saisie des coups", "Modo de lance", "Способ хода", "指し手入力", "수 입력 방식", "Input mosse"],
    "Clear Offline Cache": ["Clear Offline Cache", "Wyczyść pamięć offline", "Offline-Cache leeren", "Limpiar caché offline", "清除离线缓存", "ऑफ़लाइन कैश साफ़ करें", "مسح التخزين المؤقت", "Vider le cache hors ligne", "Limpar cache offline", "Очистить офлайн-кэш", "オフラインキャッシュを削除", "오프라인 캐시 지우기", "Svuota cache offline"],
    "Open-Source Attributions": ["Open-Source Attributions", "Licencje Open Source", "Open-Source-Lizenzen", "Atribuciones Open Source", "开源许可声明", "ओपन-सोर्स श्रेय", "تراخيص المصادر المفتوحة", "Licences Open Source", "Atribuições Open Source", "Открытые лицензии", "オープンソースライセンス", "오픈소스 라이선스", "Attribuzioni Open Source"],
    "Walnut Parlor": ["Walnut Parlor", "Orzechowy Salon", "Nussbaum-Salon", "Salón Nogal", "胡桃木沙龙", "अखरोट पार्लर", "صالة الجوز", "Salon Noyer", "Salão Nogueira", "Ореховый зал", "ウォルナットパーラー", "월넛 팔러", "Salone Noce"],
    "Obsidian Club": ["Obsidian Club", "Obsydianowy Klub", "Obsidian-Klub", "Club Obsidiana", "黑曜石俱乐部", "ओब्सीडियन क्लब", "نادي الأوبسيديان", "Club Obsidienne", "Clube Obsidiana", "Обсидиановый клуб", "オブシディアンクラブ", "옵시디언 클럽", "Club Ossidiana"],
    "Ivory Study": ["Ivory Study", "Gabinet z Kości Słoniowej", "Elfenbein-Studio", "Estudio Marfil", "象牙书房", "हाथीदांत अध्ययन", "مكتب العاج", "Cabinet Ivoire", "Estúdio Marfim", "Светлый кабинет", "アイボリースタディ", "아이보리 스터디", "Studio Avorio"],
    "Lichess Matte": ["Lichess Matte", "Matowy Lichess", "Lichess Matt", "Lichess Mate", "Lichess 极简暗色", "Lichess मैट", "Lichess مطفي", "Lichess Mat", "Lichess Fosco", "Lichess Матовый", "Lichess マット", "Lichess 매트", "Lichess Opaco"],
    "Lichess Light": ["Lichess Light", "Jasny Lichess", "Lichess Hell", "Lichess Claro", "Lichess 浅色", "Lichess लाइट", "Lichess فاتح", "Lichess Clair", "Lichess Claro", "Lichess Светлый", "Lichess ライト", "Lichess 라이트", "Lichess Chiaro"],
    "Lichess Midnight": ["Lichess Midnight", "Nocny Lichess", "Lichess Mitternacht", "Lichess Medianoche", "Lichess 午夜", "Lichess मिडनाइट", "Lichess منتصف الليل", "Lichess Minuit", "Lichess Meia-noite", "Lichess Полночь", "Lichess ミッドナイト", "Lichess 미드나이트", "Lichess Mezzanotte"],
    "Walnut": ["Walnut", "Orzech", "Nussbaum", "Nogal", "胡桃木", "अखरोट", "خشب الجوز", "Noyer", "Nogueira", "Орех", "ウォルナット", "월넛", "Noce"],
    "Mahogany": ["Mahogany", "Mahoń", "Mahagoni", "Caoba", "红木", "महोगनी", "ماهوجني", "Acajou", "Mogno", "Красное дерево", "マホガニー", "마호가니", "Mogano"],
    "Maple": ["Maple", "Klon", "Ahorn", "Arce", "枫木", "मेपल", "قيقب", "Érable", "Ácer", "Клён", "メープル", "메이플", "Acero"],
    "Carrara Marble": ["Carrara Marble", "Marmur Carrara", "Carrara-Marmor", "Mármol Carrara", "卡拉拉大理石", "संगमरमर", "رخام كرارا", "Marbre de Carrare", "Mármore Carrara", "Мрамор Каррара", "カッラーラ大理石", "카라라 대리석", "Marmo di Carrara"],
    "Leather": ["Leather", "Skóra", "Leder", "Cuero", "皮革", "चमड़ा", "جلد", "Cuir", "Couro", "Кожа", "レザー", "가죽", "Pelle"],
    "Tournament Green": ["Tournament Green", "Turniejowa zieleń", "Turniergrün", "Verde torneo", "锦标赛绿", "टूर्नामेंट हरा", "أخضر البطولات", "Vert tournoi", "Verde torneio", "Турнирный зелёный", "トーナメントグリーン", "토너먼트 그린", "Verde Torneo"],
    "Blue Slate": ["Blue Slate", "Niebieski łupek", "Schieferblau", "Pizarra azul", "青石板蓝", "नीला स्लेट", "أزرق أردوازي", "Ardoise bleue", "Ardósia azul", "Синий сланец", "ブルースレート", "블루 슬레이트", "Ardesia Blu"],
    "Newspaper": ["Newspaper", "Gazeta", "Zeitung", "Periódico", "报纸风格", "समाचार पत्र", "صحيفة", "Journal", "Jornal", "Газета", "新聞風", "신문", "Giornale"],
    "Blindfold": ["Blindfold", "Na ślepo", "Blindschach", "A ciegas", "盲棋", "ब्लाइंडफ़ोल्ड", "شطرنج أعمى", "À l'aveugle", "Às cegas", "Вслепую", "目隠し", "블라인드", "Alla cieca"],
    "Classic Wood": ["Classic Wood", "Klasyczne drewno", "Klassisches Holz", "Madera clásica", "经典木质", "क्लासिक लकड़ी", "خشب كلاسيكي", "Bois classique", "Madeira clássica", "Классическое дерево", "クラシックウッド", "클래식 우드", "Legno Classico"],
    "Piano": ["Piano", "Pianino", "Klavier", "Piano", "钢琴", "पियानो", "بيانو", "Piano", "Piano", "Пианино", "ピアノ", "피아노", "Pianoforte"],
    "Silent": ["Silent", "Wyciszony", "Lautlos", "Silencio", "静音", "मौन", "صامت", "Silencieux", "Silencioso", "Без звука", "無音", "무음", "Silenzioso"],
    "Lichess TV": ["Lichess TV", "Lichess TV", "Lichess TV", "Lichess TV", "Lichess 直播", "Lichess टीवी", "تلفاز Lichess", "Lichess TV", "Lichess TV", "Lichess ТВ", "Lichess TV", "Lichess TV", "Lichess TV"],
    "GM Broadcasts": ["GM Broadcasts", "Transmisje GM", "GM-Übertragungen", "Retransmisiones GM", "大师赛直播", "GM प्रसारण", "بث الأساتذة", "Tournois GM", "Torneios GM", "Трансляции ГМ", "GM 放送", "GM 중계", "Tornei GM"],
    "Flip": ["Flip", "Obróć", "Drehen", "Girar", "翻转", "पलटें", "تدوير", "Inverser", "Virar", "Перевернуть", "反転", "뒤집기", "Capovolgi"],
    "Channel": ["Channel", "Kanał", "Kanal", "Canal", "频道", "चैनल", "القناة", "Chaîne", "Canal", "Канал", "チャンネル", "채널", "Canale"],
    "Connecting to Lichess TV...": ["Connecting to Lichess TV...", "Łączenie z Lichess TV...", "Verbinde mit Lichess TV...", "Conectando a Lichess TV...", "正在连接 Lichess TV...", "Lichess TV से जुड़ रहा है...", "جارٍ الاتصال بـ Lichess TV...", "Connexion à Lichess TV...", "Conectando à Lichess TV...", "Подключение к Lichess TV...", "Lichess TVに接続中...", "Lichess TV 연결 중...", "Connessione a Lichess TV..."],
    "Stockfish": ["Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish", "Stockfish"],
    "Cloud": ["Cloud", "Chmura", "Cloud", "Nube", "云端", "क्लाउड", "سحابة", "Cloud", "Nuvem", "Облако", "クラウド", "클라우드", "Cloud"],
    "Masters": ["Masters", "Mistrzowie", "Meister", "Maestros", "大师库", "मास्टर्स", "الأساتذة", "Maîtres", "Mestres", "Мастера", "マスター", "마스터", "Maestri"],
    "Import Position / Study": ["Import Position / Study", "Importuj pozycję / studium", "Stellung / Studie laden", "Importar posición / estudio", "导入局面 / 研究", "स्थिति / अध्ययन आयात करें", "استيراد وضع / دراسة", "Importer position / étude", "Importar posição / estudo", "Импорт позиции / студии", "局面・研究をインポート", "포지션 / 연구 가져오기", "Importa posizione / studio"],
    "Paste FEN": ["Paste FEN", "Wklej FEN", "FEN einfügen", "Pegar FEN", "粘贴 FEN", "FEN पेस्ट करें", "لصق FEN", "Coller FEN", "Colar FEN", "Вставить FEN", "FENを貼り付け", "FEN 붙여넣기", "Incolla FEN"],
    "Load Lichess Study ID": ["Load Lichess Study ID", "Wczytaj ID studium Lichess", "Lichess-Studien-ID laden", "Cargar ID de estudio Lichess", "加载 Lichess 研究 ID", "Lichess अध्ययन ID लोड करें", "تحميل معرف دراسة Lichess", "Charger ID d'étude Lichess", "Carregar ID de estudo Lichess", "Загрузить ID студии Lichess", "Lichess研究IDを読み込む", "Lichess 연구 ID 불러오기", "Carica ID studio Lichess"],
    "Load FEN": ["Load FEN", "Wczytaj FEN", "FEN laden", "Cargar FEN", "加载 FEN", "FEN लोड करें", "تحميل FEN", "Charger FEN", "Carregar FEN", "Загрузить FEN", "FENを読み込む", "FEN 불러오기", "Carica FEN"],
    "Paste FEN string:": ["Paste FEN string:", "Wklej ciąg FEN:", "FEN-Zeichenkette einfügen:", "Pega la cadena FEN:", "粘贴 FEN 字符串：", "FEN स्ट्रिंग पेस्ट करें:", "الصق نص FEN:", "Collez la chaîne FEN :", "Cole a string FEN:", "Вставьте строку FEN:", "FEN文字列を貼り付け：", "FEN 문자열 붙여넣기:", "Incolla stringa FEN:"],
    "Load": ["Load", "Wczytaj", "Laden", "Cargar", "加载", "लोड करें", "تحميل", "Charger", "Carregar", "Загрузить", "読み込む", "불러오기", "Carica"],
    "Lichess Study": ["Lichess Study", "Studium Lichess", "Lichess-Studie", "Estudio Lichess", "Lichess 研究", "Lichess अध्ययन", "دراسة Lichess", "Étude Lichess", "Estudo Lichess", "Студия Lichess", "Lichess 研究", "Lichess 연구", "Studio Lichess"],
    "Enter 8-char Study ID:": ["Enter 8-char Study ID:", "Podaj 8-znakowe ID studium:", "8-stellige Studien-ID eingeben:", "Ingresa el ID de estudio (8 caracteres):", "输入8位研究 ID：", "8-अक्षर का अध्ययन ID दर्ज करें:", "أدخل معرف الدراسة (8 أحرف):", "Entrez l'ID d'étude (8 car.) :", "Digite o ID do estudo (8 car.):", "Введите 8-значный ID студии:", "8文字の研究IDを入力：", "8자리 연구 ID 입력:", "Inserisci ID studio (8 car.):"],
    "Exit Zen": ["Exit Zen", "Wyjdź z Zen", "Zen beenden", "Salir de Zen", "退出专注", "ज़ेन से बाहर निकलें", "إنهاء وضع التركيز", "Quitter Zen", "Sair do Zen", "Выйти из Дзен", "禅モード終了", "젠 모드 종료", "Esci da Zen"],
    "Resign": ["Resign", "Poddaj się", "Aufgeben", "Rendirse", "认输", "हार मानें", "استسلام", "Abandonner", "Abandonar", "Сдаться", "投了", "기권", "Abbandona"],
    "Undo": ["Undo", "Cofnij", "Zurück", "Deshacer", "悔棋", "पूर्ववत करें", "تراجع", "Annuler", "Desfazer", "Отменить", "待った", "무르기", "Annulla"],
    "Resign Game?": ["Resign Game?", "Poddać partię?", "Partie aufgeben?", "¿Rendirse?", "确定认输？", "खेल छोड़ें?", "هل تستسلم؟", "Abandonner la partie ?", "Abandonar partida?", "Сдать партию?", "投了しますか？", "기권하시겠습니까?", "Abbandonare la partita?"],
    "Are you sure you want to resign?": ["Are you sure you want to resign?", "Czy na pewno chcesz się poddać?", "Möchtest du wirklich aufgeben?", "¿Seguro que quieres rendirte?", "确定要认输吗？", "क्या आप वाकई हार मान लेना चाहते हैं?", "هل أنت متأكد من الاستسلام؟", "Voulez-vous vraiment abandonner ?", "Tem certeza de que deseja abandonar?", "Вы уверены, что хотите сдаться?", "本当に投了しますか？", "정말 기권하시겠습니까?", "Sei sicuro di voler abbandonare?"],
    "Time Out": ["Time Out", "Koniec czasu", "Zeit abgelaufen", "Tiempo agotado", "超时", "समय समाप्त", "انتهى الوقت", "Temps écoulé", "Tempo esgotado", "Время вышло", "時間切れ", "시간 초과", "Tempo scaduto"],
    "Black wins on time.": ["Black wins on time.", "Czarne wygrywają na czas.", "Schwarz gewinnt auf Zeit.", "Negras ganan por tiempo.", "黑方超时获胜。", "समय पर काला जीता।", "فاز الأسود بالوقت.", "Les Noirs gagnent au temps.", "Pretas vencem no tempo.", "Чёрные победили по времени.", "黒の時間切れ勝ち。", "흑 시간승.", "Il Nero vince per tempo."],
    "White wins on time.": ["White wins on time.", "Białe wygrywają na czas.", "Weiß gewinnt auf Zeit.", "Blancas ganan por tiempo.", "白方超时获胜。", "समय पर सफ़ेद जीता।", "فاز الأبيض بالوقت.", "Les Blancs gagnent au temps.", "Brancas vencem no tempo.", "Белые победили по времени.", "白の時間切れ勝ち。", "백 시간승.", "Il Bianco vince per tempo."],
    "Loading puzzle...": ["Loading puzzle...", "Ładowanie zadania...", "Lade Aufgabe...", "Cargando problema...", "正在加载谜题...", "पहेली लोड हो रही है...", "جارٍ تحميل اللغز...", "Chargement du problème...", "Carregando quebra-cabeça...", "Загрузка задачи...", "問題を読み込み中...", "퍼즐 불러오는 중...", "Caricamento problema..."],
    "Daily": ["Daily", "Dzienne", "Tagesaufgabe", "Diario", "每日", "दैनिक", "يومي", "Quotidien", "Diário", "Ежедневная", "毎日", "일일", "Giornaliero"],
    "Theme": ["Theme", "Motyw", "Thema", "Tema", "主题", "विषय", "الموضوع", "Thème", "Tema", "Тема", "テーマ", "테마", "Tema"],
    "Hint": ["Hint", "Podpowiedź", "Hinweis", "Pista", "提示", "संकेत", "تلميح", "Indice", "Dica", "Подсказка", "ヒント", "힌트", "Suggerimento"],
    "Next": ["Next", "Następne", "Weiter", "Siguiente", "下一题", "अगला", "التالي", "Suivant", "Próximo", "Далее", "次へ", "다음", "Avanti"],
    "Loading Daily Puzzle...": ["Loading Daily Puzzle...", "Ładowanie zadania dnia...", "Lade Tagesaufgabe...", "Cargando problema diario...", "正在加载每日谜题...", "दैनिक पहेली लोड हो रही है...", "جارٍ تحميل اللغز اليومي...", "Chargement du problème du jour...", "Carregando quebra-cabeça diário...", "Загрузка задачи дня...", "今日の問題を読み込み中...", "오늘의 퍼즐 불러오는 중...", "Caricamento problema del giorno..."],
    "Fetching puzzle batch...": ["Fetching puzzle batch...", "Pobieranie zestawu zadań...", "Lade Aufgabenset...", "Obteniendo lote de problemas...", "正在获取谜题批次...", "पहेलियाँ लोड हो रही हैं...", "جارٍ جلب الألغاز...", "Récupération des problèmes...", "Buscando lote de problemas...", "Загрузка набора задач...", "問題セットを取得中...", "퍼즐 목록 가져오는 중...", "Recupero problemi..."],
    "Your turn (White)": ["Your turn (White)", "Twój ruch (Białe)", "Du bist am Zug (Weiß)", "Tu turno (Blancas)", "轮到你走 (白方)", "आपकी बारी (सफ़ेद)", "دورك (أبيض)", "À vous de jouer (Blancs)", "Sua vez (Brancas)", "Ваш ход (Белые)", "あなたの番 (白)", "당신의 차례 (백)", "Tocca a te (Bianco)"],
    "Your turn (Black)": ["Your turn (Black)", "Twój ruch (Czarne)", "Du bist am Zug (Schwarz)", "Tu turno (Negras)", "轮到你走 (黑方)", "आपकी बारी (काला)", "دورك (أسود)", "À vous de jouer (Noirs)", "Sua vez (Pretas)", "Ваш ход (Чёрные)", "あなたの番 (黒)", "당신의 차례 (흑)", "Tocca a te (Nero)"],
    "Best move! Keep going...": ["Best move! Keep going...", "Najlepszy ruch! Graj dalej...", "Bester Zug! Weiter so...", "¡Mejor jugada! Sigue...", "最佳走法！继续...", "सर्वश्रेष्ठ चाल! जारी रखें...", "أفضل نقلة! استمر...", "Meilleur coup ! Continuez...", "Melhor lance! Continue...", "Лучший ход! Продолжайте...", "最善手！続けて...", "최선의 수! 계속하세요...", "Mossa migliore! Continua..."],
    "Incorrect — Try again or tap Hint": ["Incorrect — Try again or tap Hint", "Błąd — Spróbuj ponownie lub użyj Podpowiedzi", "Falsch — Erneut versuchen oder Hinweis", "Incorrecto — Inténtalo de nuevo o usa Pista", "走法错误 — 重试或点击提示", "गलत — पुनः प्रयास करें या संकेत देखें", "خطأ — حاول مجدداً أو اطلب تلميحاً", "Incorrect — Réessayez ou touchez Indice", "Incorreto — Tente novamente ou toque Dica", "Неверно — Попробуйте снова или Подсказка", "不正解 — もう一度試すかヒント", "오답 — 다시 시도하거나 힌트", "Errato — Riprova o tocca Suggerimento"],
    "Solved!": ["Solved!", "Rozwiązano!", "Gelöst!", "¡Resuelto!", "已解决！", "हल हो गया!", "تم الحل!", "Résolu !", "Resolvido!", "Решено!", "正解！", "해결!", "Risolto!"],
    "Solved (with mistake)": ["Solved (with mistake)", "Rozwiązano (z błędem)", "Gelöst (mit Fehler)", "Resuelto (con error)", "已解决 (有失误)", "हल (गलती के साथ)", "تم الحل (مع خطأ)", "Résolu (avec erreur)", "Resolvido (com erro)", "Решено (с ошибкой)", "正解 (ミスあり)", "해결 (실수 포함)", "Risolto (con errore)"],
    "Select Puzzle Theme": ["Select Puzzle Theme", "Wybierz motyw zadań", "Aufgabenthema wählen", "Seleccionar tema", "选择谜题主题", "पहेली विषय चुनें", "اختر موضوع اللغز", "Choisir un thème", "Selecionar tema", "Выберите тему задач", "テーマを選択", "퍼즐 테마 선택", "Seleziona tema"],
    "Connect Your Lichess Account": ["Connect Your Lichess Account", "Połącz konto Lichess", "Lichess-Konto verbinden", "Conecta tu cuenta Lichess", "连接你的 Lichess 账号", "अपना Lichess खाता जोड़ें", "اربط حسابك في Lichess", "Connectez votre compte Lichess", "Conecte sua conta Lichess", "Подключите аккаунт Lichess", "Lichessアカウントを接続", "Lichess 계정 연결", "Collega il tuo account Lichess"],
    "Sign in with Lichess (OAuth2)": ["Sign in with Lichess (OAuth2)", "Zaloguj przez Lichess (OAuth2)", "Mit Lichess anmelden (OAuth2)", "Iniciar sesión con Lichess (OAuth2)", "使用 Lichess 登录 (OAuth2)", "Lichess से साइन इन करें (OAuth2)", "تسجيل الدخول عبر Lichess (OAuth2)", "Connexion avec Lichess (OAuth2)", "Entrar com Lichess (OAuth2)", "Войти через Lichess (OAuth2)", "Lichessでログイン (OAuth2)", "Lichess로 로그인 (OAuth2)", "Accedi con Lichess (OAuth2)"],
    "Paste Personal Access Token": ["Paste Personal Access Token", "Wklej token dostępu", "Persönlichen Token einfügen", "Pegar token de acceso personal", "粘贴个人访问令牌", "पर्सनल एक्सेस टोकन पेस्ट करें", "لصق رمز الوصول الشخصي", "Coller un jeton d'accès", "Colar token de acesso pessoal", "Вставить токен доступа", "アクセストークンを貼り付け", "개인 액세스 토큰 붙여넣기", "Incolla token di accesso"],
    "Create Token in Safari": ["Create Token in Safari", "Utwórz token w Safari", "Token in Safari erstellen", "Crear token en Safari", "在 Safari 中创建令牌", "Safari में टोकन बनाएं", "إنشاء رمز في Safari", "Créer un jeton dans Safari", "Criar token no Safari", "Создать токен в Safari", "Safariでトークンを作成", "Safari에서 토큰 만들기", "Crea token in Safari"],
    "Game Archive": ["Game Archive", "Archiwum partii", "Partienarchiv", "Archivo de partidas", "对局档案", "गेम संग्रह", "أرشيف المباريات", "Archives des parties", "Arquivo de jogos", "Архив партий", "対局アーカイブ", "대국 기록", "Archivio partite"],
    "Friends & Inbox": ["Friends & Inbox", "Znajomi i Poczta", "Freunde & Postfach", "Amigos y Mensajes", "好友与私信", "मित्र और इनबॉक्स", "الأصدقاء والرسائل", "Amis & Messagerie", "Amigos e Caixa", "Друзья и сообщения", "友達・受信箱", "친구 및 메시지", "Amici e Messaggi"],
    "Tap to Challenge or Message": ["Tap to Challenge or Message", "Dotknij, aby wyzwać lub napisać", "Tippen für Herausforderung / Nachricht", "Toca para retar o enviar mensaje", "点击发起挑战或发私信", "चुनौती या संदेश के लिए टैप करें", "اضغط للتحدي أو المراسلة", "Touchez pour défier ou écrire", "Toque para desafiar ou enviar msg", "Нажмите для вызова или сообщения", "タップして挑戦・メッセージ", "탭하여 도전 또는 메시지", "Tocca per sfidare o scrivere"],
    "Inside": ["Inside", "Wewnątrz", "Innen", "Interior", "棋盘内", "अंदर", "بالداخل", "À l'intérieur", "Internas", "Внутри", "内側", "안쪽", "Interne"],
    "Outside": ["Outside", "Na zewnątrz", "Außen", "Exterior", "棋盘外", "बाहर", "بالخارج", "À l'extérieur", "Externas", "Снаружи", "外側", "바깥쪽", "Sterne"],
    "Off": ["Off", "Wyłączone", "Aus", "Desactivado", "关闭", "बंद", "إيقاف", "Désactivé", "Desligado", "Выкл", "オフ", "끄기", "No"],
    "Drag & Tap": ["Drag & Tap", "Przeciągnij i dotknij", "Ziehen & Tippen", "Arrastrar y tocar", "拖动和点击", "खींचें और टैप करें", "سحب ونقر", "Glisser & Toucher", "Arrastar e tocar", "Перетаскивание и нажатие", "ドラッグ＆タップ", "드래그 및 탭", "Trascina e tocca"],
    "Drag Only": ["Drag Only", "Tylko przeciąganie", "Nur Ziehen", "Solo arrastrar", "仅拖动", "केवल खींचें", "سحب فقط", "Glisser uniquement", "Apenas arrastar", "Только перетаскивание", "ドラッグのみ", "드래그만", "Solo trascinamento"],
    "Tap Only": ["Tap Only", "Tylko dotknięcie", "Nur Tippen", "Solo tocar", "仅点击", "केवल टैप", "نقر فقط", "Toucher uniquement", "Apenas tocar", "Только нажатие", "タップのみ", "탭만", "Solo tocco"],
    "Select App Skin": ["Select App Skin", "Wybierz motyw aplikacji", "App-Design wählen", "Seleccionar estilo", "选择应用皮肤", "ऐप स्किन चुनें", "اختر مظهر التطبيق", "Choisir l'apparence", "Selecionar tema", "Выберите тему", "スキンを選択", "스킨 선택", "Seleziona tema"],
    "Select Board": ["Select Board", "Wybierz szachownicę", "Brett wählen", "Seleccionar tablero", "选择棋盘", "बोर्ड चुनें", "اختر الرقعة", "Choisir l'échiquier", "Selecionar tabuleiro", "Выберите доску", "盤面を選択", "보드 선택", "Seleziona scacchiera"],
    "Select Piece Set": ["Select Piece Set", "Wybierz zestaw figur", "Figurensatz wählen", "Seleccionar piezas", "选择棋子", "मोहरे चुनें", "اختر القطع", "Choisir les pièces", "Selecionar peças", "Выберите фигуры", "駒を選択", "기물 선택", "Seleziona pezzi"],
    "Select Sound Pack": ["Select Sound Pack", "Wybierz dźwięki", "Soundpaket wählen", "Seleccionar sonidos", "选择音效", "ध्वनि चुनें", "اختر الأصوات", "Choisir les sons", "Selecionar sons", "Выберите звуки", "サウンドを選択", "사운드 선택", "Seleziona suoni"],
    "Cache Cleared": ["Cache Cleared", "Wyczyszczono pamięć", "Cache geleert", "Caché limpiada", "缓存已清除", "कैश साफ़ हो गया", "تم مسح التخزين", "Cache vidé", "Cache limpo", "Кэш очищен", "キャッシュ削除完了", "캐시 삭제됨", "Cache svuotata"],
    "Offline puzzle and game caches have been cleared.": ["Offline puzzle and game caches have been cleared.", "Pamięć zadań i partii offline została wyczyszczona.", "Offline-Aufgaben- und Spiel-Cache wurde geleert.", "Se ha limpiado la caché offline.", "离线谜题和对局缓存已清除。", "ऑफ़लाइन पहेली और गेम कैश साफ़ कर दिया गया है।", "تم مسح ذاكرة الألغاز والمباريات.", "Le cache hors ligne a été vidé.", "O cache offline foi limpo.", "Кэш офлайн-задач и партий очищен.", "オフラインキャッシュを削除しました。", "오프라인 캐시가 삭제되었습니다.", "Cache offline svuotata."],
    "Attributions": ["Attributions", "Licencje", "Lizenzen", "Atribuciones", "开源声明", "श्रेय", "التراخيص", "Attributions", "Atribuições", "Лицензии", "ライセンス", "라이선스", "Attribuzioni"],
    "Over-the-Board Clock": ["Over-the-Board Clock", "Zegar przy stole", "Tischuhr", "Reloj de mesa", "桌面计时器", "टेबल घड़ी", "ساعة الطاولة", "Pendule de table", "Relógio de mesa", "Настольные часы", "対局時計", "대국 시계", "Orologio da tavolo"],
    "Moves": ["Moves", "Ruchy", "Züge", "Jugadas", "着法", "चालें", "النقلات", "Coups", "Lances", "Ходы", "棋譜", "기보", "Mosse"],
}

def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")

def main():
    for idx, lang in enumerate(LANGS):
        lproj = os.path.join(RES, f"{lang}.lproj")
        os.makedirs(lproj, exist_ok=True)
        out_path = os.path.join(lproj, "Localizable.strings")
        with open(out_path, "w", encoding="utf-8") as f:
            f.write(f"/* Check - {lang} */\n")
            for k, vals in STRINGS.items():
                f.write(f'"{esc(k)}" = "{esc(vals[idx])}";\n')
        app_name = APP_NAMES[lang]
        info_path = os.path.join(lproj, "InfoPlist.strings")
        with open(info_path, "w", encoding="utf-8") as f:
            f.write(f"/* Check - {lang} */\n")
            f.write(f'"CFBundleDisplayName" = "{esc(app_name)}";\n')
            f.write(f'"CFBundleName" = "{esc(app_name)}";\n')
    print(f"Generated {len(LANGS)} .lproj Localizable.strings and InfoPlist.strings bundles.")

if __name__ == "__main__":
    main()
