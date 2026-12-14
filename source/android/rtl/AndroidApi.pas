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

  {$JAVA 'android/content/Intent'}
  JIntent = class(JObject, JParcelable)
  public
    constructor Create(Action: string); overload;
    constructor Create(Action: string; Data: JUri); overload;
    function putExtra(Name: string; Value: string): JIntent; overload;
    function putExtra(Name: string; Value: JParcelable): JIntent; overload;
    function setType(MimeType: string): JIntent;
    function addCategory(Category: string): JIntent;
    function addFlags(Flags: Integer): JIntent;
    function getData: JUri;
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
    function insert(Uri: JUri; Values: JContentValues): JUri;
    { the entries Where selects (nil: Uri's own) }
    function delete(Uri: JUri; Where: JString; Args: TJStringArray): Integer;
  end;

  {$JAVA 'android/content/pm/ApplicationInfo'}
  JApplicationInfo = class(JObject)
  public
    { the program's launcher icon's resource }
    icon: Integer;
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
    { a colour resource's colour (Android 6 and later) }
    function getColor(Id: Integer): Integer;
    function getFilesDir: JFile;
    function getAssets: JAssetManager;
    { one of the system's services by its name ('vibrator', 'clipboard', 'location' ...) }
    function getSystemService(Name: string): JObject;
    function getContentResolver: JContentResolver;
    function getPackageName: string;
    function getPackageManager: JPackageManager;
    function getApplicationInfo: JApplicationInfo;
    { 0: granted (PackageManager.PERMISSION_GRANTED), -1 denied }
    function checkSelfPermission(Permission: string): Integer;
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
  end;

  {$JAVA 'android/view/View$OnClickListener'}
  JOnClickListener = interface
    procedure onClick(V: JView);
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
  end;

  {$JAVA 'android/graphics/drawable/GradientDrawable'}
  JGradientDrawable = class(JDrawable)
  public
    constructor Create;
    procedure setColor(Color: Integer);
    procedure setStroke(Width, Color: Integer);
    procedure setCornerRadius(Radius: Single);
    procedure setShape(Shape: Integer);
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
  end;

  {$JAVA 'android/content/res/AssetManager'}
  JAssetManager = class(JObject)
  public
    function open(Name: string): JInputStream;
  end;

  {$JAVA 'android/view/MenuItem'}
  JMenuItem = interface
    function getItemId: Integer;
    function setCheckable(Value: Boolean): JMenuItem;
    function setChecked(Value: Boolean): JMenuItem;
    function setEnabled(Value: Boolean): JMenuItem;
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
    procedure show;
  end;

  {$JAVA 'android/view/ViewGroup$LayoutParams'}
  JLayoutParams = class(JObject)
  public
    width: Integer;
    height: Integer;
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
    procedure setOnLongClickListener(L: JOnLongClickListener);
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
  end;

  {$JAVA 'android/view/ViewGroup'}
  JViewGroup = class(JView)
  public
    procedure addView(Child: JView);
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

  {$JAVA 'android/widget/TextView'}
  JTextView = class(JView)
  public
    constructor Create(Ctx: JContext);
    procedure setText(Text: JCharSequence);
    function getText: JCharSequence;
    procedure setTextSize(AUnit: Integer; Size: Single);
    procedure setTextColor(Color: Integer);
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

  { the thread's message loop: Forms' modal loops run it again inside a message (ShowModal, the dialogs) }
  {$JAVA 'android/os/Looper'}
  JLooper = class(JObject)
  public
    class procedure loop;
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
{ the program's Activity }
function AndroidActivity: JActivity;
{ one of Android's own layouts (android.R.layout's Name) }
function AndroidLayout(const Name: string): Integer;

implementation

function AndroidActivity: JActivity;
begin
  Result := JActivity(_Activity);
end;

function AndroidLayout(const Name: string): Integer;
begin
  Result := AndroidActivity.getResources.getIdentifier(Name, 'layout', 'android');
end;

end.
