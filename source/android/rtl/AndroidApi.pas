{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit AndroidApi;

{ D6 Studio - Android's classes for Pascal: the views, layouts and dialogs the runtime's forms are made of. Each class
  is the Java class its directive names; its methods are Android's, by their Java names. }

interface

uses
  Types;

type
  {$JAVA 'android/view/View'}
  JView = class;
  {$JAVA 'android/content/res/Resources'}
  JResources = class;
  {$JAVA 'android/view/ViewTreeObserver'}
  JViewTreeObserver = class;
  {$JAVA 'android/widget/AdapterView'}
  JAdapterView = class;
  {$JAVA 'android/graphics/drawable/Drawable'}
  JDrawable = class;
  {$JAVA 'android/content/res/AssetManager'}
  JAssetManager = class;
  {$JAVA 'android/content/res/TypedArray'}
  JTypedArray = class;
  {$JAVA 'android/app/ActionBar$LayoutParams'}
  JActionBarLayoutParams = class;
  {$JAVA 'android/widget/TextView'}
  JTextView = class;
  {$JAVA 'android/content/Context'}
  JContext = class;
  {$JAVA 'android/view/Menu'}
  JMenu = interface;
  {$JAVA 'android/view/MenuItem'}
  JMenuItem = interface;
  {$JAVA 'android/view/View$OnLongClickListener'}
  JOnLongClickListener = interface;
  {$JAVA 'android/widget/CompoundButton'}
  JCompoundButton = class;
  {$JAVA 'android/graphics/Bitmap'}
  JBitmap = class;
  {$JAVA 'android/graphics/Bitmap$CompressFormat'}
  JBitmapCompressFormat = class;

  {$JAVA 'java/io/InputStream'}
  JInputStream = class(JObject)
  public
    procedure close;
    { up to Len bytes into B from Off, waiting for the first; -1: the stream ended }
    function read(B: TBytes; Off, Len: Integer): Integer;
    function available: Integer;
  end;

  {$JAVA 'java/io/OutputStream'}
  JOutputStream = class(JObject)
  public
    procedure write(B: TBytes; Off, Len: Integer);
    procedure flush;
    procedure close;
  end;

  {$JAVA 'java/io/FileInputStream'}
  JFileInputStream = class(JInputStream)
  public
    constructor Create(Path: string);
  end;

  {$JAVA 'java/io/FileOutputStream'}
  JFileOutputStream = class(JOutputStream)
  public
    constructor Create(Path: string);
  end;

  { the network's errors, which AndroidNet turns into WinSock's }
  {$JAVA 'java/io/IOException'}
  JIOException = class(JThrowable)
  end;

  {$JAVA 'java/net/SocketException'}
  JSocketException = class(JIOException)
  end;

  {$JAVA 'java/net/ConnectException'}
  JConnectException = class(JSocketException)
  end;

  {$JAVA 'java/net/BindException'}
  JBindException = class(JSocketException)
  end;

  {$JAVA 'java/net/NoRouteToHostException'}
  JNoRouteToHostException = class(JSocketException)
  end;

  {$JAVA 'java/net/SocketTimeoutException'}
  JSocketTimeoutException = class(JIOException)
  end;

  {$JAVA 'java/net/UnknownHostException'}
  JUnknownHostException = class(JIOException)
  end;

  {$JAVA 'java/net/InetAddress'}
  JInetAddress = class;
  TJInetAddressArray = array of JInetAddress;

  {$JAVA 'java/net/InetAddress'}
  JInetAddress = class(JObject)
  public
    { the address of a host's name or of an address's text (a lookup) }
    class function getByName(Host: string): JInetAddress;
    { every address of a host's name: IPv4 and IPv6 }
    class function getAllByName(Host: string): TJInetAddressArray;
    function getHostAddress: string;
    function getHostName: string;
    function isLoopbackAddress: Boolean;
  end;

  {$JAVA 'java/net/Inet4Address'}
  JInet4Address = class(JInetAddress)
  end;

  {$JAVA 'java/net/SocketAddress'}
  JSocketAddress = class(JObject)
  end;

  {$JAVA 'java/net/InetSocketAddress'}
  JInetSocketAddress = class(JSocketAddress)
  public
    { a host's name looked up }
    constructor Create(Host: string; Port: Integer); overload;
    constructor Create(Addr: JInetAddress; Port: Integer); overload;
    { every address of this device }
    constructor Create(Port: Integer); overload;
    function isUnresolved: Boolean;
  end;

  {$JAVA 'java/net/Socket'}
  JSocket = class(JObject)
  public
    constructor Create;
    procedure bind(Local: JSocketAddress);
    { Timeout in milliseconds, 0: none }
    procedure connect(Remote: JSocketAddress; Timeout: Integer);
    function getInputStream: JInputStream;
    function getOutputStream: JOutputStream;
    procedure close;
    function isConnected: Boolean;
    function isClosed: Boolean;
    function getInetAddress: JInetAddress;
    function getPort: Integer;
    function getLocalAddress: JInetAddress;
    function getLocalPort: Integer;
    procedure setTcpNoDelay(On: Boolean);
    procedure setSoTimeout(Millis: Integer);
    procedure shutdownOutput;
  end;

  {$JAVA 'java/net/ServerSocket'}
  JServerSocket = class(JObject)
  public
    constructor Create;
    procedure setReuseAddress(On: Boolean);
    procedure bind(Local: JSocketAddress; Backlog: Integer);
    function accept: JSocket;
    procedure close;
    function getLocalPort: Integer;
    procedure setSoTimeout(Millis: Integer);
  end;

  {$JAVA 'java/net/DatagramPacket'}
  JDatagramPacket = class(JObject)
  public
    constructor Create(Buf: TBytes; Len: Integer); overload;
    constructor Create(Buf: TBytes; Off, Len: Integer; Addr: JInetAddress; Port: Integer); overload;
    function getLength: Integer;
    function getAddress: JInetAddress;
    function getPort: Integer;
    procedure setLength(Len: Integer);
  end;

  {$JAVA 'java/net/DatagramSocket'}
  JDatagramSocket = class(JObject)
  public
    { bound to Local; nil: not bound yet }
    constructor Create(Local: JSocketAddress);
    procedure setReuseAddress(On: Boolean);
    procedure bind(Local: JSocketAddress);
    procedure setBroadcast(On: Boolean);
    procedure send(P: JDatagramPacket);
    procedure receive(P: JDatagramPacket);
    procedure setSoTimeout(Millis: Integer);
    procedure close;
    function getLocalPort: Integer;
  end;

  {$JAVA 'java/util/Enumeration'}
  JEnumeration = interface
    function hasMoreElements: Boolean;
    function nextElement: JObject;
  end;

  {$JAVA 'java/net/NetworkInterface'}
  JNetworkInterface = class(JObject)
  public
    class function getNetworkInterfaces: JEnumeration;
    function getInetAddresses: JEnumeration;
    function isLoopback: Boolean;
    function isUp: Boolean;
  end;

  { HTTP and HTTPS, which Indy's TIdHTTP runs on: Android's own client, its TLS, its certificates }
  {$JAVA 'javax/net/ssl/SSLException'}
  JSSLException = class(JIOException)
  end;

  {$JAVA 'javax/net/ssl/SSLParameters'}
  JSSLParameters = class(JObject)
  public
    { 'HTTPS': the server's certificate checked against the host's name }
    procedure setEndpointIdentificationAlgorithm(Name: string);
  end;

  {$JAVA 'javax/net/ssl/SSLSocket'}
  JSSLSocket = class(JSocket)
  public
    procedure startHandshake;
    function getSSLParameters: JSSLParameters;
    procedure setSSLParameters(Params: JSSLParameters);
  end;

  {$JAVA 'javax/net/SocketFactory'}
  JSocketFactory = class(JObject)
  end;

  {$JAVA 'javax/net/ssl/SSLSocketFactory'}
  JSSLSocketFactory = class(JSocketFactory)
  public
    class function getDefault: JSocketFactory;
    { TLS over the connected Plain to Host's Port; AutoClose: closing it closes Plain }
    function createSocket(Plain: JSocket; Host: string; Port: Integer; AutoClose: Boolean): JSocket;
  end;

  {$JAVA 'java/net/Proxy$Type'}
  JProxyType = class(JObject)
  public
    class function valueOf(Name: string): JProxyType;
  end;

  {$JAVA 'java/net/Proxy'}
  JProxy = class(JObject)
  public
    constructor Create(Kind: JProxyType; Addr: JSocketAddress);
  end;

  {$JAVA 'java/net/URLConnection'}
  JURLConnection = class(JObject)
  public
    procedure setConnectTimeout(Millis: Integer);
    procedure setReadTimeout(Millis: Integer);
    procedure setDoOutput(On: Boolean);
    procedure setUseCaches(On: Boolean);
    procedure setRequestProperty(Key, Value: string);
    procedure addRequestProperty(Key, Value: string);
    function getOutputStream: JOutputStream;
    function getInputStream: JInputStream;
    { the response's header Index: 0 the status line (no key); '' past the last }
    function getHeaderFieldKey(Index: Integer): string;
    function getHeaderField(Index: Integer): string;
  end;

  {$JAVA 'java/net/HttpURLConnection'}
  JHttpURLConnection = class(JURLConnection)
  public
    procedure setRequestMethod(Method: string);
    procedure setInstanceFollowRedirects(On: Boolean);
    procedure setFixedLengthStreamingMode(Length: Integer);
    function getResponseCode: Integer;
    function getResponseMessage: string;
    { the body of an error's response (nil: none) }
    function getErrorStream: JInputStream;
    procedure disconnect;
  end;

  {$JAVA 'java/net/URL'}
  JURL = class(JObject)
  public
    constructor Create(Spec: string);
    function openConnection: JURLConnection; overload;
    function openConnection(Through: JProxy): JURLConnection; overload;
  end;

  {$JAVA 'java/net/CookieHandler'}
  JCookieHandler = class(JObject)
  public
    class function getDefault: JCookieHandler;
    class procedure setDefault(Handler: JCookieHandler);
  end;

  {$JAVA 'java/net/CookieManager'}
  JCookieManager = class(JCookieHandler)
  public
    constructor Create;
  end;

  {$JAVA 'java/net/URLEncoder'}
  JURLEncoder = class(JObject)
  public
    class function encode(S, Charset: string): string;
  end;

  {$JAVA 'java/net/URLDecoder'}
  JURLDecoder = class(JObject)
  public
    class function decode(S, Charset: string): string;
  end;

  {$JAVA 'android/util/Base64'}
  JBase64 = class(JObject)
  public
    { Flags: 2 (NO_WRAP) one line }
    class function encodeToString(Input: TBytes; Flags: Integer): string;
    class function decode(S: string; Flags: Integer): TBytes;
  end;

  {$JAVA 'android/os/StrictMode$ThreadPolicy'}
  JThreadPolicy = class(JObject)
  end;

  {$JAVA 'android/os/StrictMode$ThreadPolicy$Builder'}
  JThreadPolicyBuilder = class(JObject)
  public
    constructor Create;
    function permitAll: JThreadPolicyBuilder;
    function build: JThreadPolicy;
  end;

  { what a thread may do: AndroidNet lets the main thread write to a socket, as a Delphi program does }
  {$JAVA 'android/os/StrictMode'}
  JStrictMode = class(JObject)
  public
    class procedure setThreadPolicy(Policy: JThreadPolicy);
  end;

  {$JAVA 'java/util/List'}
  JList = interface
  end;

  {$JAVA 'java/util/ArrayList'}
  JArrayList = class(JObject, JList)
  public
    constructor Create;
    function add(O: JObject): Boolean;
    procedure clear;
    function size: Integer;
    function get(Index: Integer): JObject;
  end;
  { java/io/File and java/io/RandomAccessFile: System's JFile and JRandomAccessFile (its files) }

  {$JAVA 'android/os/Parcelable'}
  JParcelable = interface
  end;

  {$JAVA 'android/net/Uri'}
  JUri = class(JObject, JParcelable)
  public
    class function parse(S: string): JUri;
  end;

  TJStringArray = array of string;

  {$JAVA 'android/database/Cursor'}
  JCursor = interface
    function moveToNext: Boolean;
    function getColumnCount: Integer;
    function getColumnName(I: Integer): string;
    function getType(I: Integer): Integer;
    function getLong(I: Integer): Int64;
    function getDouble(I: Integer): Double;
    function getString(I: Integer): string;
    function getBlob(I: Integer): TBytes;
    { the column Name's index (-1: none), the first row }
    function getColumnIndex(Name: string): Integer;
    function moveToFirst: Boolean;
    procedure close;
  end;

  {$JAVA 'android/content/ClipData$Item'}
  JClipDataItem = class(JObject)
  public
    function coerceToText(Ctx: JContext): JCharSequence;
    function getUri: JUri;
  end;

  {$JAVA 'android/content/ClipData'}
  JClipData = class(JObject)
  public
    class function newPlainText(LabelText, Text: JCharSequence): JClipData;
    function getItemCount: Integer;
    function getItemAt(Index: Integer): JClipDataItem;
  end;

  {$JAVA 'android/os/Bundle'}
  JBundle = class(JObject)
  end;

  {$JAVA 'android/content/ComponentName'}
  JComponentName = class(JObject)
  end;

  {$JAVA 'android/app/Notification'}
  JNotification = class(JObject, JParcelable)
  end;

  {$JAVA 'android/content/Intent'}
  JIntent = class(JObject, JParcelable)
  public
    constructor Create(Action: string); overload;
    constructor Create(Action: string; Data: JUri); overload;
    { an intent of the program's own class Cls - a service's }
    constructor Create(Ctx: JContext; Cls: JClass); overload;
    function putExtra(Name: string; Value: string): JIntent; overload;
    function putExtra(Name: string; Value: JParcelable): JIntent; overload;
    function putExtra(Name: string; Value: Boolean): JIntent; overload;
    function putExtra(Name: string; Value: TJStringArray): JIntent; overload;
    { the documents of a choice of several (nil: one, getData's) }
    function getClipData: JClipData;
    function setType(MimeType: string): JIntent;
    function addCategory(Category: string): JIntent;
    function addFlags(Flags: Integer): JIntent;
    function getData: JUri;
    function getAction: string;
    { an extra's value (nil, '': none) - a share's text, subject, document or documents }
    function getStringExtra(Name: string): string;
    function getParcelableExtra(Name: string): JParcelable;
    function getParcelableArrayListExtra(Name: string): JArrayList;
    { the system's sheet that lets the user choose an app for Target }
    class function createChooser(Target: JIntent; Title: JCharSequence): JIntent;
  end;

  {$JAVA 'android/content/ContentValues'}
  JContentValues = class(JObject)
  public
    constructor Create;
    procedure put(Key, Value: string);
  end;

  {$JAVA 'android/content/ContentResolver'}
  JContentResolver = class(JObject)
  public
    function openInputStream(Uri: JUri): JInputStream;
    { Mode 'w', 'wt' (truncated), 'wa' (appended) }
    function openOutputStream(Uri: JUri; Mode: string): JOutputStream; overload;
    { Projection's columns of the rows Selection chooses (nil: Uri's) }
    function query(Uri: JUri; Projection: TJStringArray; Selection: JString; Args: TJStringArray; SortOrder: JString): JCursor;
    function insert(Uri: JUri; Values: JContentValues): JUri;
    { the entries Where selects (nil: Uri's own) }
    function delete(Uri: JUri; Where: JString; Args: TJStringArray): Integer;
  end;

  {$JAVA 'android/content/pm/ApplicationInfo'}
  JApplicationInfo = class(JObject)
  public
    { the program's launcher icon's resource }
    icon: Integer;
    { FLAG_DEBUGGABLE (2) ... }
    flags: Integer;
  end;

  {$JAVA 'java/lang/ClassLoader'}
  JClassLoader = class(JObject)
  public
    { the class of the Java name Name ('a.b.C'), the parent's first }
    function loadClass(Name: string): JClass;
  end;

  {$JAVA 'dalvik/system/DexClassLoader'}
  JDexClassLoader = class(JClassLoader)
  public
    { the classes of the DEX or APK files of DexPath (read only on Android 14 and later) over Parent's; Optimized: a
      folder of the program's own (Android 7 uses it), Libraries the native libraries' folders }
    constructor Create(DexPath, Optimized, Libraries: string; Parent: JClassLoader);
  end;

  {$JAVA 'android/content/pm/PackageManager'}
  JPackageManager = class(JObject)
  public
    function getLaunchIntentForPackage(Name: string): JIntent;
  end;

  {$JAVA 'android/content/Context'}
  JContext = class(JObject)
  public
    function getResources: JResources;
    { the values of the theme's attributes Attrs (android.R.attr's ids); of the style ResId }
    function obtainStyledAttributes(Attrs: TIntegerDynArray): JTypedArray; overload;
    function obtainStyledAttributes(ResId: Integer; Attrs: TIntegerDynArray): JTypedArray; overload;
    { a colour resource's colour (Android 6 and later) }
    function getColor(Id: Integer): Integer;
    function getFilesDir: JFile;
    function getCacheDir: JFile;
    function getCodeCacheDir: JFile;
    function getClassLoader: JClassLoader;
    function getAssets: JAssetManager;
    { one of the system's services by its name ('vibrator', 'clipboard', 'location' ...) }
    function getSystemService(Name: string): JObject;
    function getContentResolver: JContentResolver;
    function getPackageName: string;
    function getPackageManager: JPackageManager;
    function getApplicationInfo: JApplicationInfo;
    { 0: granted (PackageManager.PERMISSION_GRANTED), -1 denied }
    function checkSelfPermission(Permission: string): Integer;
    { a service of the program started in the foreground (Android 8 and later), stopped }
    function startForegroundService(Service: JIntent): JComponentName;
    function stopService(Service: JIntent): Boolean;
  end;

  {$JAVA 'android/util/DisplayMetrics'}
  JDisplayMetrics = class(JObject)
  public
    widthPixels: Integer;
    heightPixels: Integer;
    density: Single;
  end;

  {$JAVA 'android/content/res/Configuration'}
  JConfiguration = class(JObject)
  public
    { UI_MODE_NIGHT_MASK of it: UI_MODE_NIGHT_YES in the dark theme }
    uiMode: Integer;
  end;

  {$JAVA 'android/content/res/Resources'}
  JResources = class(JObject)
  public
    function getDisplayMetrics: JDisplayMetrics;
    function getConfiguration: JConfiguration;
    function getIdentifier(Name, DefType, DefPackage: string): Integer;
  end;

  { the top app bar: the form's caption, its menu }
  {$JAVA 'android/app/ActionBar'}
  JActionBar = class(JObject)
  public
    procedure setBackgroundDrawable(D: JDrawable);
    procedure setSubtitle(Subtitle: JCharSequence);
    procedure setElevation(Elevation: Single);
    procedure setDisplayHomeAsUpEnabled(Show: Boolean);
    procedure setHomeAsUpIndicator(Indicator: JDrawable);
    { a context in the bar's own theme: its title's colour }
    function getThemedContext: JContext;
    function getElevation: Single;
    { a view of the program's in the bar - a centred title - in place of its own title (DisplayShowCustom, DisplayShowTitle) }
    procedure setCustomView(V: JView; Params: JActionBarLayoutParams);
    procedure setDisplayShowCustomEnabled(Show: Boolean);
    procedure setDisplayShowTitleEnabled(Show: Boolean);
    procedure show;
    procedure hide;
  end;

  {$JAVA 'android/text/SpannableString'}
  JSpannableString = class(JObject, JCharSequence)
  public
    constructor Create(Source: JCharSequence);
    procedure setSpan(What: JObject; Start, Stop, Flags: Integer);
  end;

  {$JAVA 'android/app/Activity'}
  JActivity = class(JContext)
  public
    procedure setContentView(V: JView);
    procedure setTitle(Title: JCharSequence);
    { the theme of the views made from now on - the window's before its content is set }
    procedure setTheme(ResId: Integer);
    { the activity made again: Android ends this one and makes a new one (in the theme it now has) }
    procedure recreate;
    procedure finish;
    procedure invalidateOptionsMenu;
    function findViewById(Id: Integer): JView;
    function getCurrentFocus: JView;
    procedure startActivity(Intent: JIntent);
    { the activity's answer comes to the program's onActivityResult with RequestCode (System's _ActivityResult) }
    procedure startActivityForResult(Intent: JIntent; RequestCode: Integer);
    { the user's answer comes to onRequestPermissionsResult (System's _PermissionsResult) }
    procedure requestPermissions(Permissions: TJStringArray; RequestCode: Integer);
    { the activity's top app bar (nil: none) }
    function getActionBar: JActionBar;
    { the intent that started the activity, or brought it back (onNewIntent's) }
    function getIntent: JIntent;
  end;

  {$JAVA 'android/view/View$OnClickListener'}
  JOnClickListener = interface
    procedure onClick(V: JView);
  end;

  {$JAVA 'android/view/View$OnFocusChangeListener'}
  JOnFocusChangeListener = interface
    procedure onFocusChange(V: JView; HasFocus: Boolean);
  end;

  {$JAVA 'android/view/ViewTreeObserver$OnGlobalLayoutListener'}
  JOnGlobalLayoutListener = interface
    procedure onGlobalLayout;
  end;

  {$JAVA 'android/view/ViewTreeObserver'}
  JViewTreeObserver = class(JObject)
  public
    procedure addOnGlobalLayoutListener(L: JOnGlobalLayoutListener);
  end;

  {$JAVA 'android/widget/AdapterView$OnItemClickListener'}
  JOnItemClickListener = interface
    procedure onItemClick(Parent: JAdapterView; V: JView; Position: Integer; Id: Int64);
  end;

  {$JAVA 'android/widget/AdapterView$OnItemSelectedListener'}
  JOnItemSelectedListener = interface
    procedure onItemSelected(Parent: JAdapterView; V: JView; Position: Integer; Id: Int64);
    procedure onNothingSelected(Parent: JAdapterView);
  end;

  {$JAVA 'android/widget/ListAdapter'}
  JListAdapter = interface
  end;

  {$JAVA 'android/widget/SpinnerAdapter'}
  JSpinnerAdapter = interface
  end;

  {$JAVA 'android/widget/ArrayAdapter'}
  JArrayAdapter = class(JObject, JListAdapter, JSpinnerAdapter)
  public
    constructor Create(Ctx: JContext; Resource: Integer; Objects: JList);
    procedure setDropDownViewResource(Resource: Integer);
    procedure notifyDataSetChanged;
  end;

  {$JAVA 'android/graphics/Paint$Style'}
  JPaintStyle = class(JObject)
  public
    class function valueOf(Name: string): JPaintStyle;
  end;

  {$JAVA 'android/graphics/Paint$Cap'}
  JPaintCap = class(JObject)
  public
    class function valueOf(Name: string): JPaintCap;
  end;

  {$JAVA 'android/graphics/Paint$Join'}
  JPaintJoin = class(JObject)
  public
    class function valueOf(Name: string): JPaintJoin;
  end;

  {$JAVA 'android/graphics/Typeface'}
  JTypeface = class(JObject)
  public
    { FamilyName's face (an unknown one: the default's) in Style: 0 normal, 1 bold, 2 italic, 3 both }
    class function create(FamilyName: string; Style: Integer): JTypeface;
  end;

  {$JAVA 'android/graphics/PathEffect'}
  JPathEffect = class(JObject)
  end;

  { a line drawn in dashes: Intervals' lengths on, off, on, off ... }
  {$JAVA 'android/graphics/DashPathEffect'}
  JDashPathEffect = class(JPathEffect)
  public
    constructor Create(Intervals: TSingleDynArray; Phase: Single);
  end;

  {$JAVA 'android/graphics/Path$FillType'}
  JPathFillType = class(JObject)
  public
    class function valueOf(Name: string): JPathFillType;
  end;

  {$JAVA 'android/graphics/Bitmap$Config'}
  JBitmapConfig = class(JObject)
  public
    class function valueOf(Name: string): JBitmapConfig;
  end;

  {$JAVA 'android/graphics/Matrix'}
  JMatrix = class(JObject)
  public
    constructor Create;
    procedure setScale(SX, SY: Single);
    function postTranslate(DX, DY: Single): Boolean;
    function postRotate(Degrees: Single): Boolean;
  end;

  {$JAVA 'android/graphics/Rect'}
  JRect = class(JObject)
  public
    left: Integer;
    top: Integer;
    right: Integer;
    bottom: Integer;
    constructor Create(ALeft, ATop, ARight, ABottom: Integer);
  end;

  {$JAVA 'android/graphics/Paint$FontMetricsInt'}
  JFontMetricsInt = class(JObject)
  public
    { from the baseline: Ascent above it (negative), Descent below it }
    ascent: Integer;
    descent: Integer;
  end;

  {$JAVA 'android/graphics/Paint'}
  JPaint = class(JObject)
  public
    constructor Create(Flags: Integer);
    procedure setColor(Color: Integer);
    procedure setStyle(Style: JPaintStyle);
    procedure setStrokeWidth(Width: Single);
    procedure setStrokeCap(Cap: JPaintCap);
    procedure setStrokeJoin(Join: JPaintJoin);
    procedure setAntiAlias(AntiAlias: Boolean);
    procedure setTextSize(Size: Single);
    function measureText(Text: string): Single;
    function ascent: Single;
    function descent: Single;
    function setTypeface(T: JTypeface): JTypeface;
    function setPathEffect(E: JPathEffect): JPathEffect;
    procedure setUnderlineText(Value: Boolean);
    procedure setStrikeThruText(Value: Boolean);
    procedure setFakeBoldText(Value: Boolean);
    { 0 .. 255: what the paint draws, a bitmap too, at that opacity }
    procedure setAlpha(Alpha: Integer);
    { a bitmap drawn larger or smaller smoothed }
    procedure setFilterBitmap(Filter: Boolean);
    { the font's whole-pixel metrics, as a text view lays its lines out by them }
    function getFontMetricsInt: JFontMetricsInt;
    { the ink of Text's Start .. Stop - 1 drawn at 0, 0 (its baseline), into Bounds }
    procedure getTextBounds(Text: string; Start, Stop: Integer; Bounds: JRect);
  end;

  {$JAVA 'android/text/TextPaint'}
  JTextPaint = class(JPaint)
  end;

  {$JAVA 'android/graphics/Path'}
  JPath = class(JObject)
  public
    constructor Create;
    procedure moveTo(X, Y: Single);
    procedure lineTo(X, Y: Single);
    procedure close;
    { an arc of the oval in the rectangle, from StartAngle (degrees, clockwise from 3 o'clock) through SweepAngle }
    procedure arcTo(Left, Top, Right, Bottom, StartAngle, SweepAngle: Single; ForceMoveTo: Boolean);
    procedure setFillType(T: JPathFillType);
  end;

  {$JAVA 'android/graphics/ColorFilter'}
  JColorFilter = class(JObject)
  end;

  {$JAVA 'android/graphics/Canvas'}
  JCanvas = class(JObject)
  public
    { a canvas that draws on a mutable bitmap }
    constructor Create(B: JBitmap);
    procedure drawRoundRect(Left, Top, Right, Bottom, Rx, Ry: Single; Paint: JPaint);
    procedure drawCircle(Cx, Cy, Radius: Single; Paint: JPaint);
    procedure drawPath(Path: JPath; Paint: JPaint);
    procedure drawLine(StartX, StartY, StopX, StopY: Single; Paint: JPaint);
    procedure drawRect(Left, Top, Right, Bottom: Single; Paint: JPaint);
    procedure drawOval(Left, Top, Right, Bottom: Single; Paint: JPaint);
    procedure drawText(Text: string; X, Y: Single; Paint: JPaint);
    { Src's part (nil: all of it) stretched into Dst }
    procedure drawBitmap(B: JBitmap; Src, Dst: JRect; Paint: JPaint);
    function save: Integer;
    procedure restore;
    procedure scale(SX, SY: Single);
    function clipRect(Left, Top, Right, Bottom: Single): Boolean;
    procedure translate(Dx, Dy: Single);
  end;

  { a drawable; a class of the program derived from it draws itself (draw) and answers the other three }
  {$JAVA 'android/graphics/drawable/Drawable'}
  JDrawable = class(JObject)
  public
    constructor Create;
    procedure setBounds(Left, Top, Right, Bottom: Integer);
    function getBounds: JRect;
    procedure invalidateSelf;
    procedure draw(Canvas: JCanvas);
    procedure setAlpha(Alpha: Integer);
    procedure setColorFilter(Filter: JColorFilter);
    function getOpacity: Integer;
    { its own size (-1: none) - a drawable of a Pascal class may give one }
    function getIntrinsicWidth: Integer;
    function getIntrinsicHeight: Integer;
  end;

  {$JAVA 'android/graphics/drawable/ColorDrawable'}
  JColorDrawable = class(JDrawable)
  public
    constructor Create(Color: Integer);
  end;

  {$JAVA 'android/graphics/drawable/GradientDrawable'}
  JGradientDrawable = class(JDrawable)
  public
    constructor Create;
    procedure setColor(Color: Integer);
    procedure setStroke(Width, Color: Integer);
    procedure setCornerRadius(Radius: Single);
    procedure setShape(Shape: Integer);
    procedure setSize(Width, Height: Integer);
  end;

  { a drawable per state of its view: the first whose states the view has (an empty list: any) }
  {$JAVA 'android/graphics/drawable/StateListDrawable'}
  JStateListDrawable = class(JDrawable)
  public
    constructor Create;
    procedure addState(StateSet: TIntegerDynArray; D: JDrawable);
  end;

  {$JAVA 'android/content/res/ColorStateList'}
  JColorStateList = class(JObject)
  public
    class function valueOf(Color: Integer): JColorStateList;
  end;

  {$JAVA 'android/graphics/drawable/RippleDrawable'}
  JRippleDrawable = class(JDrawable)
  public
    constructor Create(Color: JColorStateList; Content, Mask: JDrawable);
  end;

  {$JAVA 'android/graphics/Bitmap'}
  JBitmap = class(JObject)
  public
    function getWidth: Integer;
    function getHeight: Integer;
    class function createScaledBitmap(Src: JBitmap; W, H: Integer; Filter: Boolean): JBitmap;
    class function createBitmap(W, H: Integer; Config: JBitmapConfig): JBitmap; overload;
    { the part X, Y, W, H of Src transformed by M (a photo turned upright) }
    class function createBitmap(Src: JBitmap; X, Y, W, H: Integer; M: JMatrix; Filter: Boolean): JBitmap; overload;
    function getPixel(X, Y: Integer): Integer;
    procedure setPixel(X, Y, Color: Integer);
    function isMutable: Boolean;
    function copy(Config: JBitmapConfig; Mutable: Boolean): JBitmap;
    procedure eraseColor(Color: Integer);
    { the picture written to S as Format ('PNG', 'JPEG', 'WEBP' of Bitmap.CompressFormat) }
    function compress(Format: JBitmapCompressFormat; Quality: Integer; S: JOutputStream): Boolean;
  end;

  {$JAVA 'android/graphics/Bitmap$CompressFormat'}
  JBitmapCompressFormat = class(JObject)
  public
    class function valueOf(Name: string): JBitmapCompressFormat;
  end;

  {$JAVA 'java/io/ByteArrayOutputStream'}
  JByteArrayOutputStream = class(JOutputStream)
  public
    constructor Create;
    function toByteArray: TBytes;
  end;

  { how BitmapFactory reads a picture: its size only (inJustDecodeBounds), or every inSampleSize-th pixel }
  {$JAVA 'android/graphics/BitmapFactory$Options'}
  JBitmapFactoryOptions = class(JObject)
  public
    inJustDecodeBounds: Boolean;
    inSampleSize: Integer;
    outWidth: Integer;
    outHeight: Integer;
    constructor Create;
  end;

  {$JAVA 'android/graphics/BitmapFactory'}
  JBitmapFactory = class(JObject)
  public
    class function decodeStream(S: JInputStream): JBitmap; overload;
    class function decodeStream(S: JInputStream; OutPadding: JRect; Opts: JBitmapFactoryOptions): JBitmap; overload;
    class function decodeFile(Path: string): JBitmap;
    class function decodeByteArray(Data: TBytes; Off, Len: Integer): JBitmap;
  end;

  {$JAVA 'android/content/res/AssetManager'}
  JAssetManager = class(JObject)
  public
    function open(Name: string): JInputStream;
  end;

  {$JAVA 'android/content/res/TypedArray'}
  JTypedArray = class(JObject)
  public
    function getColor(Index, DefValue: Integer): Integer;
    function getResourceId(Index, DefValue: Integer): Integer;
    function getDrawable(Index: Integer): JDrawable;
    procedure recycle;
  end;

  {$JAVA 'android/app/ActionBar$LayoutParams'}
  JActionBarLayoutParams = class(JObject)
  public
    constructor Create(Width, Height, Gravity: Integer);
  end;

  {$JAVA 'android/view/MenuItem'}
  JMenuItem = interface
    function getItemId: Integer;
    function setCheckable(Value: Boolean): JMenuItem;
    function setChecked(Value: Boolean): JMenuItem;
    function setEnabled(Value: Boolean): JMenuItem;
    function setIcon(Icon: JDrawable): JMenuItem;
    { on the app bar or in its overflow menu: SHOW_AS_ACTION_NEVER 0, IF_ROOM 1, ALWAYS 2 }
    procedure setShowAsAction(ActionEnum: Integer);
  end;

  {$JAVA 'android/view/SubMenu'}
  JSubMenu = interface
    function add(GroupId, ItemId, Order: Integer; Title: JCharSequence): JMenuItem;
    function getItem: JMenuItem;
  end;

  {$JAVA 'android/view/Menu'}
  JMenu = interface
    function add(GroupId, ItemId, Order: Integer; Title: JCharSequence): JMenuItem;
    function addSubMenu(GroupId, ItemId, Order: Integer; Title: JCharSequence): JSubMenu;
    procedure clear;
    procedure removeItem(Id: Integer);
  end;

  {$JAVA 'android/widget/PopupMenu$OnMenuItemClickListener'}
  JOnMenuItemClickListener = interface
    function onMenuItemClick(Item: JMenuItem): Boolean;
  end;

  {$JAVA 'android/view/View$OnLongClickListener'}
  JOnLongClickListener = interface
    function onLongClick(V: JView): Boolean;
  end;

  {$JAVA 'android/view/ViewParent'}
  JViewParent = interface
    procedure requestDisallowInterceptTouchEvent(Disallow: Boolean);
  end;

  { a touch: its action (MotionEvent's ACTION_DOWN 0, UP 1, MOVE 2, CANCEL 3) and place in its view's pixels }
  {$JAVA 'android/view/MotionEvent'}
  JMotionEvent = class(JObject)
  public
    function getActionMasked: Integer;
    function getX: Single;
    function getY: Single;
    { on the screen, in its pixels }
    function getRawX: Single;
    function getRawY: Single;
    { ACTION_CANCEL 3: the views that had the touch told it is taken from them }
    procedure setAction(Action: Integer);
  end;

  {$JAVA 'android/view/View$OnTouchListener'}
  JOnTouchListener = interface
    function onTouch(V: JView; E: JMotionEvent): Boolean;
  end;

  { a key: its action (ACTION_DOWN 0, UP 1), Android's key code, the shift keys held (META_SHIFT_ON 1, META_ALT_ON 2,
    META_CTRL_ON $1000) and its character (0: none) }
  {$JAVA 'android/view/KeyEvent'}
  JKeyEvent = class(JObject)
  public
    { a copy of Origin, which Android may reuse once its dispatch is over }
    constructor Create(Origin: JKeyEvent);
    function getAction: Integer;
    function getKeyCode: Integer;
    function getMetaState: Integer;
    function getUnicodeChar: Integer;
  end;

  {$JAVA 'android/text/Spanned'}
  JSpanned = interface(JCharSequence)
  end;

  {$JAVA 'android/text/Editable'}
  JEditable = interface(JCharSequence)
    function replace(Start, Stop: Integer; Text: JCharSequence): JEditable;
    procedure setSpan(What: JObject; Start, Stop, Flags: Integer);
    procedure removeSpan(What: JObject);
  end;

  {$JAVA 'android/text/style/BackgroundColorSpan'}
  JBackgroundColorSpan = class(JObject)
  public
    constructor Create(Color: Integer);
  end;

  { the spans of a rich edit's text: its colour, its style (1 bold, 2 italic, 3 both), underlined, struck out, its size in
    pixels, its font's family }
  {$JAVA 'android/text/style/ForegroundColorSpan'}
  JForegroundColorSpan = class(JObject)
  public
    constructor Create(Color: Integer);
  end;

  {$JAVA 'android/text/style/StyleSpan'}
  JStyleSpan = class(JObject)
  public
    constructor Create(Style: Integer);
  end;

  {$JAVA 'android/text/style/UnderlineSpan'}
  JUnderlineSpan = class(JObject)
  public
    constructor Create;
  end;

  {$JAVA 'android/text/style/StrikethroughSpan'}
  JStrikethroughSpan = class(JObject)
  public
    constructor Create;
  end;

  {$JAVA 'android/text/style/AbsoluteSizeSpan'}
  JAbsoluteSizeSpan = class(JObject)
  public
    constructor Create(Size: Integer);
  end;

  {$JAVA 'android/text/style/TypefaceSpan'}
  JTypefaceSpan = class(JObject)
  public
    constructor Create(Family: string);
  end;

  {$JAVA 'android/text/TextWatcher'}
  JTextWatcher = interface
    procedure beforeTextChanged(S: JCharSequence; Start, Count, After: Integer);
    procedure onTextChanged(S: JCharSequence; Start, Before, Count: Integer);
    procedure afterTextChanged(S: JEditable);
  end;

  { what replaces Source's Start .. Stop - 1 put over Dest's DStart .. DEnd - 1 (nil: Source's part as it is) }
  {$JAVA 'android/text/InputFilter'}
  JInputFilter = interface
    function filter(Source: JCharSequence; Start, Stop: Integer; Dest: JSpanned; DStart, DEnd: Integer): JCharSequence;
  end;
  TInputFilterArray = array of JInputFilter;


  {$JAVA 'android/os/Handler'}
  JHandler = class(JObject)
  public
    constructor Create;
    function post(R: JRunnable): Boolean;
    function postDelayed(R: JRunnable; DelayMillis: Int64): Boolean;
    procedure removeCallbacks(R: JRunnable);
  end;

  {$JAVA 'android/widget/PopupMenu'}
  JPopupMenu = class(JObject)
  public
    constructor Create(Ctx: JContext; Anchor: JView);
    function getMenu: JMenu;
    procedure setOnMenuItemClickListener(L: JOnMenuItemClickListener);
    { Android 10 and later: the items' icons shown }
    procedure setForceShowIcon(Show: Boolean);
    procedure show;
  end;

  {$JAVA 'android/view/ViewGroup$LayoutParams'}
  JLayoutParams = class(JObject)
  public
    width: Integer;
    height: Integer;
    { MATCH_PARENT -1, WRAP_CONTENT -2, else pixels }
    constructor Create(AWidth, AHeight: Integer);
  end;

  {$JAVA 'android/view/ViewGroup$MarginLayoutParams'}
  JMarginLayoutParams = class(JLayoutParams)
  public
    leftMargin: Integer;
    topMargin: Integer;
  end;

  {$JAVA 'android/widget/FrameLayout$LayoutParams'}
  JFrameLayoutParams = class(JMarginLayoutParams)
  public
    constructor Create(Width, Height: Integer);
  end;

  {$JAVA 'android/view/View'}
  JView = class(JObject)
  public
    constructor Create(Ctx: JContext);
    procedure setLayoutParams(Params: JLayoutParams);
    procedure setVisibility(Visibility: Integer);
    procedure setEnabled(Enabled: Boolean);
    procedure setBackgroundColor(Color: Integer);
    procedure setOnClickListener(L: JOnClickListener);
    procedure setOnFocusChangeListener(L: JOnFocusChangeListener);
    procedure setOnLongClickListener(L: JOnLongClickListener);
    procedure setTooltipText(Text: JCharSequence);
    procedure setPadding(Left, Top, Right, Bottom: Integer);
    procedure setFitsSystemWindows(Fits: Boolean);
    function getContext: JContext;
    function getParent: JViewParent;
    procedure invalidate;
    { what the view draws itself, on the canvas Android gives it - a class of the program's overrides it }
    procedure onDraw(Canvas: JCanvas);
    procedure setWillNotDraw(WillNotDraw: Boolean);
    procedure setOnTouchListener(L: JOnTouchListener);
    function isClickable: Boolean;
    function isLongClickable: Boolean;
    { a key on its way to the focused view inside, before the keyboard's input method has it (True: taken) }
    function dispatchKeyEventPreIme(E: JKeyEvent): Boolean;
    function getViewTreeObserver: JViewTreeObserver;
    function getWidth: Integer;
    function getHeight: Integer;
    function getPaddingLeft: Integer;
    function getPaddingRight: Integer;
    function getPaddingTop: Integer;
    function getPaddingBottom: Integer;
    procedure setBackground(D: JDrawable);
    function getBackground: JDrawable;
    { measured as its parent measures it: the specs a size or'ed with a mode (MEASURE_EXACTLY, MEASURE_UNSPECIFIED) }
    procedure measure(WidthSpec, HeightSpec: Integer);
    function getMeasuredHeight: Integer;
    function getMinimumHeight: Integer;
    { its place in the drawing order above its siblings (and their elevation), in pixels }
    procedure setTranslationX(X: Single);
    { JRects of the view where the system's gestures - Back's swipe from the edge - give way to the program's (Android 10
      and later; at most 200 dp of each edge) }
    procedure setSystemGestureExclusionRects(Rects: JList);
    procedure setTranslationZ(Z: Single);
    { the view's top left corner on the screen, in the screen's pixels, into Loc[0], Loc[1] }
    procedure getLocationOnScreen(Loc: TIntegerDynArray);
    { its content scrolled to L, T from OldL, OldT - a class of the program's overrides it }
    procedure onScrollChanged(L, T, OldL, OldT: Integer);
    function getScrollY: Integer;
    { drawn and touched Y pixels below its place }
    procedure setTranslationY(Y: Single);
    { drawn over its siblings, the first of them to be touched }
    procedure bringToFront;
    { a key to the view and the views inside it, as Android gives it after the input method (True: taken) }
    function dispatchKeyEvent(E: JKeyEvent): Boolean;
    { the view the focus goes to from this one in Direction (FOCUS_*; nil: none) }
    function focusSearch(Direction: Integer): JView;
    function requestFocus: Boolean;
    function isFocused: Boolean;
    function isFocusable: Boolean;
  end;

  {$JAVA 'android/view/ViewGroup'}
  JViewGroup = class(JView)
  public
    procedure addView(Child: JView); overload;
    procedure addView(Child: JView; Params: JLayoutParams); overload;
    procedure removeView(Child: JView);
    procedure removeAllViews;
  end;

  {$JAVA 'android/widget/FrameLayout'}
  JFrameLayout = class(JViewGroup)
  public
    constructor Create(Ctx: JContext);
  end;

  {$JAVA 'android/widget/ScrollView'}
  JScrollView = class(JFrameLayout)
  public
    constructor Create(Ctx: JContext);
  end;

  {$JAVA 'android/widget/HorizontalScrollView'}
  JHorizontalScrollView = class(JFrameLayout)
  public
    constructor Create(Ctx: JContext);
  end;

  { the keyboard's action key (Done, Search ...) in a text view: ActionId EditorInfo's IME_ACTION_..., E the key's event (nil from a soft keyboard); True: taken }
  {$JAVA 'android/widget/TextView$OnEditorActionListener'}
  JOnEditorActionListener = interface
    function onEditorAction(V: JTextView; ActionId: Integer; E: JKeyEvent): Boolean;
  end;

  {$JAVA 'android/widget/TextView'}
  JTextView = class(JView)
  public
    constructor Create(Ctx: JContext);
    procedure setText(Text: JCharSequence);
    function getText: JCharSequence;
    procedure setTextSize(AUnit: Integer; Size: Single);
    procedure setTextColor(Color: Integer);
    { a style's text appearance (Android 6 and later) }
    procedure setTextAppearance(ResId: Integer);
    procedure setGravity(Gravity: Integer);
    procedure setSingleLine(Single_: Boolean);
    procedure setAllCaps(AllCaps: Boolean);
    procedure setMinHeight(MinHeight: Integer);
    procedure setMinimumHeight(MinHeight: Integer);
    procedure setMinWidth(MinWidth: Integer);
    procedure setMinimumWidth(MinWidth: Integer);
    procedure setIncludeFontPadding(Include: Boolean);
    { the paint of its text: its size and typeface }
    function getPaint: JTextPaint;
    procedure setCompoundDrawables(Left, Top, Right, Bottom: JDrawable);
    procedure setCompoundDrawablePadding(Pad: Integer);
    function getLineHeight: Integer;
    procedure setLineSpacing(Add, Mult: Single);
    procedure setTypeface(T: JTypeface);
    procedure addTextChangedListener(W: JTextWatcher);
    procedure setFilters(Filters: TInputFilterArray);
    function getSelectionStart: Integer;
    function getSelectionEnd: Integer;
    { the colour Android selects text in }
    function getHighlightColor: Integer;
    { the keyboard's action key: what it shows (Options, EditorInfo's IME_ACTION_...), what it does }
    procedure setImeOptions(Options: Integer);
    procedure setOnEditorActionListener(L: JOnEditorActionListener);
  end;

  {$JAVA 'android/widget/Button'}
  JButton = class(JTextView)
  public
    constructor Create(Ctx: JContext);
  end;

  {$JAVA 'android/widget/EditText'}
  JEditText = class(JTextView)
  public
    constructor Create(Ctx: JContext);
    procedure selectAll;
    procedure setSelection(Index: Integer); overload;
    procedure setSelection(Start, Stop: Integer); overload;
  end;

  { a check box's or radio button's check changed - by a tap or by setChecked }
  {$JAVA 'android/widget/CompoundButton$OnCheckedChangeListener'}
  JOnCheckedChangeListener = interface
    procedure onCheckedChanged(B: JCompoundButton; Checked: Boolean);
  end;

  {$JAVA 'android/widget/CompoundButton'}
  JCompoundButton = class(JButton)
  public
    procedure setChecked(Checked: Boolean);
    function isChecked: Boolean;
    function getButtonDrawable: JDrawable;
    procedure setButtonDrawable(D: JDrawable);
    procedure setOnCheckedChangeListener(L: JOnCheckedChangeListener);
  end;

  {$JAVA 'android/widget/CheckBox'}
  JCheckBox = class(JCompoundButton)
  public
    constructor Create(Ctx: JContext);
  end;

  {$JAVA 'android/widget/RadioButton'}
  JRadioButton = class(JCompoundButton)
  public
    constructor Create(Ctx: JContext);
  end;

  {$JAVA 'android/widget/AdapterView'}
  JAdapterView = class(JViewGroup)
  public
    function getSelectedItemPosition: Integer;
    procedure setSelection(Position: Integer);
  end;

  {$JAVA 'android/widget/ListView'}
  JListView = class(JAdapterView)
  public
    constructor Create(Ctx: JContext);
    procedure setAdapter(A: JListAdapter);
    procedure setChoiceMode(Mode: Integer);
    procedure setItemChecked(Position: Integer; Value: Boolean);
    function getCheckedItemPosition: Integer;
    procedure setOnItemClickListener(L: JOnItemClickListener);
  end;

  {$JAVA 'android/widget/Spinner'}
  JSpinner = class(JAdapterView)
  public
    constructor Create(Ctx: JContext);
    procedure setAdapter(A: JSpinnerAdapter);
    procedure setOnItemSelectedListener(L: JOnItemSelectedListener);
  end;

  {$JAVA 'android/widget/ImageView$ScaleType'}
  JScaleType = class(JObject)
  public
    class function valueOf(Name: string): JScaleType;
  end;

  {$JAVA 'android/widget/ImageView'}
  JImageView = class(JView)
  public
    constructor Create(Ctx: JContext);
    procedure setImageBitmap(B: JBitmap);
    procedure setScaleType(T: JScaleType);
    procedure setImageMatrix(M: JMatrix);
  end;

  {$JAVA 'android/content/DialogInterface'}
  JDialogInterface = interface
    procedure dismiss;
  end;

  { a dialog's button (Which: DIALOG_BUTTON_POSITIVE ...) or item (its index) chosen }
  {$JAVA 'android/content/DialogInterface$OnClickListener'}
  JDialogOnClickListener = interface
    procedure onClick(D: JDialogInterface; Which: Integer);
  end;

  { a key in a dialog's window that its views did not take (Back among them) }
  { a dialog gone - its button chosen, cancelled or dismissed }
  {$JAVA 'android/content/DialogInterface$OnDismissListener'}
  JDialogOnDismissListener = interface
    procedure onDismiss(D: JDialogInterface);
  end;

  {$JAVA 'android/content/DialogInterface$OnKeyListener'}
  JDialogOnKeyListener = interface
    function onKey(D: JDialogInterface; KeyCode: Integer; E: JKeyEvent): Boolean;
  end;

  {$JAVA 'android/view/Window'}
  JWindow = class(JObject)
  public
    procedure setLayout(Width, Height: Integer);
    procedure setBackgroundDrawable(D: JDrawable);
    procedure setSoftInputMode(Mode: Integer);
    procedure addFlags(Flags: Integer);
    procedure clearFlags(Flags: Integer);
  end;

  { a window over the activity's: a floating form's (Forms) }
  {$JAVA 'android/app/Dialog'}
  JDialog = class(JObject)
  public
    constructor Create(Ctx: JContext);
    function requestWindowFeature(FeatureId: Integer): Boolean;
    procedure setContentView(V: JView);
    procedure setCancelable(Flag: Boolean);
    procedure setCanceledOnTouchOutside(Cancel: Boolean);
    procedure setOnKeyListener(L: JDialogOnKeyListener);
    procedure setOnDismissListener(L: JDialogOnDismissListener);
    function getWindow: JWindow;
    function getCurrentFocus: JView;
    procedure show;
    procedure dismiss;
  end;

  {$JAVA 'android/app/AlertDialog'}
  JAlertDialog = class(JDialog)
  end;

  {$JAVA 'android/widget/DatePicker'}
  JDatePicker = class(JObject)
  public
    procedure setMinDate(Millis: Int64);
    procedure setMaxDate(Millis: Int64);
  end;

  {$JAVA 'android/widget/TimePicker'}
  JTimePicker = class(JObject)
  end;

  { a date chosen in Android's date dialog: Month from 0 }
  {$JAVA 'android/app/DatePickerDialog$OnDateSetListener'}
  JOnDateSetListener = interface
    procedure onDateSet(View: JDatePicker; Year, Month, DayOfMonth: Integer);
  end;

  {$JAVA 'android/app/TimePickerDialog$OnTimeSetListener'}
  JOnTimeSetListener = interface
    procedure onTimeSet(View: JTimePicker; HourOfDay, Minute: Integer);
  end;

  {$JAVA 'android/app/DatePickerDialog'}
  JDatePickerDialog = class(JAlertDialog)
  public
    constructor Create(Ctx: JContext; L: JOnDateSetListener; Year, Month, DayOfMonth: Integer);
    function getDatePicker: JDatePicker;
  end;

  {$JAVA 'android/app/TimePickerDialog'}
  JTimePickerDialog = class(JAlertDialog)
  public
    constructor Create(Ctx: JContext; L: JOnTimeSetListener; HourOfDay, Minute: Integer; Is24HourView: Boolean);
  end;

  {$JAVA 'android/text/format/DateFormat'}
  JDateFormat = class(JObject)
  public
    { the device's clock is 24-hour }
    class function is24HourFormat(Ctx: JContext): Boolean;
  end;

  TJCharSequenceArray = array of JCharSequence;

  {$JAVA 'android/app/AlertDialog$Builder'}
  JAlertDialogBuilder = class(JObject)
  public
    constructor Create(Ctx: JContext);
    function setMessage(Msg: JCharSequence): JAlertDialogBuilder;
    function setTitle(Title: JCharSequence): JAlertDialogBuilder;
    function setPositiveButton(Text: JCharSequence; L: JDialogOnClickListener): JAlertDialogBuilder;
    function setNegativeButton(Text: JCharSequence; L: JDialogOnClickListener): JAlertDialogBuilder;
    function setNeutralButton(Text: JCharSequence; L: JDialogOnClickListener): JAlertDialogBuilder;
    function setItems(Items: TJCharSequenceArray; L: JDialogOnClickListener): JAlertDialogBuilder;
    function setView(V: JView): JAlertDialogBuilder;
    function setCancelable(Flag: Boolean): JAlertDialogBuilder;
    function setOnKeyListener(L: JDialogOnKeyListener): JAlertDialogBuilder;
    function show: JAlertDialog;
  end;

  { what a message queue calls when it has nothing more to do for now: True, called again the next time }
  {$JAVA 'android/os/MessageQueue$IdleHandler'}
  JIdleHandler = interface
    function queueIdle: Boolean;
  end;

  {$JAVA 'android/os/MessageQueue'}
  JMessageQueue = class(JObject)
  public
    procedure addIdleHandler(H: JIdleHandler);
    procedure removeIdleHandler(H: JIdleHandler);
  end;

  { the thread's message loop: Forms' modal loops run it again inside a message (ShowModal, the dialogs) }
  {$JAVA 'android/os/Looper'}
  JLooper = class(JObject)
  public
    class procedure loop;
    class function myQueue: JMessageQueue;
  end;

  {$JAVA 'android/widget/LinearLayout'}
  JLinearLayout = class(JViewGroup)
  public
    constructor Create(Ctx: JContext);
    procedure setOrientation(Orientation: Integer);
  end;

  {$JAVA 'android/widget/Toast'}
  JToast = class(JObject)
  public
    class function makeText(Ctx: JContext; Text: JCharSequence; Duration: Integer): JToast;
    procedure show;
  end;

const
  VIEW_VISIBLE = 0;
  VIEW_GONE = 8;
  { ViewGroup.LayoutParams' size of a view as large as its content }
  WRAP_CONTENT = -2;
  COMPLEX_UNIT_PX = 0;
  GRAVITY_CENTER = 17;
  GRAVITY_LEFT_CENTER = 19;
  GRAVITY_RIGHT_CENTER = 21;
  GRAVITY_TOP_LEFT = 51;
  CHOICE_MODE_SINGLE = 1;
  PAINT_ANTI_ALIAS = 1;
  { a text's glyphs at their exact advances, also on a scaled canvas (unhinted, at fractions of a pixel) }
  PAINT_LINEAR_TEXT = 64;
  PAINT_SUBPIXEL_TEXT = 128;
  SHAPE_OVAL = 1;
  OPACITY_TRANSLUCENT = -3;
  { android.R.attr's states, for JStateListDrawable }
  STATE_FOCUSED = 16842908;
  STATE_ENABLED = 16842910;
  STATE_PRESSED = 16842919;
  { a dialog's buttons (DialogInterface.BUTTON_*), its window without a title, the soft keyboard shown with it }
  DIALOG_BUTTON_POSITIVE = -1;
  DIALOG_BUTTON_NEGATIVE = -2;
  DIALOG_BUTTON_NEUTRAL = -3;
  FEATURE_NO_TITLE = 1;
  SOFT_INPUT_STATE_VISIBLE = 5;
  KEYCODE_BACK = 4;
  LINEAR_VERTICAL = 1;
  { View.focusSearch's directions }
  FOCUS_BACKWARD = 1;
  FOCUS_FORWARD = 2;
  FOCUS_LEFT = 17;
  FOCUS_UP = 33;
  FOCUS_RIGHT = 66;
  FOCUS_DOWN = 130;
  { Configuration.uiMode's night bits }
  UI_MODE_NIGHT_MASK = $30;
  UI_MODE_NIGHT_YES = $20;
  { View.MeasureSpec's modes }
  MEASURE_UNSPECIFIED = 0;
  MEASURE_EXACTLY = $40000000;
{ the program's Activity }
function AndroidActivity: JActivity;
{ one of Android's own layouts (android.R.layout's Name) }
function AndroidLayout(const Name: string): Integer;
{ Android's API level on the device (Build.VERSION.SDK_INT, read once): AndroidDevice's ApiLevel, and the runtime's
  test before a call an older Android does not have }
function AndroidSdkLevel: Integer;

implementation

type
  {$JAVA 'java/lang/reflect/Field'}
  JField = class(JObject)
  public
    function getInt(Obj: JObject): Integer;
  end;

  {$JAVA 'java/lang/Class'}
  JReflectClass = class(JObject)
  public
    class function forName(Name: string): JReflectClass;
    function getField(Name: string): JField;
  end;

var
  SdkLevel: Integer;

function AndroidActivity: JActivity;
begin
  Result := JActivity(_Activity);
end;

function AndroidLayout(const Name: string): Integer;
begin
  Result := AndroidActivity.getResources.getIdentifier(Name, 'layout', 'android');
end;

function AndroidSdkLevel: Integer;
begin
  if SdkLevel = 0 then
    SdkLevel := JReflectClass.forName('android.os.Build$VERSION').getField('SDK_INT').getInt(nil);
  Result := SdkLevel;
end;

end.
