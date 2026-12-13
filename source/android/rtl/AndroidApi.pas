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

  {$JAVA 'java/io/InputStream'}
  JInputStream = class(JObject)
  public
    procedure close;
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

  {$JAVA 'android/content/Context'}
  JContext = class(JObject)
  public
    function getResources: JResources;
    { a colour resource's colour (Android 6 and later) }
    function getColor(Id: Integer): Integer;
    function getFilesDir: JFile;
    function getAssets: JAssetManager;
  end;

  {$JAVA 'android/util/DisplayMetrics'}
  JDisplayMetrics = class(JObject)
  public
    widthPixels: Integer;
    heightPixels: Integer;
    density: Single;
  end;

  {$JAVA 'android/content/res/Resources'}
  JResources = class(JObject)
  public
    function getDisplayMetrics: JDisplayMetrics;
    function getIdentifier(Name, DefType, DefPackage: string): Integer;
  end;

  {$JAVA 'android/app/Activity'}
  JActivity = class(JContext)
  public
    procedure setContentView(V: JView);
    procedure setTitle(Title: JCharSequence);
    procedure finish;
    procedure invalidateOptionsMenu;
    function findViewById(Id: Integer): JView;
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

  {$JAVA 'android/graphics/Paint'}
  JPaint = class(JObject)
  public
    constructor Create(Flags: Integer);
    procedure setColor(Color: Integer);
    procedure setStyle(Style: JPaintStyle);
    procedure setStrokeWidth(Width: Single);
    procedure setStrokeCap(Cap: JPaintCap);
    procedure setStrokeJoin(Join: JPaintJoin);
  end;

  {$JAVA 'android/graphics/Path'}
  JPath = class(JObject)
  public
    constructor Create;
    procedure moveTo(X, Y: Single);
    procedure lineTo(X, Y: Single);
  end;

  {$JAVA 'android/graphics/Rect'}
  JRect = class(JObject)
  public
    left: Integer;
    top: Integer;
    right: Integer;
    bottom: Integer;
  end;

  {$JAVA 'android/graphics/ColorFilter'}
  JColorFilter = class(JObject)
  end;

  {$JAVA 'android/graphics/Canvas'}
  JCanvas = class(JObject)
  public
    procedure drawRoundRect(Left, Top, Right, Bottom, Rx, Ry: Single; Paint: JPaint);
    procedure drawCircle(Cx, Cy, Radius: Single; Paint: JPaint);
    procedure drawPath(Path: JPath; Paint: JPaint);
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
  end;

  {$JAVA 'android/graphics/BitmapFactory'}
  JBitmapFactory = class(JObject)
  public
    class function decodeStream(S: JInputStream): JBitmap;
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

  {$JAVA 'java/lang/Runnable'}
  JRunnable = interface
    procedure run;
  end;

  {$JAVA 'android/os/Handler'}
  JHandler = class(JObject)
  public
    constructor Create;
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
    procedure setCompoundDrawables(Left, Top, Right, Bottom: JDrawable);
    procedure setCompoundDrawablePadding(Pad: Integer);
    function getLineHeight: Integer;
    procedure setLineSpacing(Add, Mult: Single);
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
  end;

  {$JAVA 'android/content/DialogInterface$OnClickListener'}
  JDialogOnClickListener = interface
  end;

  {$JAVA 'android/app/AlertDialog'}
  JAlertDialog = class(JObject)
  end;

  {$JAVA 'android/app/AlertDialog$Builder'}
  JAlertDialogBuilder = class(JObject)
  public
    constructor Create(Ctx: JContext);
    function setMessage(Msg: JCharSequence): JAlertDialogBuilder;
    function setTitle(Title: JCharSequence): JAlertDialogBuilder;
    function setPositiveButton(Text: JCharSequence; L: JDialogOnClickListener): JAlertDialogBuilder;
    function show: JAlertDialog;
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
  GRAVITY_TOP_LEFT = 51;
  CHOICE_MODE_SINGLE = 1;
  PAINT_ANTI_ALIAS = 1;
  SHAPE_OVAL = 1;
  OPACITY_TRANSLUCENT = -3;
  { android.R.attr's states, for JStateListDrawable }
  STATE_FOCUSED = 16842908;
  STATE_ENABLED = 16842910;
  STATE_PRESSED = 16842919;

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
