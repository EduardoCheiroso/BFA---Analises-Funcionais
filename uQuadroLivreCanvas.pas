unit uQuadroLivreCanvas;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, Controls, Graphics, Menus, LCLType, LCLIntf, Math, Types,
  uModelo;

type
  TFerramentaQuadroLivre = (
    fqlSelecionar,
    fqlPostIt,
    fqlRetangulo,
    fqlElipse,
    fqlSeta,
    fqlTexto,
    fqlTracoLivre,
    fqlBorracha
  );

  TAlcaQuadroLivre = (
    aqlNenhuma,
    aqlTopoEsq,
    aqlTopoDir,
    aqlBaseEsq,
    aqlBaseDir,
    aqlSetaInicio,
    aqlSetaFim
  );

  TAlcaCropQL = (
    acqNenhuma,
    acqTopoEsq,
    acqTopo,
    acqTopoDir,
    acqDir,
    acqBaseDir,
    acqBase,
    acqBaseEsq,
    acqEsq
  );

  TPontoQuadroLivreArray = array of TPontoQuadroLivre;

  TOrigPosQL = record
    Id: string;
    X: Double;
    Y: Double;
    Largura: Double;
    Altura: Double;
  end;

  TCapturarSnapshotQLEvento = function: string of object;
  TRegistrarUndoQLEvento = procedure(const SnapAnterior: string) of object;
  TElementoQLEvento = procedure(Sender: TObject; El: TElementoQuadroLivre; Novo: Boolean) of object;

  { TCacheImagensQL — cache em memória de imagens decodificadas indexado por Id }
  TCacheImagensQL = class
  private
    FItens: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    function ObterBitmap(El: TElementoQuadroLivre): TBitmap;
    function ObterBitmapSemCrop(El: TElementoQuadroLivre; EscurecerFator: Double = 1.0): TBitmap;
    procedure PodarAusentes(Caso: TCaso);
    procedure Limpar;
  end;

  { TQuadroLivreCanvas — quadro vetorial independente estilo Miro/Excalidraw }
  TQuadroLivreCanvas = class(TCustomControl)
  private
    FCaso: TCaso;
    FTemaEscuro: Boolean;
    FMostrarGrade: Boolean;
    FSnapGrade: Boolean;
    FTamanhoGrade: Integer;
    FTamanhoFonteBase: Integer;

    FOffsetX: Double;
    FOffsetY: Double;
    FZoom: Double;

    FFerramenta: TFerramentaQuadroLivre;
    FCorBordaAtivaHex: string;
    FCorFundoAtivaHex: string;
    FCorPostItAtivaHex: string;
    FEspessuraAtiva: Integer;
    FEstiloConectorAtivo: TEstiloConectorQL;

    FElementoSelId: string;
    FElementosSelIds: TStringList;
    FElementoHoverId: string;
    FClipboardJSON: string;
    FContadorColagem: Integer;

    // Feedback visual de âncora ativa ao desenhar ou ajustar conectores
    FAncoraAlvoId: string;
    FAncoraAtiva: TAncoraQuadroLivre;
    FMostrarAncorasNoId: string;

    // Estado de interação
    FArrastandoElemento: Boolean;
    FRedimensionando: Boolean;
    FAlcaAtiva: TAlcaQuadroLivre;
    FDesenhandoNovo: Boolean;
    FPanning: Boolean;
    FApagando: Boolean;
    FSelecionandoLaco: Boolean;
    FLacoAddShift: Boolean;
    FLacoBaseIds: TStringList;
    FLacoInicioX: Double;
    FLacoInicioY: Double;
    FLacoAtualX: Double;
    FLacoAtualY: Double;
    FOrigSelPos: array of TOrigPosQL;
    FCliqueEmJaSelecionado: Boolean;
    FIdClicadoNoArrasto: string;

    FMundoInicioX: Double;
    FMundoInicioY: Double;
    FMundoAtualX: Double;
    FMundoAtualY: Double;
    FOrigElX: Double;
    FOrigElY: Double;
    FOrigElW: Double;
    FOrigElH: Double;
    FPanStartScreenX: Integer;
    FPanStartScreenY: Integer;
    FPanStartOffsetX: Double;
    FPanStartOffsetY: Double;
    FMoveuNoArrasto: Boolean;
    FSnapAntesOperacao: string;
    FApagouAlgumNoGesto: Boolean;
    FElRascunho: TElementoQuadroLivre;

    // Menu de contexto
    FPopElemento: TPopupMenu;
    FPopFundo: TPopupMenu;
    FUltimoCliqueMundoX: Double;
    FUltimoCliqueMundoY: Double;

    // Cache de imagens decodificadas
    FCacheImagens: TCacheImagensQL;

    // Estado do modo de recorte interativo (crop não destrutivo estilo Canva)
    FModoCrop: Boolean;
    FCropElId: string;
    FCropFullX: Double;
    FCropFullY: Double;
    FCropFullW: Double;
    FCropFullH: Double;
    FCropVisEsq: Double;
    FCropVisTopo: Double;
    FCropVisDir: Double;
    FCropVisBase: Double;
    FCropArrastando: Boolean;
    FCropAlcaAtiva: TAlcaCropQL;
    FCropOrigVisEsq: Double;
    FCropOrigVisTopo: Double;
    FCropOrigVisDir: Double;
    FCropOrigVisBase: Double;
    FCropBmpInteiro: TBitmap;
    FCropBmpEscurecido: TBitmap;

    // Eventos
    FOnCapturarSnapshot: TCapturarSnapshotQLEvento;
    FOnRegistrarUndo: TRegistrarUndoQLEvento;
    FOnAlterado: TNotifyEvent;
    FOnSelecaoAlterada: TNotifyEvent;
    FOnFerramentaAlterada: TNotifyEvent;
    FOnZoomAlterado: TNotifyEvent;
    FOnEditarTexto: TElementoQLEvento;

    procedure SetCaso(AValue: TCaso);
    procedure SetTemaEscuro(AValue: Boolean);
    procedure SetMostrarGrade(AValue: Boolean);
    procedure SetSnapGrade(AValue: Boolean);
    procedure SetTamanhoFonteBase(AValue: Integer);
    procedure SetFerramenta(AValue: TFerramentaQuadroLivre);
    procedure SetCorBordaAtivaHex(const AValue: string);
    procedure SetCorFundoAtivaHex(const AValue: string);
    procedure SetCorPostItAtivaHex(const AValue: string);
    procedure SetEspessuraAtiva(AValue: Integer);
    procedure SetEstiloConectorAtivo(AValue: TEstiloConectorQL);
    function GetElementoSelecionado: TElementoQuadroLivre;
    function GetQuantidadeSelecionados: Integer;
    function GetTemClipboard: Boolean;
    procedure SincronizarSelecaoPrimaria;
    procedure DefinirSelecaoUnica(const AId: string);
    procedure AlternarSelecaoId(const AId: string);
    procedure AtualizarSelecaoPorLaco;
    procedure CapturarPosicoesSelecao;

    function ScreenToWorldX(SX: Integer): Double;
    function ScreenToWorldY(SY: Integer): Double;
    function WorldToScreenX(WX: Double): Integer;
    function WorldToScreenY(WY: Double): Integer;
    function AplicarSnapValor(V: Double): Double;

    function CapturarSnap: string;
    procedure RegistrarUndo(const SnapAnt: string);
    procedure DispararAlterado;
    procedure DispararSelecaoAlterada;
    procedure DispararFerramentaAlterada;
    procedure DispararZoomAlterado;
    procedure AtualizarCursor;

    function EncontrarAncoraProxima(
      WX, WY: Double;
      const IgnorarId: string;
      out AlvoId: string;
      out Ancora: TAncoraQuadroLivre;
      out AX, AY: Double
    ): Boolean;
    procedure LimparFeedbackAncora;

    function HitTestAlca(El: TElementoQuadroLivre; SX, SY: Integer): TAlcaQuadroLivre;
    function HitTestElemento(SX, SY: Integer): TElementoQuadroLivre;
    function ApagarElementoEm(SX, SY: Integer): Boolean;

    procedure LiberarBitmapsCrop;
    procedure ObterRetangulosCropTela(out RFull, RCrop: TRect);
    function HitTestAlcaCrop(SX, SY: Integer): TAlcaCropQL;
    procedure DesenharOverlayModoCrop;

    procedure ConstruirMenusContexto;
    procedure MnuElEditarTextoClick(Sender: TObject);
    procedure MnuElCopiarClick(Sender: TObject);
    procedure MnuElDuplicarClick(Sender: TObject);
    procedure MnuElFrenteClick(Sender: TObject);
    procedure MnuElTrasClick(Sender: TObject);
    procedure MnuElExcluirClick(Sender: TObject);
    procedure MnuFundoColarClick(Sender: TObject);
    procedure MnuFundoNovoPostItClick(Sender: TObject);
    procedure MnuFundoNovoRetClick(Sender: TObject);
    procedure MnuFundoNovoTextoClick(Sender: TObject);
    procedure MnuFundoAjustarClick(Sender: TObject);
    procedure MnuFundoLimparClick(Sender: TObject);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure AjustarTela;
    procedure ZoomIn;
    procedure ZoomOut;
    procedure ResetZoom;
    procedure LimparSelecaoEInteracao;
    procedure SelecionarPorId(const AId: string);
    procedure SelecionarVariosPorIds(const Ids: TStrings);
    procedure SelecionarTodos;
    function ElementoEstaSelecionado(const AId: string): Boolean;
    procedure ObterIdsSelecionados(Destino: TStrings);

    function CopiarSelecaoParaJSON: string;
    function ColarDeJSON(const TextoJSON: string; DeslocX: Double = 20.0; DeslocY: Double = 20.0): Integer;
    function CopiarSelecao: Boolean;
    function ColarClipboard: Boolean;

    function RemoverSelecao: Boolean;
    function DuplicarSelecao: Boolean;
    function TrazerSelecaoParaFrente: Boolean;
    function EnviarSelecaoParaTras: Boolean;
    procedure AplicarCorBordaSelecao(const ACorHex: string);
    procedure AplicarCorFundoSelecao(const ACorHex: string);
    procedure AplicarEspessuraSelecao(AEspessura: Integer);
    procedure AplicarEstiloConectorSelecao(AEstilo: TEstiloConectorQL);
    function InserirImagemDeArquivo(const Caminho: string): TElementoQuadroLivre;
    procedure GirarSelecaoImagem(DeltaGraus: Integer);
    procedure EspelharSelecaoImagemH;
    procedure EspelharSelecaoImagemV;
    procedure AplicarOpacidadeSelecaoImagem(AOpacidade: Integer);
    procedure AplicarRaioCantoSelecaoImagem(ARaioCanto: Integer);
    procedure AplicarBrilhoContrasteSelecaoImagem(ABrilho, AContraste: Integer);
    function IniciarModoCrop: Boolean;
    function ConfirmarModoCrop: Boolean;
    procedure CancelarModoCrop;
    procedure RestaurarCropSelecaoImagem;
    procedure LimparCacheImagens;

    property Caso: TCaso read FCaso write SetCaso;
    property TemaEscuro: Boolean read FTemaEscuro write SetTemaEscuro;
    property MostrarGrade: Boolean read FMostrarGrade write SetMostrarGrade;
    property SnapGrade: Boolean read FSnapGrade write SetSnapGrade;
    property TamanhoGrade: Integer read FTamanhoGrade write FTamanhoGrade;
    property TamanhoFonteBase: Integer read FTamanhoFonteBase write SetTamanhoFonteBase;
    property Zoom: Double read FZoom;
    property Ferramenta: TFerramentaQuadroLivre read FFerramenta write SetFerramenta;
    property CorBordaAtivaHex: string read FCorBordaAtivaHex write SetCorBordaAtivaHex;
    property CorFundoAtivaHex: string read FCorFundoAtivaHex write SetCorFundoAtivaHex;
    property CorPostItAtivaHex: string read FCorPostItAtivaHex write SetCorPostItAtivaHex;
    property EspessuraAtiva: Integer read FEspessuraAtiva write SetEspessuraAtiva;
    property EstiloConectorAtivo: TEstiloConectorQL read FEstiloConectorAtivo write SetEstiloConectorAtivo;
    property ElementoSelecionadoId: string read FElementoSelId;
    property ElementoSelecionado: TElementoQuadroLivre read GetElementoSelecionado;
    property QuantidadeSelecionados: Integer read GetQuantidadeSelecionados;
    property TemClipboard: Boolean read GetTemClipboard;
    property EmModoCrop: Boolean read FModoCrop;

    property OnCapturarSnapshot: TCapturarSnapshotQLEvento read FOnCapturarSnapshot write FOnCapturarSnapshot;
    property OnRegistrarUndo: TRegistrarUndoQLEvento read FOnRegistrarUndo write FOnRegistrarUndo;
    property OnAlterado: TNotifyEvent read FOnAlterado write FOnAlterado;
    property OnSelecaoAlterada: TNotifyEvent read FOnSelecaoAlterada write FOnSelecaoAlterada;
    property OnFerramentaAlterada: TNotifyEvent read FOnFerramentaAlterada write FOnFerramentaAlterada;
    property OnZoomAlterado: TNotifyEvent read FOnZoomAlterado write FOnZoomAlterado;
    property OnEditarTexto: TElementoQLEvento read FOnEditarTexto write FOnEditarTexto;
  end;

function NormalizarHexCorQL(const S: string): string;
function CorBordaDerivadaDeFundo(CorFundo: TColor): TColor;
procedure NormalizarCropQL(var CEsq, CTopo, CDir, CBase: Double);
procedure CropBaseParaVisualQL(
  CEsq, CTopo, CDir, CBase: Double;
  RotGraus: Integer; EspH, EspV: Boolean;
  out VEsq, VTopo, VDir, VBase: Double
);
procedure CropVisualParaBaseQL(
  VEsq, VTopo, VDir, VBase: Double;
  RotGraus: Integer; EspH, EspV: Boolean;
  out CEsq, CTopo, CDir, CBase: Double
);
procedure AtualizarConectoresVinculadosQL(Caso: TCaso);
procedure CalcularRotaConectorMundo(El: TElementoQuadroLivre; out Pts: TPontoQuadroLivreArray);

procedure RenderizarQuadroLivreEmCanvas(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  MostrarGrade: Boolean;
  TamanhoGrade: Integer;
  LarguraPx, AlturaPx: Integer;
  const SelId, HoverId: string;
  TamanhoFonteBase: Integer;
  ElRascunho: TElementoQuadroLivre = nil;
  const MostrarAncorasNoId: string = '';
  const AncoraAlvoId: string = '';
  AncoraAtiva: TAncoraQuadroLivre = ancNenhuma;
  const SelIds: TStrings = nil;
  CacheImagens: TCacheImagensQL = nil;
  CorFundoOverride: TColor = clNone
);

implementation

uses
  StrUtils, fpjson, jsonparser, Base64, FPImage, FPReadPNG, FPReadJPEG, IntfGraphics, GraphType,
  uPersistencia;

const
  ALCA_TAM_PX = 8;
  COR_POSTIT_PADRAO_HEX = '#FFF59D';

type
  TIndiceOrdemQL = record
    Idx: Integer;
    ZOrdem: Integer;
  end;

  TPtMundoArray = TPontoQuadroLivreArray;

  TItemCacheImagemQL = class
  public
    AssinaturaB64: QWord;
    TamB64: Integer;
    ImgBase: TFPMemoryImage;
    BmpRender: TBitmap;
    RotacaoGraus: Integer;
    EspelharH: Boolean;
    EspelharV: Boolean;
    Opacidade: Integer;
    CropEsq: Double;
    CropTopo: Double;
    CropDir: Double;
    CropBase: Double;
    RaioCanto: Integer;
    Brilho: Integer;
    Contraste: Integer;
    destructor Destroy; override;
  end;

destructor TItemCacheImagemQL.Destroy;
begin
  FreeAndNil(BmpRender);
  FreeAndNil(ImgBase);
  inherited Destroy;
end;

function CalcularAssinaturaStrQL(const S: string): QWord;
var
  Len, Step, I: Integer;
begin
  Len := Length(S);
  Result := QWord(14695981039346656037) xor QWord(Len);
  if Len = 0 then Exit;
  Step := Max(1, Len div 2048);
  I := 1;
  while I <= Len do
  begin
    Result := (Result xor QWord(Ord(S[I]))) * QWord(1099511628211);
    Inc(I, Step);
  end;
  Result := (Result xor QWord(Ord(S[Len]))) * QWord(1099511628211);
end;

function DetectarMimeImagemBytesQL(const Bytes: RawByteString; const Ext: string): string;
var
  LExt: string;
begin
  if (Length(Bytes) >= 4) and
     (Byte(Bytes[1]) = $89) and (Byte(Bytes[2]) = $50) and
     (Byte(Bytes[3]) = $4E) and (Byte(Bytes[4]) = $47) then
    Exit('image/png');
  if (Length(Bytes) >= 2) and
     (Byte(Bytes[1]) = $FF) and (Byte(Bytes[2]) = $D8) then
    Exit('image/jpeg');
  LExt := LowerCase(Trim(Ext));
  if (LExt = '.jpg') or (LExt = '.jpeg') then
    Result := 'image/jpeg'
  else
    Result := 'image/png';
end;

function DecodificarBase64ParaFPImageQL(const B64, Mime: string): TFPMemoryImage;
var
  Bruto: RawByteString;
  MS: TMemoryStream;
  ReaderPNG: TFPReaderPNG;
  ReaderJPG: TFPReaderJPEG;
  EhJPG: Boolean;
begin
  Result := nil;
  if Trim(B64) = '' then Exit;
  try
    Bruto := RawByteString(DecodeStringBase64(B64));
    if Length(Bruto) < 8 then Exit;
    EhJPG := DetectarMimeImagemBytesQL(Bruto, IfThen(Pos('jpeg', LowerCase(Mime)) > 0, '.jpg', '.png')) = 'image/jpeg';

    MS := TMemoryStream.Create;
    try
      MS.WriteBuffer(Bruto[1], Length(Bruto));
      MS.Position := 0;
      Result := TFPMemoryImage.Create(0, 0);
      try
        if EhJPG then
        begin
          ReaderJPG := TFPReaderJPEG.Create;
          try
            Result.LoadFromStream(MS, ReaderJPG);
          finally
            ReaderJPG.Free;
          end;
        end
        else
        begin
          ReaderPNG := TFPReaderPNG.Create;
          try
            Result.LoadFromStream(MS, ReaderPNG);
          finally
            ReaderPNG.Free;
          end;
        end;
        if (Result.Width <= 0) or (Result.Height <= 0) then
          FreeAndNil(Result);
      except
        FreeAndNil(Result);
      end;
    finally
      MS.Free;
    end;
  except
    FreeAndNil(Result);
  end;
end;

procedure NormalizarCropQL(var CEsq, CTopo, CDir, CBase: Double);
var
  SomaH, SomaV, Esc: Double;
begin
  CEsq := EnsureRange(CEsq, 0.0, 0.94);
  CTopo := EnsureRange(CTopo, 0.0, 0.94);
  CDir := EnsureRange(CDir, 0.0, 0.94);
  CBase := EnsureRange(CBase, 0.0, 0.94);
  SomaH := CEsq + CDir;
  if SomaH >= 0.95 then
  begin
    Esc := 0.949 / SomaH;
    CEsq := CEsq * Esc;
    CDir := CDir * Esc;
  end;
  SomaV := CTopo + CBase;
  if SomaV >= 0.95 then
  begin
    Esc := 0.949 / SomaV;
    CTopo := CTopo * Esc;
    CBase := CBase * Esc;
  end;
end;

procedure CropBaseParaVisualQL(
  CEsq, CTopo, CDir, CBase: Double;
  RotGraus: Integer; EspH, EspV: Boolean;
  out VEsq, VTopo, VDir, VBase: Double
);
var
  E, T, D, B, Tmp: Double;
  Rot: Integer;
begin
  E := CEsq;
  T := CTopo;
  D := CDir;
  B := CBase;
  NormalizarCropQL(E, T, D, B);
  if EspH then
  begin
    Tmp := E;
    E := D;
    D := Tmp;
  end;
  if EspV then
  begin
    Tmp := T;
    T := B;
    B := Tmp;
  end;
  Rot := ((RotGraus mod 360) + 360) mod 360;
  case Rot of
    90:
      begin
        VEsq := B;
        VTopo := E;
        VDir := T;
        VBase := D;
      end;
    180:
      begin
        VEsq := D;
        VTopo := B;
        VDir := E;
        VBase := T;
      end;
    270:
      begin
        VEsq := T;
        VTopo := D;
        VDir := B;
        VBase := E;
      end;
  else
    begin
      VEsq := E;
      VTopo := T;
      VDir := D;
      VBase := B;
    end;
  end;
end;

procedure CropVisualParaBaseQL(
  VEsq, VTopo, VDir, VBase: Double;
  RotGraus: Integer; EspH, EspV: Boolean;
  out CEsq, CTopo, CDir, CBase: Double
);
var
  E, T, D, B, Tmp: Double;
  Rot: Integer;
begin
  NormalizarCropQL(VEsq, VTopo, VDir, VBase);
  Rot := ((RotGraus mod 360) + 360) mod 360;
  case Rot of
    90:
      begin
        E := VTopo;
        T := VDir;
        D := VBase;
        B := VEsq;
      end;
    180:
      begin
        E := VDir;
        T := VBase;
        D := VEsq;
        B := VTopo;
      end;
    270:
      begin
        E := VBase;
        T := VEsq;
        D := VTopo;
        B := VDir;
      end;
  else
    begin
      E := VEsq;
      T := VTopo;
      D := VDir;
      B := VBase;
    end;
  end;
  if EspH then
  begin
    Tmp := E;
    E := D;
    D := Tmp;
  end;
  if EspV then
  begin
    Tmp := T;
    T := B;
    B := Tmp;
  end;
  NormalizarCropQL(E, T, D, B);
  CEsq := E;
  CTopo := T;
  CDir := D;
  CBase := B;
end;

function GerarBitmapTransformadoQL(
  ImgBase: TFPMemoryImage;
  RotacaoGraus: Integer;
  EspH, EspV: Boolean;
  Opacidade: Integer;
  CropEsq, CropTopo, CropDir, CropBase: Double;
  RaioCanto: Integer = 0;
  Brilho: Integer = 0;
  Contraste: Integer = 0;
  EscurecerFator: Double = 1.0
): TBitmap;
var
  OrigW, OrigH, X0, Y0, CropW, CropH, OutW, OutH: Integer;
  Rot, DX, DY, SX, SY, AlphaEsc, I, ValC, RaioClamped, BrClamped, ContrClamped: Integer;
  AngRad, CosA, SinA, CXOut, CYOut, CXSrc, CYSrc, FX, FY: Double;
  CEsq, CTopo, CDir, CBase, BrOff, CVal, FatorC: Double;
  RadPx, DistPx, MaskF, RXElip, RYElip, ND, CXC, CYC: Double;
  RawDesc: TRawImageDescription;
  IntfImg: TLazIntfImage;
  CorPx: TFPColor;
  Opac: Integer;
  UsarLUT, UsarMascara: Boolean;
  LUT: array[0..255] of Word;
begin
  Result := nil;
  if (ImgBase = nil) or (ImgBase.Width <= 0) or (ImgBase.Height <= 0) then Exit;

  // 1. Recorte (CropEsq, CropTopo, CropDir, CropBase) com validação segura
  CEsq := CropEsq;
  CTopo := CropTopo;
  CDir := CropDir;
  CBase := CropBase;
  NormalizarCropQL(CEsq, CTopo, CDir, CBase);

  OrigW := ImgBase.Width;
  OrigH := ImgBase.Height;
  X0 := EnsureRange(Round(CEsq * OrigW), 0, OrigW - 1);
  Y0 := EnsureRange(Round(CTopo * OrigH), 0, OrigH - 1);
  CropW := Max(1, OrigW - X0 - Round(CDir * OrigW));
  CropH := Max(1, OrigH - Y0 - Round(CBase * OrigH));
  if X0 + CropW > OrigW then CropW := OrigW - X0;
  if Y0 + CropH > OrigH then CropH := OrigH - Y0;
  if (CropW <= 0) or (CropH <= 0) then Exit;

  Rot := ((RotacaoGraus mod 360) + 360) mod 360;
  Opac := EnsureRange(Opacidade, 0, 100);
  RaioClamped := EnsureRange(RaioCanto, 0, 50);
  BrClamped := EnsureRange(Brilho, -100, 100);
  ContrClamped := EnsureRange(Contraste, -100, 100);

  // Pré-computa LUT 0..255 para Brilho/Contraste (e escurecimento de preview crop)
  UsarLUT := (BrClamped <> 0) or (ContrClamped <> 0) or (EscurecerFator < 0.999);
  if UsarLUT then
  begin
    BrOff := BrClamped * 2.0;
    CVal := ContrClamped * 2.55;
    FatorC := (259.0 * (CVal + 255.0)) / (255.0 * (259.0 - CVal));
    for I := 0 to 255 do
    begin
      ValC := EnsureRange(Round(FatorC * (I + BrOff - 128.0) + 128.0), 0, 255);
      if EscurecerFator < 0.999 then
        ValC := EnsureRange(Round(ValC * EscurecerFator), 0, 255);
      LUT[I] := Word(ValC * 257);
    end;
  end;

  if (Rot = 90) or (Rot = 270) then
  begin
    OutW := CropH;
    OutH := CropW;
  end
  else if (Rot = 0) or (Rot = 180) then
  begin
    OutW := CropW;
    OutH := CropH;
  end
  else
  begin
    AngRad := Rot * Pi / 180.0;
    CosA := Abs(Cos(AngRad));
    SinA := Abs(Sin(AngRad));
    OutW := Max(1, Round(CropW * CosA + CropH * SinA));
    OutH := Max(1, Round(CropW * SinA + CropH * CosA));
  end;

  UsarMascara := RaioClamped > 0;
  CXOut := (OutW - 1) * 0.5;
  CYOut := (OutH - 1) * 0.5;
  RXElip := Max(0.5, OutW * 0.5);
  RYElip := Max(0.5, OutH * 0.5);
  RadPx := Min(OutW, OutH) * (RaioClamped / 100.0);

  RawDesc.Init_BPP32_B8G8R8A8_BIO_TTB(OutW, OutH);
  IntfImg := TLazIntfImage.Create(OutW, OutH);
  try
    IntfImg.DataDescription := RawDesc;
    IntfImg.CreateData;

    if (Rot = 0) or (Rot = 90) or (Rot = 180) or (Rot = 270) then
    begin
      for DY := 0 to OutH - 1 do
      begin
        for DX := 0 to OutW - 1 do
        begin
          // 2. Rotação e espelhamento
          case Rot of
            90:
              begin
                SX := DY;
                SY := (CropH - 1) - DX;
              end;
            180:
              begin
                SX := (CropW - 1) - DX;
                SY := (CropH - 1) - DY;
              end;
            270:
              begin
                SX := (CropW - 1) - DY;
                SY := DX;
              end;
          else
            begin
              SX := DX;
              SY := DY;
            end;
          end;
          if EspH then SX := (CropW - 1) - SX;
          if EspV then SY := (CropH - 1) - SY;
          CorPx := ImgBase.Colors[X0 + SX, Y0 + SY];

          // 3. Brilho e Contraste (clamped 0..255 via LUT)
          if UsarLUT then
          begin
            CorPx.red := LUT[CorPx.red shr 8];
            CorPx.green := LUT[CorPx.green shr 8];
            CorPx.blue := LUT[CorPx.blue shr 8];
          end;

          // 4. Máscara de cantos arredondados ou circular via canal alpha
          if UsarMascara and (CorPx.alpha > 0) then
          begin
            MaskF := 1.0;
            if RaioClamped >= 50 then
            begin
              ND := Hypot((DX - CXOut) / RXElip, (DY - CYOut) / RYElip);
              DistPx := (ND - 1.0) * Min(RXElip, RYElip);
              if DistPx >= 0.5 then
                MaskF := 0.0
              else if DistPx > -0.5 then
                MaskF := 0.5 - DistPx;
            end
            else if RadPx > 0.5 then
            begin
              if ((DX < RadPx) or (DX > (OutW - 1) - RadPx)) and
                 ((DY < RadPx) or (DY > (OutH - 1) - RadPx)) then
              begin
                if DX < RadPx then CXC := RadPx - 0.5 else CXC := (OutW - 0.5) - RadPx;
                if DY < RadPx then CYC := RadPx - 0.5 else CYC := (OutH - 0.5) - RadPx;
                DistPx := Hypot(DX - CXC, DY - CYC) - RadPx;
                if DistPx >= 0.5 then
                  MaskF := 0.0
                else if DistPx > -0.5 then
                  MaskF := 0.5 - DistPx;
              end;
            end;
            if MaskF < 0.999 then
            begin
              AlphaEsc := EnsureRange(Round(CorPx.alpha * MaskF), 0, $FFFF);
              CorPx.alpha := Word(AlphaEsc);
              if AlphaEsc = 0 then
              begin
                CorPx.red := 0;
                CorPx.green := 0;
                CorPx.blue := 0;
              end;
            end;
          end;

          // 5. Escala de Opacidade
          if (Opac < 100) and (CorPx.alpha > 0) then
          begin
            AlphaEsc := Round(CorPx.alpha * (Opac / 100.0));
            CorPx.alpha := Word(EnsureRange(AlphaEsc, 0, $FFFF));
          end;
          IntfImg.Colors[DX, DY] := CorPx;
        end;
      end;
    end
    else
    begin
      AngRad := -Rot * Pi / 180.0;
      CosA := Cos(AngRad);
      SinA := Sin(AngRad);
      CXSrc := (CropW - 1) * 0.5;
      CYSrc := (CropH - 1) * 0.5;
      for DY := 0 to OutH - 1 do
      begin
        for DX := 0 to OutW - 1 do
        begin
          FX := (DX - CXOut) * CosA - (DY - CYOut) * SinA + CXSrc;
          FY := (DX - CXOut) * SinA + (DY - CYOut) * CosA + CYSrc;
          SX := Round(FX);
          SY := Round(FY);
          if (SX >= 0) and (SX < CropW) and (SY >= 0) and (SY < CropH) then
          begin
            if EspH then SX := (CropW - 1) - SX;
            if EspV then SY := (CropH - 1) - SY;
            CorPx := ImgBase.Colors[X0 + SX, Y0 + SY];
            if UsarLUT then
            begin
              CorPx.red := LUT[CorPx.red shr 8];
              CorPx.green := LUT[CorPx.green shr 8];
              CorPx.blue := LUT[CorPx.blue shr 8];
            end;
            if UsarMascara and (CorPx.alpha > 0) then
            begin
              MaskF := 1.0;
              if RaioClamped >= 50 then
              begin
                ND := Hypot((DX - CXOut) / RXElip, (DY - CYOut) / RYElip);
                DistPx := (ND - 1.0) * Min(RXElip, RYElip);
                if DistPx >= 0.5 then MaskF := 0.0
                else if DistPx > -0.5 then MaskF := 0.5 - DistPx;
              end
              else if RadPx > 0.5 then
              begin
                if ((DX < RadPx) or (DX > (OutW - 1) - RadPx)) and
                   ((DY < RadPx) or (DY > (OutH - 1) - RadPx)) then
                begin
                  if DX < RadPx then CXC := RadPx - 0.5 else CXC := (OutW - 0.5) - RadPx;
                  if DY < RadPx then CYC := RadPx - 0.5 else CYC := (OutH - 0.5) - RadPx;
                  DistPx := Hypot(DX - CXC, DY - CYC) - RadPx;
                  if DistPx >= 0.5 then MaskF := 0.0
                  else if DistPx > -0.5 then MaskF := 0.5 - DistPx;
                end;
              end;
              if MaskF < 0.999 then
                CorPx.alpha := Word(EnsureRange(Round(CorPx.alpha * MaskF), 0, $FFFF));
            end;
            if (Opac < 100) and (CorPx.alpha > 0) then
            begin
              AlphaEsc := Round(CorPx.alpha * (Opac / 100.0));
              CorPx.alpha := Word(EnsureRange(AlphaEsc, 0, $FFFF));
            end;
          end
          else
          begin
            CorPx.red := 0;
            CorPx.green := 0;
            CorPx.blue := 0;
            CorPx.alpha := 0;
          end;
          IntfImg.Colors[DX, DY] := CorPx;
        end;
      end;
    end;

    Result := TBitmap.Create;
    try
      Result.LoadFromIntfImage(IntfImg);
    except
      FreeAndNil(Result);
    end;
  finally
    IntfImg.Free;
  end;
end;

{ TCacheImagensQL }

constructor TCacheImagensQL.Create;
begin
  inherited Create;
  FItens := TStringList.Create;
  FItens.OwnsObjects := True;
  FItens.CaseSensitive := True;
end;

destructor TCacheImagensQL.Destroy;
begin
  FreeAndNil(FItens);
  inherited Destroy;
end;

procedure TCacheImagensQL.Limpar;
begin
  if FItens <> nil then
    FItens.Clear;
end;

procedure TCacheImagensQL.PodarAusentes(Caso: TCaso);
var
  I: Integer;
begin
  if (FItens = nil) or (FItens.Count = 0) then Exit;
  if Caso = nil then
  begin
    FItens.Clear;
    Exit;
  end;
  for I := FItens.Count - 1 downto 0 do
    if Caso.BuscarElementoQuadroLivrePorId(FItens[I]) = nil then
      FItens.Delete(I);
end;

function TCacheImagensQL.ObterBitmap(El: TElementoQuadroLivre): TBitmap;
var
  Idx, Tam: Integer;
  Assin: QWord;
  Item: TItemCacheImagemQL;
  PrecisaReconstruir: Boolean;
begin
  Result := nil;
  if (El = nil) or (El.Tipo <> teqImagem) or (El.ImagemBase64 = '') then Exit;

  Tam := Length(El.ImagemBase64);
  Assin := CalcularAssinaturaStrQL(El.ImagemBase64);

  Idx := FItens.IndexOf(El.Id);
  if Idx >= 0 then
    Item := TItemCacheImagemQL(FItens.Objects[Idx])
  else
  begin
    Item := TItemCacheImagemQL.Create;
    FItens.AddObject(El.Id, Item);
  end;

  if (Item.ImgBase = nil) or (Item.TamB64 <> Tam) or (Item.AssinaturaB64 <> Assin) then
  begin
    FreeAndNil(Item.BmpRender);
    FreeAndNil(Item.ImgBase);
    Item.ImgBase := DecodificarBase64ParaFPImageQL(El.ImagemBase64, El.ImagemMime);
    Item.TamB64 := Tam;
    Item.AssinaturaB64 := Assin;
  end;

  if Item.ImgBase = nil then Exit;

  PrecisaReconstruir :=
    (Item.BmpRender = nil) or
    (Item.RotacaoGraus <> (((El.RotacaoGraus mod 360) + 360) mod 360)) or
    (Item.EspelharH <> El.EspelharH) or
    (Item.EspelharV <> El.EspelharV) or
    (Item.Opacidade <> EnsureRange(El.Opacidade, 0, 100)) or
    (Abs(Item.CropEsq - El.CropEsq) > 0.0001) or
    (Abs(Item.CropTopo - El.CropTopo) > 0.0001) or
    (Abs(Item.CropDir - El.CropDir) > 0.0001) or
    (Abs(Item.CropBase - El.CropBase) > 0.0001) or
    (Item.RaioCanto <> EnsureRange(El.RaioCanto, 0, 50)) or
    (Item.Brilho <> EnsureRange(El.Brilho, -100, 100)) or
    (Item.Contraste <> EnsureRange(El.Contraste, -100, 100));

  if PrecisaReconstruir then
  begin
    FreeAndNil(Item.BmpRender);
    Item.RotacaoGraus := ((El.RotacaoGraus mod 360) + 360) mod 360;
    Item.EspelharH := El.EspelharH;
    Item.EspelharV := El.EspelharV;
    Item.Opacidade := EnsureRange(El.Opacidade, 0, 100);
    Item.CropEsq := El.CropEsq;
    Item.CropTopo := El.CropTopo;
    Item.CropDir := El.CropDir;
    Item.CropBase := El.CropBase;
    Item.RaioCanto := EnsureRange(El.RaioCanto, 0, 50);
    Item.Brilho := EnsureRange(El.Brilho, -100, 100);
    Item.Contraste := EnsureRange(El.Contraste, -100, 100);
    Item.BmpRender := GerarBitmapTransformadoQL(
      Item.ImgBase, Item.RotacaoGraus, Item.EspelharH, Item.EspelharV,
      Item.Opacidade, Item.CropEsq, Item.CropTopo, Item.CropDir, Item.CropBase,
      Item.RaioCanto, Item.Brilho, Item.Contraste
    );
  end;

  Result := Item.BmpRender;
end;

function TCacheImagensQL.ObterBitmapSemCrop(El: TElementoQuadroLivre; EscurecerFator: Double): TBitmap;
var
  Idx, Tam: Integer;
  Assin: QWord;
  Item: TItemCacheImagemQL;
begin
  Result := nil;
  if (El = nil) or (El.Tipo <> teqImagem) or (El.ImagemBase64 = '') then Exit;

  Tam := Length(El.ImagemBase64);
  Assin := CalcularAssinaturaStrQL(El.ImagemBase64);
  Idx := FItens.IndexOf(El.Id);
  if Idx >= 0 then
    Item := TItemCacheImagemQL(FItens.Objects[Idx])
  else
  begin
    Item := TItemCacheImagemQL.Create;
    FItens.AddObject(El.Id, Item);
  end;

  if (Item.ImgBase = nil) or (Item.TamB64 <> Tam) or (Item.AssinaturaB64 <> Assin) then
  begin
    FreeAndNil(Item.BmpRender);
    FreeAndNil(Item.ImgBase);
    Item.ImgBase := DecodificarBase64ParaFPImageQL(El.ImagemBase64, El.ImagemMime);
    Item.TamB64 := Tam;
    Item.AssinaturaB64 := Assin;
  end;

  if Item.ImgBase = nil then Exit;

  Result := GerarBitmapTransformadoQL(
    Item.ImgBase,
    ((El.RotacaoGraus mod 360) + 360) mod 360,
    El.EspelharH, El.EspelharV,
    100, 0.0, 0.0, 0.0, 0.0,
    0,
    EnsureRange(El.Brilho, -100, 100),
    EnsureRange(El.Contraste, -100, 100),
    EscurecerFator
  );
end;

function NormalizarHexCorQL(const S: string): string;
var
  T: string;
  I: Integer;
  C: Char;
begin
  Result := '';
  T := UpperCase(Trim(S));
  if T = '' then Exit;
  if T[1] = '#' then
    Delete(T, 1, 1);
  if Length(T) <> 6 then Exit;
  for I := 1 to 6 do
  begin
    C := T[I];
    if not (((C >= '0') and (C <= '9')) or ((C >= 'A') and (C <= 'F'))) then
      Exit;
  end;
  Result := '#' + T;
end;

function EscurecerCorQL(Cor: TColor; Fator: Double): TColor;
var
  RGBVal: LongInt;
  R, G, B: Integer;
begin
  RGBVal := ColorToRGB(Cor);
  R := EnsureRange(Round(Red(RGBVal) * Fator), 0, 255);
  G := EnsureRange(Round(Green(RGBVal) * Fator), 0, 255);
  B := EnsureRange(Round(Blue(RGBVal) * Fator), 0, 255);
  Result := RGBToColor(R, G, B);
end;

function CorBordaDerivadaDeFundo(CorFundo: TColor): TColor;
var
  RGBVal: LongInt;
  Lum: Double;
begin
  RGBVal := ColorToRGB(CorFundo);
  Lum := 0.299 * Red(RGBVal) + 0.587 * Green(RGBVal) + 0.114 * Blue(RGBVal);
  if Lum > 110 then
    Result := EscurecerCorQL(CorFundo, 0.72)
  else
    Result := RGBToColor(
      Min(255, Red(RGBVal) + 48),
      Min(255, Green(RGBVal) + 48),
      Min(255, Blue(RGBVal) + 48)
    );
end;

function ElementoSuportaAncora(El: TElementoQuadroLivre): Boolean;
begin
  Result := (El <> nil) and (El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqTexto, teqImagem]);
end;

procedure ObterPontoAncoraMundo(
  El: TElementoQuadroLivre;
  Ancora: TAncoraQuadroLivre;
  out AX, AY: Double
);
var
  MinX, MinY, MaxX, MaxY, CX, CY: Double;
begin
  AX := 0.0;
  AY := 0.0;
  if El = nil then Exit;
  El.ObterRetanguloMundo(MinX, MinY, MaxX, MaxY);
  CX := (MinX + MaxX) * 0.5;
  CY := (MinY + MaxY) * 0.5;
  case Ancora of
    ancTopo:
      begin
        AX := CX;
        AY := MinY;
      end;
    ancBase:
      begin
        AX := CX;
        AY := MaxY;
      end;
    ancEsquerda:
      begin
        AX := MinX;
        AY := CY;
      end;
    ancDireita:
      begin
        AX := MaxX;
        AY := CY;
      end;
  else
    begin
      AX := CX;
      AY := CY;
    end;
  end;
end;

procedure AtualizarConectoresVinculadosQL(Caso: TCaso);
var
  I: Integer;
  El, NoOrig, NoDest: TElementoQuadroLivre;
  X1, Y1, X2, Y2: Double;
begin
  if Caso = nil then Exit;
  for I := 0 to Caso.QuadroLivre.Count - 1 do
  begin
    El := Caso.QuadroLivre[I];
    if El.Tipo <> teqSeta then Continue;
    if (El.OrigemId = '') and (El.DestinoId = '') then Continue;

    X1 := El.X;
    Y1 := El.Y;
    X2 := El.X + El.Largura;
    Y2 := El.Y + El.Altura;

    if (El.OrigemId <> '') and (El.AncoraOrigem <> ancNenhuma) then
    begin
      NoOrig := Caso.BuscarElementoQuadroLivrePorId(El.OrigemId);
      if ElementoSuportaAncora(NoOrig) then
        ObterPontoAncoraMundo(NoOrig, El.AncoraOrigem, X1, Y1);
    end;

    if (El.DestinoId <> '') and (El.AncoraDestino <> ancNenhuma) then
    begin
      NoDest := Caso.BuscarElementoQuadroLivrePorId(El.DestinoId);
      if ElementoSuportaAncora(NoDest) then
        ObterPontoAncoraMundo(NoDest, El.AncoraDestino, X2, Y2);
    end;

    El.X := X1;
    El.Y := Y1;
    El.Largura := X2 - X1;
    El.Altura := Y2 - Y1;
  end;
end;

procedure AdicionarPtMundo(var Pts: TPtMundoArray; AX, AY: Double);
var
  N: Integer;
begin
  N := Length(Pts);
  if (N > 0) and (Abs(Pts[N - 1].X - AX) < 0.5) and (Abs(Pts[N - 1].Y - AY) < 0.5) then
    Exit;
  SetLength(Pts, N + 1);
  Pts[N].X := AX;
  Pts[N].Y := AY;
end;

procedure DirecaoNormalAncora(Ancora: TAncoraQuadroLivre; out DX, DY: Double);
begin
  case Ancora of
    ancTopo:     begin DX := 0.0;  DY := -1.0; end;
    ancBase:     begin DX := 0.0;  DY := 1.0;  end;
    ancEsquerda: begin DX := -1.0; DY := 0.0;  end;
    ancDireita:  begin DX := 1.0;  DY := 0.0;  end;
  else
    begin DX := 0.0; DY := 0.0; end;
  end;
end;

function AncoraEhHorizontal(Ancora: TAncoraQuadroLivre): Boolean;
begin
  Result := Ancora in [ancEsquerda, ancDireita];
end;

procedure SuavizarPolilinhaMundo(const RawPts: TPtMundoArray; RaioMax: Double; out OutPts: TPtMundoArray);
var
  I, K, Passos: Integer;
  PPrev, PCur, PNext: TPontoQuadroLivre;
  D1, D2, R, T, MT: Double;
  A1X, A1Y, A2X, A2Y, QX, QY: Double;
begin
  SetLength(OutPts, 0);
  if Length(RawPts) <= 2 then
  begin
    OutPts := Copy(RawPts);
    Exit;
  end;

  AdicionarPtMundo(OutPts, RawPts[0].X, RawPts[0].Y);
  Passos := 5;
  for I := 1 to High(RawPts) - 1 do
  begin
    PPrev := RawPts[I - 1];
    PCur := RawPts[I];
    PNext := RawPts[I + 1];
    D1 := Hypot(PCur.X - PPrev.X, PCur.Y - PPrev.Y);
    D2 := Hypot(PNext.X - PCur.X, PNext.Y - PCur.Y);
    R := Min(RaioMax, Min(D1, D2) * 0.42);
    if R < 2.0 then
    begin
      AdicionarPtMundo(OutPts, PCur.X, PCur.Y);
      Continue;
    end;
    A1X := PCur.X + (PPrev.X - PCur.X) * (R / D1);
    A1Y := PCur.Y + (PPrev.Y - PCur.Y) * (R / D1);
    A2X := PCur.X + (PNext.X - PCur.X) * (R / D2);
    A2Y := PCur.Y + (PNext.Y - PCur.Y) * (R / D2);

    AdicionarPtMundo(OutPts, A1X, A1Y);
    for K := 1 to Passos do
    begin
      T := K / Passos;
      MT := 1.0 - T;
      QX := MT * MT * A1X + 2.0 * MT * T * PCur.X + T * T * A2X;
      QY := MT * MT * A1Y + 2.0 * MT * T * PCur.Y + T * T * A2Y;
      AdicionarPtMundo(OutPts, QX, QY);
    end;
  end;
  AdicionarPtMundo(OutPts, RawPts[High(RawPts)].X, RawPts[High(RawPts)].Y);
end;

procedure CalcularRotaConectorMundo(El: TElementoQuadroLivre; out Pts: TPontoQuadroLivreArray);
const
  STUB = 24.0;
var
  X1, Y1, X2, Y2, DX, DY, MidX, MidY: Double;
  N1X, N1Y, N2X, N2Y, S1X, S1Y, S2X, S2Y: Double;
  Anc1, Anc2: TAncoraQuadroLivre;
  Raw: TPtMundoArray;
  H1, H2: Boolean;
begin
  SetLength(Pts, 0);
  if El = nil then Exit;

  X1 := El.X;
  Y1 := El.Y;
  X2 := El.X + El.Largura;
  Y2 := El.Y + El.Altura;

  if (El.EstiloConector = ecqReto) or (Hypot(X2 - X1, Y2 - Y1) < 12.0) then
  begin
    AdicionarPtMundo(Pts, X1, Y1);
    AdicionarPtMundo(Pts, X2, Y2);
    Exit;
  end;

  DX := X2 - X1;
  DY := Y2 - Y1;

  // Se já está praticamente alinhado na horizontal ou vertical sem inversão de âncora, usa linha limpa
  Anc1 := El.AncoraOrigem;
  Anc2 := El.AncoraDestino;

  if (Anc1 = ancNenhuma) and (Anc2 = ancNenhuma) then
  begin
    if (Abs(DX) < 4.0) or (Abs(DY) < 4.0) then
    begin
      AdicionarPtMundo(Pts, X1, Y1);
      AdicionarPtMundo(Pts, X2, Y2);
      Exit;
    end;
    SetLength(Raw, 0);
    AdicionarPtMundo(Raw, X1, Y1);
    if Abs(DX) >= Abs(DY) then
    begin
      MidX := (X1 + X2) * 0.5;
      AdicionarPtMundo(Raw, MidX, Y1);
      AdicionarPtMundo(Raw, MidX, Y2);
    end
    else
    begin
      MidY := (Y1 + Y2) * 0.5;
      AdicionarPtMundo(Raw, X1, MidY);
      AdicionarPtMundo(Raw, X2, MidY);
    end;
    AdicionarPtMundo(Raw, X2, Y2);
    SuavizarPolilinhaMundo(Raw, 10.0, Pts);
    Exit;
  end;

  // Infere âncora ausente caso apenas uma ponta esteja conectada
  if Anc1 = ancNenhuma then
  begin
    if Abs(DX) >= Abs(DY) then
    begin
      if DX >= 0 then Anc1 := ancDireita else Anc1 := ancEsquerda;
    end
    else
    begin
      if DY >= 0 then Anc1 := ancBase else Anc1 := ancTopo;
    end;
  end;
  if Anc2 = ancNenhuma then
  begin
    if Abs(DX) >= Abs(DY) then
    begin
      if DX >= 0 then Anc2 := ancEsquerda else Anc2 := ancDireita;
    end
    else
    begin
      if DY >= 0 then Anc2 := ancTopo else Anc2 := ancBase;
    end;
  end;

  DirecaoNormalAncora(Anc1, N1X, N1Y);
  DirecaoNormalAncora(Anc2, N2X, N2Y);
  S1X := X1 + N1X * STUB;
  S1Y := Y1 + N1Y * STUB;
  S2X := X2 + N2X * STUB;
  S2Y := Y2 + N2Y * STUB;

  H1 := AncoraEhHorizontal(Anc1);
  H2 := AncoraEhHorizontal(Anc2);

  SetLength(Raw, 0);
  AdicionarPtMundo(Raw, X1, Y1);

  if H1 and H2 then
  begin
    // Horizontal -> Horizontal
    if ((N1X > 0) and (X2 >= S1X + 4.0) and (N2X < 0)) or
       ((N1X < 0) and (X2 <= S1X - 4.0) and (N2X > 0)) then
    begin
      if Abs(Y2 - Y1) >= 4.0 then
      begin
        MidX := (X1 + X2) * 0.5;
        AdicionarPtMundo(Raw, MidX, Y1);
        AdicionarPtMundo(Raw, MidX, Y2);
      end;
    end
    else
    begin
      AdicionarPtMundo(Raw, S1X, S1Y);
      MidY := (Y1 + Y2) * 0.5;
      if Abs(Y2 - Y1) < 36.0 then
        MidY := Min(Y1, Y2) - 42.0;
      AdicionarPtMundo(Raw, S1X, MidY);
      AdicionarPtMundo(Raw, S2X, MidY);
      AdicionarPtMundo(Raw, S2X, S2Y);
    end;
  end
  else if (not H1) and (not H2) then
  begin
    // Vertical -> Vertical
    if ((N1Y > 0) and (Y2 >= S1Y + 4.0) and (N2Y < 0)) or
       ((N1Y < 0) and (Y2 <= S1Y - 4.0) and (N2Y > 0)) then
    begin
      if Abs(X2 - X1) >= 4.0 then
      begin
        MidY := (Y1 + Y2) * 0.5;
        AdicionarPtMundo(Raw, X1, MidY);
        AdicionarPtMundo(Raw, X2, MidY);
      end;
    end
    else
    begin
      AdicionarPtMundo(Raw, S1X, S1Y);
      MidX := (X1 + X2) * 0.5;
      if Abs(X2 - X1) < 36.0 then
        MidX := Max(X1, X2) + 42.0;
      AdicionarPtMundo(Raw, MidX, S1Y);
      AdicionarPtMundo(Raw, MidX, S2Y);
      AdicionarPtMundo(Raw, S2X, S2Y);
    end;
  end
  else if H1 and (not H2) then
  begin
    // Horizontal -> Vertical (cotovelo em L estilo Miro!)
    if (((N1X > 0) and (X2 >= X1 + 12.0)) or ((N1X < 0) and (X2 <= X1 - 12.0))) and
       (((N2Y < 0) and (Y1 <= Y2 - 12.0)) or ((N2Y > 0) and (Y1 >= Y2 + 12.0))) then
    begin
      AdicionarPtMundo(Raw, X2, Y1);
    end
    else
    begin
      AdicionarPtMundo(Raw, S1X, S1Y);
      AdicionarPtMundo(Raw, S1X, S2Y);
      AdicionarPtMundo(Raw, S2X, S2Y);
    end;
  end
  else
  begin
    // Vertical -> Horizontal (cotovelo em L estilo Miro!)
    if (((N1Y > 0) and (Y2 >= Y1 + 12.0)) or ((N1Y < 0) and (Y2 <= Y1 - 12.0))) and
       (((N2X < 0) and (X1 <= X2 - 12.0)) or ((N2X > 0) and (X1 >= X2 + 12.0))) then
    begin
      AdicionarPtMundo(Raw, X1, Y2);
    end
    else
    begin
      AdicionarPtMundo(Raw, S1X, S1Y);
      AdicionarPtMundo(Raw, S2X, S1Y);
      AdicionarPtMundo(Raw, S2X, S2Y);
    end;
  end;

  AdicionarPtMundo(Raw, X2, Y2);
  SuavizarPolilinhaMundo(Raw, 10.0, Pts);
end;

function EmpilharClipRectQL(ACanvas: TCanvas; const R: TRect): Integer;
begin
  Result := SaveDC(ACanvas.Handle);
  IntersectClipRect(ACanvas.Handle, R.Left, R.Top, R.Right, R.Bottom);
end;

procedure RestaurarClipRectQL(ACanvas: TCanvas; SavedDC: Integer);
begin
  if SavedDC <> 0 then
    RestoreDC(ACanvas.Handle, SavedDC);
end;

function DistPontoSegmento(PX, PY, AX, AY, BX, BY: Double): Double;
var
  DX, DY, Len2, T, ProjX, ProjY: Double;
begin
  DX := BX - AX;
  DY := BY - AY;
  Len2 := DX * DX + DY * DY;
  if Len2 < 1e-6 then
    Exit(Hypot(PX - AX, PY - AY));
  T := ((PX - AX) * DX + (PY - AY) * DY) / Len2;
  if T < 0.0 then T := 0.0
  else if T > 1.0 then T := 1.0;
  ProjX := AX + T * DX;
  ProjY := AY + T * DY;
  Result := Hypot(PX - ProjX, PY - ProjY);
end;

procedure OrdenarIndicesPorZ(Caso: TCaso; var Ordem: array of TIndiceOrdemQL);
var
  I, J, N: Integer;
  Chave: TIndiceOrdemQL;
begin
  N := Length(Ordem);
  if (Caso = nil) or (N = 0) then Exit;
  for I := 0 to N - 1 do
  begin
    Ordem[I].Idx := I;
    Ordem[I].ZOrdem := Caso.QuadroLivre[I].ZOrdem;
  end;
  // Insertion sort estável: preserva ordem de criação quando ZOrdem é igual
  for I := 1 to N - 1 do
  begin
    Chave := Ordem[I];
    J := I - 1;
    while (J >= 0) and (Ordem[J].ZOrdem > Chave.ZOrdem) do
    begin
      Ordem[J + 1] := Ordem[J];
      Dec(J);
    end;
    Ordem[J + 1] := Chave;
  end;
end;

procedure QuebrarPalavraLongaQL(
  ACanvas: TCanvas;
  const Palavra: string;
  LarguraMax: Integer;
  LinhasOut: TStringList
);
var
  Restante, Pedaco: string;
  Len, Cut: Integer;
begin
  Restante := Palavra;
  while Restante <> '' do
  begin
    if (LarguraTextoAC(ACanvas, Restante) <= LarguraMax) or (Length(Restante) <= 1) then
    begin
      LinhasOut.Add(Restante);
      Break;
    end;
    Len := Length(Restante);
    Cut := Len;
    while (Cut > 1) and (LarguraTextoAC(ACanvas, Copy(Restante, 1, Cut)) > LarguraMax) do
    begin
      Dec(Cut);
      // Evita cortar no meio de sequência UTF-8 multibyte
      while (Cut > 1) and ((Byte(Restante[Cut + 1]) and $C0) = $80) do
        Dec(Cut);
    end;
    if Cut < 1 then Cut := 1;
    Pedaco := Copy(Restante, 1, Cut);
    LinhasOut.Add(Pedaco);
    Delete(Restante, 1, Cut);
  end;
end;

procedure QuebrarTextoLinhasQL(
  ACanvas: TCanvas;
  const Texto: string;
  LarguraMax: Integer;
  LinhasOut: TStringList
);
var
  Paragrafos, Palavras: TStringList;
  I, J: Integer;
  LinhaAtual, Teste, Palavra: string;
begin
  LinhasOut.Clear;
  if (Texto = '') or (LarguraMax < 12) then Exit;

  Paragrafos := TStringList.Create;
  Palavras := TStringList.Create;
  try
    Paragrafos.Text := Texto;
    for I := 0 to Paragrafos.Count - 1 do
    begin
      if Trim(Paragrafos[I]) = '' then
      begin
        LinhasOut.Add('');
        Continue;
      end;
      Palavras.Clear;
      Palavras.Delimiter := ' ';
      Palavras.StrictDelimiter := True;
      Palavras.DelimitedText := Paragrafos[I];
      LinhaAtual := '';
      for J := 0 to Palavras.Count - 1 do
      begin
        Palavra := Palavras[J];
        if LinhaAtual = '' then
          Teste := Palavra
        else
          Teste := LinhaAtual + ' ' + Palavra;

        if LarguraTextoAC(ACanvas, Teste) <= LarguraMax then
          LinhaAtual := Teste
        else if LinhaAtual = '' then
          QuebrarPalavraLongaQL(ACanvas, Palavra, LarguraMax, LinhasOut)
        else
        begin
          LinhasOut.Add(LinhaAtual);
          if LarguraTextoAC(ACanvas, Palavra) <= LarguraMax then
            LinhaAtual := Palavra
          else
          begin
            QuebrarPalavraLongaQL(ACanvas, Palavra, LarguraMax, LinhasOut);
            LinhaAtual := '';
          end;
        end;
      end;
      if LinhaAtual <> '' then
        LinhasOut.Add(LinhaAtual);
    end;
  finally
    Palavras.Free;
    Paragrafos.Free;
  end;
end;

procedure DesenharTextoCentralizadoQL(
  ACanvas: TCanvas;
  const R: TRect;
  const Texto: string;
  CorTexto: TColor;
  TamFonte: Integer;
  AlinharEsquerda: Boolean;
  AutoAjustarFonte: Boolean = False
);
var
  Linhas: TStringList;
  I, AltLinha, AltTotal, YAtual, XTexto, LargLinha, SavedDC, TamAtual, AltDisp: Integer;
  RInterno: TRect;
begin
  if Trim(Texto) = '' then Exit;
  RInterno := Rect(R.Left + 8, R.Top + 6, R.Right - 8, R.Bottom - 6);
  if (RInterno.Right <= RInterno.Left) or (RInterno.Bottom <= RInterno.Top) then Exit;

  AltDisp := RInterno.Bottom - RInterno.Top;
  TamAtual := Max(6, TamFonte);

  ACanvas.Font.Name := 'default';
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := CorTexto;
  ACanvas.Brush.Style := bsClear;

  Linhas := TStringList.Create;
  try
    // Em post-its, reduz suavemente a fonte se o texto exceder a altura disponível
    repeat
      ACanvas.Font.Size := TamAtual;
      QuebrarTextoLinhasQL(ACanvas, Texto, RInterno.Right - RInterno.Left, Linhas);
      AltLinha := Max(11, ACanvas.TextHeight('Ag') + 2);
      AltTotal := Linhas.Count * AltLinha;
      if (not AutoAjustarFonte) or (AltTotal <= AltDisp) or (TamAtual <= 7) then
        Break;
      Dec(TamAtual);
    until False;

    if Linhas.Count = 0 then Exit;

    if AlinharEsquerda then
      YAtual := RInterno.Top
    else
      YAtual := RInterno.Top + Max(0, (AltDisp - AltTotal) div 2);

    SavedDC := EmpilharClipRectQL(ACanvas, RInterno);
    try
      for I := 0 to Linhas.Count - 1 do
      begin
        if YAtual > RInterno.Bottom then Break;
        LargLinha := LarguraTextoAC(ACanvas, Linhas[I]);
        if AlinharEsquerda then
          XTexto := RInterno.Left
        else
          XTexto := RInterno.Left + Max(0, ((RInterno.Right - RInterno.Left) - LargLinha) div 2);
        DesenharTextoAC(ACanvas, XTexto, YAtual, Linhas[I]);
        Inc(YAtual, AltLinha);
      end;
    finally
      RestaurarClipRectQL(ACanvas, SavedDC);
    end;
  finally
    Linhas.Free;
  end;
end;

procedure DesenharAncorasElementoQL(
  ACanvas: TCanvas;
  El: TElementoQuadroLivre;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  AncoraDestacada: TAncoraQuadroLivre
);
var
  A: TAncoraQuadroLivre;
  AX, AY: Double;
  SX, SY, Raio: Integer;
  CorDestaque: TColor;
begin
  if not ElementoSuportaAncora(El) then Exit;
  if TemaEscuro then
    CorDestaque := $00F2A75A
  else
    CorDestaque := $00D86F1D;

  for A := ancTopo to ancDireita do
  begin
    ObterPontoAncoraMundo(El, A, AX, AY);
    SX := Round((AX + OffsetX) * Zoom);
    SY := Round((AY + OffsetY) * Zoom);
    if A = AncoraDestacada then
    begin
      Raio := 6;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Width := 2;
      ACanvas.Pen.Color := clWhite;
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := CorDestaque;
      ACanvas.Ellipse(SX - Raio, SY - Raio, SX + Raio, SY + Raio);
    end
    else
    begin
      Raio := 4;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Width := 1;
      ACanvas.Pen.Color := CorDestaque;
      ACanvas.Brush.Style := bsSolid;
      if TemaEscuro then ACanvas.Brush.Color := $00262421 else ACanvas.Brush.Color := clWhite;
      ACanvas.Ellipse(SX - Raio, SY - Raio, SX + Raio, SY + Raio);
    end;
  end;
end;

procedure DesenharElementoQL(
  ACanvas: TCanvas;
  El: TElementoQuadroLivre;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  TamanhoFonteBase: Integer;
  Selecionado, EmHover, Rascunho: Boolean;
  MostrarAlcas: Boolean = True;
  CacheImagens: TCacheImagensQL = nil
);
var
  CorPadraoBorda, CorBorda, CorFundo, CorTxt, CorSel, CorSombra: TColor;
  EspPx, X1, Y1, X2, Y2, RaioCanto, TamFonte, MX, MY, Tw, Th, SombraDx, SombraDy: Integer;
  R, RRot, RSombra: TRect;
  Ang, CompPonta, Ang1, Ang2, CompTotal, Metade, Acum, SegLen, Frac: Double;
  Ponta: array[0..2] of TPoint;
  PtsTela: array of TPoint;
  RotaMundo: TPtMundoArray;
  I, N: Integer;
  HexBorda, HexFundo: string;
  LastP1, LastP2: TPoint;
  BmpImg: TBitmap;
begin
  if El = nil then Exit;

  if TemaEscuro then
  begin
    CorPadraoBorda := $00EAE4DC;
    CorSel := $00F2A75A;
    CorSombra := $00141210;
  end
  else
  begin
    CorPadraoBorda := $002A241E;
    CorSel := $00D86F1D;
    CorSombra := $00D8D2C9;
  end;

  HexBorda := NormalizarHexCorQL(El.CorBordaHex);
  HexFundo := NormalizarHexCorQL(El.CorFundoHex);

  if HexBorda <> '' then
    CorBorda := HexParaCor(HexBorda, CorPadraoBorda)
  else
    CorBorda := CorPadraoBorda;

  EspPx := Max(1, Round(EnsureRange(El.Espessura, 1, 8) * Zoom));
  TamFonte := Max(7, Round((TamanhoFonteBase + 1) * Zoom));

  case El.Tipo of
    teqPostIt:
      begin
        X1 := Round((Min(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y1 := Round((Min(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        X2 := Round((Max(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y2 := Round((Max(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        R := Rect(X1, Y1, X2, Y2);

        if HexFundo <> '' then
          CorFundo := HexParaCor(HexFundo, HexParaCor(COR_POSTIT_PADRAO_HEX, clYellow))
        else
          CorFundo := HexParaCor(COR_POSTIT_PADRAO_HEX, clYellow);

        // Sombra sutil estilo Miro
        SombraDx := Max(2, Round(3 * Zoom));
        SombraDy := Max(3, Round(4 * Zoom));
        RSombra := Rect(R.Left + SombraDx, R.Top + SombraDy, R.Right + SombraDx, R.Bottom + SombraDy);
        ACanvas.Brush.Style := bsSolid;
        ACanvas.Brush.Color := CorSombra;
        ACanvas.Pen.Style := psClear;
        RaioCanto := Min(Max(3, Round(6 * Zoom)), Min(Abs(X2 - X1), Abs(Y2 - Y1)) div 4);
        ACanvas.RoundRect(RSombra.Left, RSombra.Top, RSombra.Right, RSombra.Bottom, RaioCanto, RaioCanto);

        // Corpo do post-it
        ACanvas.Brush.Style := bsSolid;
        ACanvas.Brush.Color := CorFundo;
        ACanvas.Pen.Style := psSolid;
        if HexBorda <> '' then
        begin
          ACanvas.Pen.Color := CorBorda;
          ACanvas.Pen.Width := EspPx;
        end
        else
        begin
          ACanvas.Pen.Color := CorBordaDerivadaDeFundo(CorFundo);
          ACanvas.Pen.Width := Max(1, Round(Zoom));
        end;
        ACanvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, RaioCanto, RaioCanto);

        CorTxt := CorTextoContraste(CorFundo);
        if Trim(El.Texto) <> '' then
          DesenharTextoCentralizadoQL(ACanvas, R, El.Texto, CorTxt, TamFonte, False, True)
        else if not Rascunho then
        begin
          ACanvas.Font.Name := 'default';
          ACanvas.Font.Style := [fsItalic];
          ACanvas.Font.Size := Max(7, TamFonte - 1);
          ACanvas.Font.Color := EscurecerCorQL(CorFundo, 0.55);
          ACanvas.Brush.Style := bsClear;
          Tw := ACanvas.TextWidth('Nota...');
          Th := ACanvas.TextHeight('Ag');
          ACanvas.TextOut(R.Left + Max(8, ((R.Right - R.Left) - Tw) div 2),
                          R.Top + Max(6, ((R.Bottom - R.Top) - Th) div 2), 'Nota...');
        end;
      end;

    teqRetangulo:
      begin
        X1 := Round((Min(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y1 := Round((Min(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        X2 := Round((Max(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y2 := Round((Max(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        R := Rect(X1, Y1, X2, Y2);

        if HexFundo <> '' then
        begin
          CorFundo := HexParaCor(HexFundo, clWhite);
          ACanvas.Brush.Style := bsSolid;
          ACanvas.Brush.Color := CorFundo;
          CorTxt := CorTextoContraste(CorFundo);
          if HexBorda = '' then
            CorBorda := CorBordaDerivadaDeFundo(CorFundo);
        end
        else
        begin
          ACanvas.Brush.Style := bsClear;
          CorTxt := CorBorda;
        end;

        ACanvas.Pen.Style := psSolid;
        ACanvas.Pen.Color := CorBorda;
        ACanvas.Pen.Width := EspPx;
        RaioCanto := Min(Max(6, Round(12 * Zoom)), Min(Abs(X2 - X1), Abs(Y2 - Y1)) div 3);
        ACanvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, RaioCanto, RaioCanto);

        if Trim(El.Texto) <> '' then
          DesenharTextoCentralizadoQL(ACanvas, R, El.Texto, CorTxt, TamFonte, False, True);
      end;

    teqElipse:
      begin
        X1 := Round((Min(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y1 := Round((Min(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        X2 := Round((Max(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y2 := Round((Max(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        R := Rect(X1, Y1, X2, Y2);

        if HexFundo <> '' then
        begin
          CorFundo := HexParaCor(HexFundo, clWhite);
          ACanvas.Brush.Style := bsSolid;
          ACanvas.Brush.Color := CorFundo;
          CorTxt := CorTextoContraste(CorFundo);
          if HexBorda = '' then
            CorBorda := CorBordaDerivadaDeFundo(CorFundo);
        end
        else
        begin
          ACanvas.Brush.Style := bsClear;
          CorTxt := CorBorda;
        end;

        ACanvas.Pen.Style := psSolid;
        ACanvas.Pen.Color := CorBorda;
        ACanvas.Pen.Width := EspPx;
        ACanvas.Ellipse(R.Left, R.Top, R.Right, R.Bottom);

        if Trim(El.Texto) <> '' then
          DesenharTextoCentralizadoQL(
            ACanvas,
            Rect(
              R.Left + Round((R.Right - R.Left) * 0.14),
              R.Top + Round((R.Bottom - R.Top) * 0.14),
              R.Right - Round((R.Right - R.Left) * 0.14),
              R.Bottom - Round((R.Bottom - R.Top) * 0.14)
            ),
            El.Texto, CorTxt, TamFonte, False, True
          );
      end;

    teqSeta:
      begin
        CalcularRotaConectorMundo(El, RotaMundo);
        N := Length(RotaMundo);
        if N >= 2 then
        begin
          SetLength(PtsTela, N);
          for I := 0 to N - 1 do
          begin
            PtsTela[I].X := Round((RotaMundo[I].X + OffsetX) * Zoom);
            PtsTela[I].Y := Round((RotaMundo[I].Y + OffsetY) * Zoom);
          end;

          ACanvas.Pen.Style := psSolid;
          ACanvas.Pen.Color := CorBorda;
          ACanvas.Pen.Width := EspPx;
          ACanvas.Polyline(PtsTela);

          // Ponta da seta orientada pelo último segmento não degenerado
          LastP2 := PtsTela[N - 1];
          LastP1 := PtsTela[N - 2];
          I := N - 2;
          while (I > 0) and (Hypot(LastP2.X - LastP1.X, LastP2.Y - LastP1.Y) < 2.0) do
          begin
            Dec(I);
            LastP1 := PtsTela[I];
          end;

          if Hypot(LastP2.X - LastP1.X, LastP2.Y - LastP1.Y) >= 3.0 then
          begin
            Ang := ArcTan2(LastP2.Y - LastP1.Y, LastP2.X - LastP1.X);
            CompPonta := Max(9.0, (10.0 + El.Espessura * 1.6) * Zoom);
            Ang1 := Ang + Pi - 0.42;
            Ang2 := Ang + Pi + 0.42;
            Ponta[0] := LastP2;
            Ponta[1] := Point(LastP2.X + Round(Cos(Ang1) * CompPonta), LastP2.Y + Round(Sin(Ang1) * CompPonta));
            Ponta[2] := Point(LastP2.X + Round(Cos(Ang2) * CompPonta), LastP2.Y + Round(Sin(Ang2) * CompPonta));
            ACanvas.Brush.Style := bsSolid;
            ACanvas.Brush.Color := CorBorda;
            ACanvas.Pen.Width := 1;
            ACanvas.Polygon(Ponta);
          end;

          if Trim(El.Texto) <> '' then
          begin
            // Encontra o ponto médio ao longo do comprimento da rota
            CompTotal := 0.0;
            for I := 0 to N - 2 do
              CompTotal := CompTotal + Hypot(PtsTela[I + 1].X - PtsTela[I].X, PtsTela[I + 1].Y - PtsTela[I].Y);
            MX := (PtsTela[0].X + PtsTela[N - 1].X) div 2;
            MY := (PtsTela[0].Y + PtsTela[N - 1].Y) div 2;
            if CompTotal > 1.0 then
            begin
              Metade := CompTotal * 0.5;
              Acum := 0.0;
              for I := 0 to N - 2 do
              begin
                SegLen := Hypot(PtsTela[I + 1].X - PtsTela[I].X, PtsTela[I + 1].Y - PtsTela[I].Y);
                if Acum + SegLen >= Metade then
                begin
                  if SegLen > 0.001 then
                    Frac := (Metade - Acum) / SegLen
                  else
                    Frac := 0.0;
                  MX := Round(PtsTela[I].X + (PtsTela[I + 1].X - PtsTela[I].X) * Frac);
                  MY := Round(PtsTela[I].Y + (PtsTela[I + 1].Y - PtsTela[I].Y) * Frac);
                  Break;
                end;
                Acum := Acum + SegLen;
              end;
            end;

            ACanvas.Font.Name := 'default';
            ACanvas.Font.Style := [];
            ACanvas.Font.Size := Max(7, Round(TamanhoFonteBase * Zoom));
            Tw := LarguraTextoAC(ACanvas, El.Texto) + 12;
            Th := ACanvas.TextHeight('Ag') + 6;
            RRot := Rect(MX - Tw div 2, MY - Th div 2 - 2, MX + Tw div 2, MY + Th div 2 - 2);
            ACanvas.Brush.Style := bsSolid;
            if TemaEscuro then
              ACanvas.Brush.Color := $00262421
            else
              ACanvas.Brush.Color := $00FAF8F5;
            ACanvas.Pen.Style := psSolid;
            ACanvas.Pen.Width := 1;
            ACanvas.Pen.Color := CorBorda;
            ACanvas.RoundRect(RRot.Left, RRot.Top, RRot.Right, RRot.Bottom, 6, 6);
            ACanvas.Brush.Style := bsClear;
            ACanvas.Font.Color := CorBorda;
            DesenharTextoAC(ACanvas, RRot.Left + 6, RRot.Top + 3, El.Texto);
          end;
        end;
      end;

    teqTexto:
      begin
        X1 := Round((Min(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y1 := Round((Min(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        X2 := Round((Max(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y2 := Round((Max(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        R := Rect(X1, Y1, X2, Y2);

        if HexFundo <> '' then
        begin
          CorFundo := HexParaCor(HexFundo, clWhite);
          ACanvas.Brush.Style := bsSolid;
          ACanvas.Brush.Color := CorFundo;
          if HexBorda <> '' then
          begin
            ACanvas.Pen.Style := psSolid;
            ACanvas.Pen.Color := CorBorda;
            ACanvas.Pen.Width := Max(1, EspPx);
          end
          else
            ACanvas.Pen.Style := psClear;
          ACanvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, 6, 6);
          CorTxt := CorTextoContraste(CorFundo);
        end
        else
          CorTxt := CorBorda;

        if Trim(El.Texto) <> '' then
          DesenharTextoCentralizadoQL(ACanvas, R, El.Texto, CorTxt, TamFonte + 1, True)
        else
        begin
          ACanvas.Font.Name := 'default';
          ACanvas.Font.Style := [fsItalic];
          ACanvas.Font.Size := TamFonte;
          ACanvas.Font.Color := $00888888;
          ACanvas.Brush.Style := bsClear;
          ACanvas.TextOut(R.Left + 6, R.Top + 6, 'Texto...');
        end;
      end;

    teqTracoLivre:
      begin
        if Length(El.Pontos) = 1 then
        begin
          X1 := Round((El.X + El.Pontos[0].X + OffsetX) * Zoom);
          Y1 := Round((El.Y + El.Pontos[0].Y + OffsetY) * Zoom);
          ACanvas.Brush.Style := bsSolid;
          ACanvas.Brush.Color := CorBorda;
          ACanvas.Pen.Style := psSolid;
          ACanvas.Pen.Color := CorBorda;
          ACanvas.Pen.Width := 1;
          ACanvas.Ellipse(X1 - Max(1, EspPx div 2), Y1 - Max(1, EspPx div 2),
                          X1 + Max(2, EspPx div 2), Y1 + Max(2, EspPx div 2));
        end
        else if Length(El.Pontos) >= 2 then
        begin
          SetLength(PtsTela, Length(El.Pontos));
          for I := 0 to High(El.Pontos) do
          begin
            PtsTela[I].X := Round((El.X + El.Pontos[I].X + OffsetX) * Zoom);
            PtsTela[I].Y := Round((El.Y + El.Pontos[I].Y + OffsetY) * Zoom);
          end;
          ACanvas.Pen.Style := psSolid;
          ACanvas.Pen.Color := CorBorda;
          ACanvas.Pen.Width := EspPx;
          ACanvas.Polyline(PtsTela);
        end;
      end;

    teqImagem:
      begin
        X1 := Round((Min(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y1 := Round((Min(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        X2 := Round((Max(El.X, El.X + El.Largura) + OffsetX) * Zoom);
        Y2 := Round((Max(El.Y, El.Y + El.Altura) + OffsetY) * Zoom);
        R := Rect(X1, Y1, X2, Y2);

        BmpImg := nil;
        if CacheImagens <> nil then
          BmpImg := CacheImagens.ObterBitmap(El);

        if (BmpImg <> nil) and (BmpImg.Width > 0) and (BmpImg.Height > 0) then
        begin
          ACanvas.StretchDraw(R, BmpImg);
        end
        else
        begin
          ACanvas.Brush.Style := bsSolid;
          if TemaEscuro then ACanvas.Brush.Color := $002E2A26 else ACanvas.Brush.Color := $00ECE8E1;
          ACanvas.Pen.Style := psDash;
          ACanvas.Pen.Color := CorPadraoBorda;
          ACanvas.Pen.Width := 1;
          ACanvas.Rectangle(R);
          ACanvas.Font.Name := 'default';
          ACanvas.Font.Style := [];
          ACanvas.Font.Size := Max(8, TamFonte - 1);
          ACanvas.Font.Color := CorPadraoBorda;
          ACanvas.Brush.Style := bsClear;
          Tw := ACanvas.TextWidth('Imagem');
          Th := ACanvas.TextHeight('Imagem');
          ACanvas.TextOut(R.Left + (R.Right - R.Left - Tw) div 2,
                          R.Top + (R.Bottom - R.Top - Th) div 2, 'Imagem');
        end;

        // Borda opcional quando o usuário escolhe uma cor de borda para a imagem
        if HexBorda <> '' then
        begin
          ACanvas.Brush.Style := bsClear;
          ACanvas.Pen.Style := psSolid;
          ACanvas.Pen.Color := CorBorda;
          ACanvas.Pen.Width := EspPx;
          if El.RaioCanto >= 50 then
            ACanvas.Ellipse(R)
          else if El.RaioCanto > 0 then
          begin
            I := Round(Min(R.Right - R.Left, R.Bottom - R.Top) * (EnsureRange(El.RaioCanto, 0, 50) / 100.0) * 2.0);
            ACanvas.RoundRect(R, I, I);
          end
          else
            ACanvas.Rectangle(R);
        end;
      end;
  end;

  // Destaque de seleção ou hover (não desenha em rascunho)
  if (not Rascunho) and (Selecionado or EmHover) then
  begin
    if El.Tipo = teqSeta then
    begin
      X1 := Round((El.X + OffsetX) * Zoom);
      Y1 := Round((El.Y + OffsetY) * Zoom);
      X2 := Round((El.X + El.Largura + OffsetX) * Zoom);
      Y2 := Round((El.Y + El.Altura + OffsetY) * Zoom);
      if Selecionado and MostrarAlcas then
      begin
        ACanvas.Pen.Style := psSolid;
        ACanvas.Pen.Width := 2;
        ACanvas.Pen.Color := CorSel;
        ACanvas.Brush.Style := bsSolid;
        if El.OrigemId <> '' then
          ACanvas.Brush.Color := CorSel
        else if TemaEscuro then
          ACanvas.Brush.Color := $00262421
        else
          ACanvas.Brush.Color := clWhite;
        ACanvas.Ellipse(X1 - 5, Y1 - 5, X1 + 5, Y1 + 5);

        if El.DestinoId <> '' then
          ACanvas.Brush.Color := CorSel
        else if TemaEscuro then
          ACanvas.Brush.Color := $00262421
        else
          ACanvas.Brush.Color := clWhite;
        ACanvas.Ellipse(X2 - 5, Y2 - 5, X2 + 5, Y2 + 5);
      end
      else
      begin
        CalcularRotaConectorMundo(El, RotaMundo);
        N := Length(RotaMundo);
        if N >= 2 then
        begin
          SetLength(PtsTela, N);
          for I := 0 to N - 1 do
          begin
            PtsTela[I].X := Round((RotaMundo[I].X + OffsetX) * Zoom);
            PtsTela[I].Y := Round((RotaMundo[I].Y + OffsetY) * Zoom);
          end;
          if Selecionado then
          begin
            ACanvas.Pen.Style := psDash;
            ACanvas.Pen.Width := 2;
          end
          else
          begin
            ACanvas.Pen.Style := psDot;
            ACanvas.Pen.Width := 1;
          end;
          ACanvas.Pen.Color := CorSel;
          ACanvas.Polyline(PtsTela);
        end;
      end;
    end
    else
    begin
      X1 := Round((Min(El.X, El.X + El.Largura) + OffsetX) * Zoom) - 4;
      Y1 := Round((Min(El.Y, El.Y + El.Altura) + OffsetY) * Zoom) - 4;
      X2 := Round((Max(El.X, El.X + El.Largura) + OffsetX) * Zoom) + 4;
      Y2 := Round((Max(El.Y, El.Y + El.Altura) + OffsetY) * Zoom) + 4;

      ACanvas.Brush.Style := bsClear;
      ACanvas.Pen.Color := CorSel;
      ACanvas.Pen.Width := 1;
      if Selecionado then
        ACanvas.Pen.Style := psDash
      else
        ACanvas.Pen.Style := psDot;
      ACanvas.Rectangle(X1, Y1, X2, Y2);

      // Alças de redimensionamento nos 4 cantos (apenas quando seleção única)
      if Selecionado and MostrarAlcas and (El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqTexto, teqImagem]) then
      begin
        ACanvas.Pen.Style := psSolid;
        ACanvas.Pen.Width := 1;
        ACanvas.Pen.Color := CorSel;
        ACanvas.Brush.Style := bsSolid;
        if TemaEscuro then ACanvas.Brush.Color := $00262421 else ACanvas.Brush.Color := clWhite;
        ACanvas.Rectangle(X1 - ALCA_TAM_PX div 2, Y1 - ALCA_TAM_PX div 2,
                          X1 + ALCA_TAM_PX div 2, Y1 + ALCA_TAM_PX div 2);
        ACanvas.Rectangle(X2 - ALCA_TAM_PX div 2, Y1 - ALCA_TAM_PX div 2,
                          X2 + ALCA_TAM_PX div 2, Y1 + ALCA_TAM_PX div 2);
        ACanvas.Rectangle(X1 - ALCA_TAM_PX div 2, Y2 - ALCA_TAM_PX div 2,
                          X1 + ALCA_TAM_PX div 2, Y2 + ALCA_TAM_PX div 2);
        ACanvas.Rectangle(X2 - ALCA_TAM_PX div 2, Y2 - ALCA_TAM_PX div 2,
                          X2 + ALCA_TAM_PX div 2, Y2 + ALCA_TAM_PX div 2);
      end;
    end;
  end;
end;

procedure RenderizarQuadroLivreEmCanvas(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  MostrarGrade: Boolean;
  TamanhoGrade: Integer;
  LarguraPx, AlturaPx: Integer;
  const SelId, HoverId: string;
  TamanhoFonteBase: Integer;
  ElRascunho: TElementoQuadroLivre = nil;
  const MostrarAncorasNoId: string = '';
  const AncoraAlvoId: string = '';
  AncoraAtiva: TAncoraQuadroLivre = ancNenhuma;
  const SelIds: TStrings = nil;
  CacheImagens: TCacheImagensQL = nil;
  CorFundoOverride: TColor = clNone
);
var
  CorFundo, CorGrade, CorTxtVazio: TColor;
  PassoPx, StartX, StartY, GX, GY, I: Integer;
  Ordem: array of TIndiceOrdemQL;
  El, ElAnc: TElementoQuadroLivre;
  MsgVazio: string;
  Tw: Integer;
  EstaSel, MultiSel, TemImagem: Boolean;
  CacheUsado, CacheTemp: TCacheImagensQL;
begin
  if TemaEscuro then
  begin
    CorFundo := $0022201D;
    CorGrade := $00302E2A;
    CorTxtVazio := $0098938B;
  end
  else
  begin
    CorFundo := $00FAF8F5;
    CorGrade := $00EAE6DF;
    CorTxtVazio := $007B756D;
  end;

  if CorFundoOverride <> clNone then
    CorFundo := CorFundoOverride;

  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := CorFundo;
  ACanvas.FillRect(0, 0, LarguraPx, AlturaPx);

  // Grade discreta
  if MostrarGrade and (TamanhoGrade >= 8) then
  begin
    PassoPx := Max(10, Round(TamanhoGrade * Zoom));
    if PassoPx >= 10 then
    begin
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Color := CorGrade;
      ACanvas.Pen.Width := 1;
      StartX := Round(OffsetX * Zoom) mod PassoPx;
      if StartX < 0 then Inc(StartX, PassoPx);
      StartY := Round(OffsetY * Zoom) mod PassoPx;
      if StartY < 0 then Inc(StartY, PassoPx);
      GX := StartX;
      while GX < LarguraPx do
      begin
        ACanvas.MoveTo(GX, 0);
        ACanvas.LineTo(GX, AlturaPx);
        Inc(GX, PassoPx);
      end;
      GY := StartY;
      while GY < AlturaPx do
      begin
        ACanvas.MoveTo(0, GY);
        ACanvas.LineTo(LarguraPx, GY);
        Inc(GY, PassoPx);
      end;
    end;
  end;

  if (Caso = nil) or ((Caso.QuadroLivre.Count = 0) and (ElRascunho = nil)) then
  begin
    ACanvas.Font.Name := 'default';
    ACanvas.Font.Style := [];
    ACanvas.Font.Size := Max(10, TamanhoFonteBase);
    ACanvas.Font.Color := CorTxtVazio;
    ACanvas.Brush.Style := bsClear;
    MsgVazio := 'Quadro Branco vazio — escolha Post-it (N), Formas (R/O), Texto (T), Seta (A) ou Imagem (I) à esquerda.';
    Tw := ACanvas.TextWidth(MsgVazio);
    ACanvas.TextOut(Max(20, (LarguraPx - Tw) div 2), Max(40, AlturaPx div 2 - 12), MsgVazio);
    Exit;
  end;

  // Garante conectores sincronizados antes do desenho
  AtualizarConectoresVinculadosQL(Caso);

  CacheTemp := nil;
  CacheUsado := CacheImagens;
  if CacheUsado <> nil then
    CacheUsado.PodarAusentes(Caso)
  else
  begin
    TemImagem := False;
    for I := 0 to Caso.QuadroLivre.Count - 1 do
      if Caso.QuadroLivre[I].Tipo = teqImagem then
      begin
        TemImagem := True;
        Break;
      end;
    if TemImagem then
    begin
      CacheTemp := TCacheImagensQL.Create;
      CacheUsado := CacheTemp;
    end;
  end;

  try
    SetLength(Ordem, Caso.QuadroLivre.Count);
    OrdenarIndicesPorZ(Caso, Ordem);

    MultiSel := (SelIds <> nil) and (SelIds.Count > 1);
    for I := 0 to High(Ordem) do
    begin
      El := Caso.QuadroLivre[Ordem[I].Idx];
      if (SelIds <> nil) and (SelIds.Count > 0) then
        EstaSel := SelIds.IndexOf(El.Id) >= 0
      else
        EstaSel := (SelId <> '') and (El.Id = SelId);
      DesenharElementoQL(
        ACanvas, El, OffsetX, OffsetY, Zoom, TemaEscuro, TamanhoFonteBase,
        EstaSel,
        (HoverId <> '') and (El.Id = HoverId),
        False,
        not MultiSel,
        CacheUsado
      );
    end;

    // Exibe pontos de âncora quando a ferramenta seta está sobre um nó ou encaixando
    if (MostrarAncorasNoId <> '') then
    begin
      ElAnc := Caso.BuscarElementoQuadroLivrePorId(MostrarAncorasNoId);
      if ElAnc <> nil then
      begin
        if MostrarAncorasNoId = AncoraAlvoId then
          DesenharAncorasElementoQL(ACanvas, ElAnc, OffsetX, OffsetY, Zoom, TemaEscuro, AncoraAtiva)
        else
          DesenharAncorasElementoQL(ACanvas, ElAnc, OffsetX, OffsetY, Zoom, TemaEscuro, ancNenhuma);
      end;
    end
    else if (AncoraAlvoId <> '') then
    begin
      ElAnc := Caso.BuscarElementoQuadroLivrePorId(AncoraAlvoId);
      if ElAnc <> nil then
        DesenharAncorasElementoQL(ACanvas, ElAnc, OffsetX, OffsetY, Zoom, TemaEscuro, AncoraAtiva);
    end;

    if ElRascunho <> nil then
      DesenharElementoQL(
        ACanvas, ElRascunho, OffsetX, OffsetY, Zoom, TemaEscuro, TamanhoFonteBase,
        False, False, True, True, CacheUsado
      );
  finally
    CacheTemp.Free;
  end;
end;

{ TQuadroLivreCanvas }

constructor TQuadroLivreCanvas.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csClickEvents, csDoubleClicks];
  DoubleBuffered := True;
  TabStop := True;
  FTemaEscuro := True;
  FMostrarGrade := True;
  FSnapGrade := False;
  FTamanhoGrade := 24;
  FTamanhoFonteBase := 10;
  FOffsetX := 0.0;
  FOffsetY := 0.0;
  FZoom := 1.0;
  FFerramenta := fqlSelecionar;
  FCorBordaAtivaHex := '';
  FCorFundoAtivaHex := '';
  FCorPostItAtivaHex := COR_POSTIT_PADRAO_HEX;
  FEspessuraAtiva := 2;
  FEstiloConectorAtivo := ecqOrtogonal;
  FAlcaAtiva := aqlNenhuma;
  FAncoraAlvoId := '';
  FAncoraAtiva := ancNenhuma;
  FMostrarAncorasNoId := '';
  FElRascunho := nil;
  FPopElemento := nil;
  FPopFundo := nil;
  FElementosSelIds := TStringList.Create;
  FElementosSelIds.Duplicates := dupIgnore;
  FElementosSelIds.CaseSensitive := True;
  FLacoBaseIds := TStringList.Create;
  FLacoBaseIds.Duplicates := dupIgnore;
  FLacoBaseIds.CaseSensitive := True;
  FClipboardJSON := '';
  FContadorColagem := 0;
  FSelecionandoLaco := False;
  FLacoAddShift := False;
  FCliqueEmJaSelecionado := False;
  FIdClicadoNoArrasto := '';
  FCacheImagens := TCacheImagensQL.Create;
  FModoCrop := False;
  FCropElId := '';
  FCropArrastando := False;
  FCropAlcaAtiva := acqNenhuma;
  FCropBmpInteiro := nil;
  FCropBmpEscurecido := nil;
end;

destructor TQuadroLivreCanvas.Destroy;
begin
  LiberarBitmapsCrop;
  FreeAndNil(FCacheImagens);
  FreeAndNil(FElRascunho);
  FreeAndNil(FElementosSelIds);
  FreeAndNil(FLacoBaseIds);
  inherited Destroy;
end;

procedure TQuadroLivreCanvas.SetCaso(AValue: TCaso);
begin
  FCaso := AValue;
  if FCacheImagens <> nil then
    FCacheImagens.Limpar;
  LimparSelecaoEInteracao;
  Invalidate;
end;

procedure TQuadroLivreCanvas.SetTemaEscuro(AValue: Boolean);
begin
  if FTemaEscuro = AValue then Exit;
  FTemaEscuro := AValue;
  Invalidate;
end;

procedure TQuadroLivreCanvas.SetMostrarGrade(AValue: Boolean);
begin
  if FMostrarGrade = AValue then Exit;
  FMostrarGrade := AValue;
  Invalidate;
end;

procedure TQuadroLivreCanvas.SetSnapGrade(AValue: Boolean);
begin
  FSnapGrade := AValue;
end;

procedure TQuadroLivreCanvas.SetTamanhoFonteBase(AValue: Integer);
begin
  if FTamanhoFonteBase = AValue then Exit;
  FTamanhoFonteBase := EnsureRange(AValue, 8, 18);
  Invalidate;
end;

procedure TQuadroLivreCanvas.SetFerramenta(AValue: TFerramentaQuadroLivre);
begin
  if FModoCrop then
    ConfirmarModoCrop;
  if FFerramenta = AValue then Exit;
  FFerramenta := AValue;
  FreeAndNil(FElRascunho);
  FDesenhandoNovo := False;
  FArrastandoElemento := False;
  FRedimensionando := False;
  FApagando := False;
  FSelecionandoLaco := False;
  LimparFeedbackAncora;
  AtualizarCursor;
  DispararFerramentaAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.SetCorBordaAtivaHex(const AValue: string);
begin
  FCorBordaAtivaHex := NormalizarHexCorQL(AValue);
end;

procedure TQuadroLivreCanvas.SetCorFundoAtivaHex(const AValue: string);
begin
  FCorFundoAtivaHex := NormalizarHexCorQL(AValue);
end;

procedure TQuadroLivreCanvas.SetCorPostItAtivaHex(const AValue: string);
var
  Norm: string;
begin
  Norm := NormalizarHexCorQL(AValue);
  if Norm = '' then
    FCorPostItAtivaHex := COR_POSTIT_PADRAO_HEX
  else
    FCorPostItAtivaHex := Norm;
end;

procedure TQuadroLivreCanvas.SetEspessuraAtiva(AValue: Integer);
begin
  FEspessuraAtiva := EnsureRange(AValue, 1, 8);
end;

procedure TQuadroLivreCanvas.SetEstiloConectorAtivo(AValue: TEstiloConectorQL);
begin
  FEstiloConectorAtivo := AValue;
end;

function TQuadroLivreCanvas.GetElementoSelecionado: TElementoQuadroLivre;
begin
  if (FCaso = nil) or (FElementoSelId = '') then
    Exit(nil);
  Result := FCaso.BuscarElementoQuadroLivrePorId(FElementoSelId);
end;

function TQuadroLivreCanvas.GetQuantidadeSelecionados: Integer;
begin
  if FElementosSelIds = nil then
    Result := 0
  else
    Result := FElementosSelIds.Count;
end;

function TQuadroLivreCanvas.GetTemClipboard: Boolean;
begin
  Result := Trim(FClipboardJSON) <> '';
end;

procedure TQuadroLivreCanvas.SincronizarSelecaoPrimaria;
var
  I: Integer;
begin
  if FElementosSelIds = nil then
  begin
    FElementoSelId := '';
    Exit;
  end;
  if FCaso <> nil then
  begin
    for I := FElementosSelIds.Count - 1 downto 0 do
      if FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]) = nil then
        FElementosSelIds.Delete(I);
  end
  else
    FElementosSelIds.Clear;

  if FElementosSelIds.Count = 0 then
    FElementoSelId := ''
  else if FElementosSelIds.IndexOf(FElementoSelId) < 0 then
    FElementoSelId := FElementosSelIds[FElementosSelIds.Count - 1];
end;

procedure TQuadroLivreCanvas.DefinirSelecaoUnica(const AId: string);
begin
  if FElementosSelIds = nil then Exit;
  FElementosSelIds.Clear;
  if (AId <> '') and ((FCaso = nil) or (FCaso.BuscarElementoQuadroLivrePorId(AId) <> nil)) then
  begin
    FElementosSelIds.Add(AId);
    FElementoSelId := AId;
  end
  else
    FElementoSelId := '';
end;

procedure TQuadroLivreCanvas.AlternarSelecaoId(const AId: string);
var
  Idx: Integer;
begin
  if (FElementosSelIds = nil) or (AId = '') then Exit;
  Idx := FElementosSelIds.IndexOf(AId);
  if Idx >= 0 then
    FElementosSelIds.Delete(Idx)
  else
  begin
    FElementosSelIds.Add(AId);
    FElementoSelId := AId;
  end;
  SincronizarSelecaoPrimaria;
end;

procedure TQuadroLivreCanvas.AtualizarSelecaoPorLaco;
var
  LMinX, LMinY, LMaxX, LMaxY, EMinX, EMinY, EMaxX, EMaxY: Double;
  I: Integer;
  El: TElementoQuadroLivre;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) then Exit;
  LMinX := Min(FLacoInicioX, FLacoAtualX);
  LMaxX := Max(FLacoInicioX, FLacoAtualX);
  LMinY := Min(FLacoInicioY, FLacoAtualY);
  LMaxY := Max(FLacoInicioY, FLacoAtualY);

  FElementosSelIds.Clear;
  if FLacoAddShift and (FLacoBaseIds <> nil) then
  begin
    for I := 0 to FLacoBaseIds.Count - 1 do
      if FElementosSelIds.IndexOf(FLacoBaseIds[I]) < 0 then
        FElementosSelIds.Add(FLacoBaseIds[I]);
  end;

  for I := 0 to FCaso.QuadroLivre.Count - 1 do
  begin
    El := FCaso.QuadroLivre[I];
    El.ObterRetanguloMundo(EMinX, EMinY, EMaxX, EMaxY);
    if (EMaxX >= LMinX) and (EMinX <= LMaxX) and
       (EMaxY >= LMinY) and (EMinY <= LMaxY) then
    begin
      if FElementosSelIds.IndexOf(El.Id) < 0 then
        FElementosSelIds.Add(El.Id);
    end;
  end;
  SincronizarSelecaoPrimaria;
end;

procedure TQuadroLivreCanvas.CapturarPosicoesSelecao;
var
  I, K: Integer;
  El: TElementoQuadroLivre;
begin
  SetLength(FOrigSelPos, 0);
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  SetLength(FOrigSelPos, FElementosSelIds.Count);
  K := 0;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if El <> nil then
    begin
      FOrigSelPos[K].Id := El.Id;
      FOrigSelPos[K].X := El.X;
      FOrigSelPos[K].Y := El.Y;
      FOrigSelPos[K].Largura := El.Largura;
      FOrigSelPos[K].Altura := El.Altura;
      Inc(K);
    end;
  end;
  SetLength(FOrigSelPos, K);
end;

function TQuadroLivreCanvas.ScreenToWorldX(SX: Integer): Double;
begin
  Result := (SX / FZoom) - FOffsetX;
end;

function TQuadroLivreCanvas.ScreenToWorldY(SY: Integer): Double;
begin
  Result := (SY / FZoom) - FOffsetY;
end;

function TQuadroLivreCanvas.WorldToScreenX(WX: Double): Integer;
begin
  Result := Round((WX + FOffsetX) * FZoom);
end;

function TQuadroLivreCanvas.WorldToScreenY(WY: Double): Integer;
begin
  Result := Round((WY + FOffsetY) * FZoom);
end;

function TQuadroLivreCanvas.AplicarSnapValor(V: Double): Double;
begin
  if FSnapGrade and (FTamanhoGrade >= 5) then
    Result := Round(V / FTamanhoGrade) * FTamanhoGrade
  else
    Result := V;
end;

function TQuadroLivreCanvas.CapturarSnap: string;
begin
  Result := '';
  if Assigned(FOnCapturarSnapshot) then
    Result := FOnCapturarSnapshot();
end;

procedure TQuadroLivreCanvas.RegistrarUndo(const SnapAnt: string);
begin
  if (SnapAnt <> '') and Assigned(FOnRegistrarUndo) then
    FOnRegistrarUndo(SnapAnt);
end;

procedure TQuadroLivreCanvas.DispararAlterado;
begin
  if Assigned(FOnAlterado) then
    FOnAlterado(Self);
end;

procedure TQuadroLivreCanvas.DispararSelecaoAlterada;
begin
  if Assigned(FOnSelecaoAlterada) then
    FOnSelecaoAlterada(Self);
end;

procedure TQuadroLivreCanvas.DispararFerramentaAlterada;
begin
  if Assigned(FOnFerramentaAlterada) then
    FOnFerramentaAlterada(Self);
end;

procedure TQuadroLivreCanvas.DispararZoomAlterado;
begin
  if Assigned(FOnZoomAlterado) then
    FOnZoomAlterado(Self);
end;

procedure TQuadroLivreCanvas.AtualizarCursor;
var
  NovoCursor: TCursor;
begin
  case FFerramenta of
    fqlSelecionar: NovoCursor := crDefault;
    fqlTexto: NovoCursor := crIBeam;
    fqlBorracha: NovoCursor := crNoDrop;
  else
    NovoCursor := crCross;
  end;
  if Cursor <> NovoCursor then
    Cursor := NovoCursor;
end;

procedure TQuadroLivreCanvas.LimparFeedbackAncora;
begin
  FAncoraAlvoId := '';
  FAncoraAtiva := ancNenhuma;
  FMostrarAncorasNoId := '';
end;

function TQuadroLivreCanvas.EncontrarAncoraProxima(
  WX, WY: Double;
  const IgnorarId: string;
  out AlvoId: string;
  out Ancora: TAncoraQuadroLivre;
  out AX, AY: Double
): Boolean;
var
  Ordem: array of TIndiceOrdemQL;
  I: Integer;
  El: TElementoQuadroLivre;
  A, MelhorAnc: TAncoraQuadroLivre;
  MinX, MinY, MaxX, MaxY, PX, PY, D, MelhorDist, RaioCaptura: Double;
  MelhorId: string;
  MelhorX, MelhorY: Double;
begin
  Result := False;
  AlvoId := '';
  Ancora := ancNenhuma;
  AX := WX;
  AY := WY;
  if (FCaso = nil) or (FCaso.QuadroLivre.Count = 0) then Exit;

  RaioCaptura := Max(20.0, 26.0 / FZoom);
  MelhorDist := RaioCaptura + 1.0;
  MelhorId := '';
  MelhorAnc := ancNenhuma;
  MelhorX := WX;
  MelhorY := WY;

  SetLength(Ordem, FCaso.QuadroLivre.Count);
  OrdenarIndicesPorZ(FCaso, Ordem);

  for I := High(Ordem) downto 0 do
  begin
    El := FCaso.QuadroLivre[Ordem[I].Idx];
    if (not ElementoSuportaAncora(El)) or (El.Id = IgnorarId) then Continue;

    El.ObterRetanguloMundo(MinX, MinY, MaxX, MaxY);
    if (WX < MinX - RaioCaptura) or (WX > MaxX + RaioCaptura) or
       (WY < MinY - RaioCaptura) or (WY > MaxY + RaioCaptura) then
      Continue;

    // 1) Verifica proximidade direta às 4 âncoras
    for A := ancTopo to ancDireita do
    begin
      ObterPontoAncoraMundo(El, A, PX, PY);
      D := Hypot(WX - PX, WY - PY);
      if D < MelhorDist then
      begin
        MelhorDist := D;
        MelhorId := El.Id;
        MelhorAnc := A;
        MelhorX := PX;
        MelhorY := PY;
      end;
    end;

    // 2) Se o cursor está dentro do elemento e ainda não achou âncora mais próxima, escolhe a borda mais perto
    if (MelhorId = '') and (WX >= MinX) and (WX <= MaxX) and (WY >= MinY) and (WY <= MaxY) then
    begin
      D := Abs(WY - MinY);
      MelhorAnc := ancTopo;
      if Abs(MaxY - WY) < D then begin D := Abs(MaxY - WY); MelhorAnc := ancBase; end;
      if Abs(WX - MinX) < D then begin D := Abs(WX - MinX); MelhorAnc := ancEsquerda; end;
      if Abs(MaxX - WX) < D then begin MelhorAnc := ancDireita; end;
      ObterPontoAncoraMundo(El, MelhorAnc, MelhorX, MelhorY);
      MelhorId := El.Id;
      Break;
    end;
  end;

  if MelhorId <> '' then
  begin
    AlvoId := MelhorId;
    Ancora := MelhorAnc;
    AX := MelhorX;
    AY := MelhorY;
    Result := True;
  end;
end;

function TQuadroLivreCanvas.HitTestAlca(El: TElementoQuadroLivre; SX, SY: Integer): TAlcaQuadroLivre;
var
  X1, Y1, X2, Y2, Tol: Integer;
begin
  Result := aqlNenhuma;
  if El = nil then Exit;
  Tol := 8;

  if El.Tipo = teqSeta then
  begin
    X1 := WorldToScreenX(El.X);
    Y1 := WorldToScreenY(El.Y);
    X2 := WorldToScreenX(El.X + El.Largura);
    Y2 := WorldToScreenY(El.Y + El.Altura);
    if (Abs(SX - X1) <= Tol) and (Abs(SY - Y1) <= Tol) then Exit(aqlSetaInicio);
    if (Abs(SX - X2) <= Tol) and (Abs(SY - Y2) <= Tol) then Exit(aqlSetaFim);
    Exit;
  end;

  if El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqTexto, teqImagem] then
  begin
    X1 := WorldToScreenX(Min(El.X, El.X + El.Largura)) - 4;
    Y1 := WorldToScreenY(Min(El.Y, El.Y + El.Altura)) - 4;
    X2 := WorldToScreenX(Max(El.X, El.X + El.Largura)) + 4;
    Y2 := WorldToScreenY(Max(El.Y, El.Y + El.Altura)) + 4;
    if (Abs(SX - X1) <= Tol) and (Abs(SY - Y1) <= Tol) then Exit(aqlTopoEsq);
    if (Abs(SX - X2) <= Tol) and (Abs(SY - Y1) <= Tol) then Exit(aqlTopoDir);
    if (Abs(SX - X1) <= Tol) and (Abs(SY - Y2) <= Tol) then Exit(aqlBaseEsq);
    if (Abs(SX - X2) <= Tol) and (Abs(SY - Y2) <= Tol) then Exit(aqlBaseDir);
  end;
end;

function TQuadroLivreCanvas.HitTestElemento(SX, SY: Integer): TElementoQuadroLivre;
var
  WX, WY, MinX, MinY, MaxX, MaxY, TolMundo, CX, CY, RX, RY, NX, NY, D: Double;
  Ordem: array of TIndiceOrdemQL;
  RotaMundo: TPtMundoArray;
  I, K: Integer;
  El: TElementoQuadroLivre;
begin
  Result := nil;
  if (FCaso = nil) or (FCaso.QuadroLivre.Count = 0) then Exit;

  WX := ScreenToWorldX(SX);
  WY := ScreenToWorldY(SY);
  TolMundo := Max(8.0, 10.0 / FZoom);

  SetLength(Ordem, FCaso.QuadroLivre.Count);
  OrdenarIndicesPorZ(FCaso, Ordem);

  // Testa do topo (maior ZOrdem) para o fundo
  for I := High(Ordem) downto 0 do
  begin
    El := FCaso.QuadroLivre[Ordem[I].Idx];
    MinX := 0.0;
    MinY := 0.0;
    MaxX := 0.0;
    MaxY := 0.0;
    if El.Tipo <> teqSeta then
    begin
      El.ObterRetanguloMundo(MinX, MinY, MaxX, MaxY);
      if (WX < MinX - TolMundo) or (WX > MaxX + TolMundo) or
         (WY < MinY - TolMundo) or (WY > MaxY + TolMundo) then
        Continue;
    end;

    case El.Tipo of
      teqPostIt, teqRetangulo, teqTexto, teqImagem:
        begin
          if (WX >= MinX - 4.0) and (WX <= MaxX + 4.0) and
             (WY >= MinY - 4.0) and (WY <= MaxY + 4.0) then
            Exit(El);
        end;

      teqElipse:
        begin
          RX := Max(4.0, (MaxX - MinX) * 0.5) + 4.0;
          RY := Max(4.0, (MaxY - MinY) * 0.5) + 4.0;
          CX := (MinX + MaxX) * 0.5;
          CY := (MinY + MaxY) * 0.5;
          NX := (WX - CX) / RX;
          NY := (WY - CY) / RY;
          if (NX * NX + NY * NY) <= 1.05 then
            Exit(El);
        end;

      teqSeta:
        begin
          CalcularRotaConectorMundo(El, RotaMundo);
          for K := 0 to High(RotaMundo) - 1 do
          begin
            D := DistPontoSegmento(
              WX, WY,
              RotaMundo[K].X, RotaMundo[K].Y,
              RotaMundo[K + 1].X, RotaMundo[K + 1].Y
            );
            if D <= TolMundo + El.Espessura then
              Exit(El);
          end;
        end;

      teqTracoLivre:
        begin
          if Length(El.Pontos) = 1 then
          begin
            if Hypot(WX - (El.X + El.Pontos[0].X), WY - (El.Y + El.Pontos[0].Y)) <= TolMundo + El.Espessura then
              Exit(El);
          end
          else if Length(El.Pontos) >= 2 then
          begin
            for K := 0 to High(El.Pontos) - 1 do
            begin
              D := DistPontoSegmento(
                WX, WY,
                El.X + El.Pontos[K].X, El.Y + El.Pontos[K].Y,
                El.X + El.Pontos[K + 1].X, El.Y + El.Pontos[K + 1].Y
              );
              if D <= TolMundo + El.Espessura then
                Exit(El);
            end;
          end;
        end;
    end;
  end;
end;

function TQuadroLivreCanvas.ApagarElementoEm(SX, SY: Integer): Boolean;
var
  Alvo: TElementoQuadroLivre;
begin
  Result := False;
  if FCaso = nil then Exit;
  Alvo := HitTestElemento(SX, SY);
  if Alvo = nil then Exit;

  if not FApagouAlgumNoGesto then
  begin
    FSnapAntesOperacao := CapturarSnap;
    FApagouAlgumNoGesto := True;
  end;

  if FElementosSelIds <> nil then
  begin
    if FElementosSelIds.IndexOf(Alvo.Id) >= 0 then
      FElementosSelIds.Delete(FElementosSelIds.IndexOf(Alvo.Id));
  end;
  if FElementoSelId = Alvo.Id then
    FElementoSelId := '';
  SincronizarSelecaoPrimaria;
  if FElementoHoverId = Alvo.Id then
    FElementoHoverId := '';
  FCaso.RemoverElementoQuadroLivrePorId(Alvo.Id);
  Result := True;
  Invalidate;
end;

procedure TQuadroLivreCanvas.ConstruirMenusContexto;
var
  MI: TMenuItem;
begin
  FPopElemento := TPopupMenu.Create(Self);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := 'Editar texto…';
  MI.OnClick := @MnuElEditarTextoClick;
  FPopElemento.Items.Add(MI);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := 'Copiar (Ctrl+C)';
  MI.OnClick := @MnuElCopiarClick;
  FPopElemento.Items.Add(MI);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := 'Duplicar (Ctrl+D)';
  MI.OnClick := @MnuElDuplicarClick;
  FPopElemento.Items.Add(MI);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := '-';
  FPopElemento.Items.Add(MI);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := 'Trazer para frente';
  MI.OnClick := @MnuElFrenteClick;
  FPopElemento.Items.Add(MI);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := 'Enviar para trás';
  MI.OnClick := @MnuElTrasClick;
  FPopElemento.Items.Add(MI);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := '-';
  FPopElemento.Items.Add(MI);

  MI := TMenuItem.Create(FPopElemento);
  MI.Caption := 'Excluir (Delete)';
  MI.OnClick := @MnuElExcluirClick;
  FPopElemento.Items.Add(MI);

  FPopFundo := TPopupMenu.Create(Self);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := 'Colar (Ctrl+V)';
  MI.OnClick := @MnuFundoColarClick;
  FPopFundo.Items.Add(MI);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := '-';
  FPopFundo.Items.Add(MI);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := 'Novo post-it aqui';
  MI.OnClick := @MnuFundoNovoPostItClick;
  FPopFundo.Items.Add(MI);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := 'Novo retângulo aqui';
  MI.OnClick := @MnuFundoNovoRetClick;
  FPopFundo.Items.Add(MI);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := 'Novo texto aqui';
  MI.OnClick := @MnuFundoNovoTextoClick;
  FPopFundo.Items.Add(MI);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := '-';
  FPopFundo.Items.Add(MI);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := 'Ajustar tela';
  MI.OnClick := @MnuFundoAjustarClick;
  FPopFundo.Items.Add(MI);

  MI := TMenuItem.Create(FPopFundo);
  MI.Caption := 'Limpar quadro';
  MI.OnClick := @MnuFundoLimparClick;
  FPopFundo.Items.Add(MI);
end;

procedure TQuadroLivreCanvas.MnuElEditarTextoClick(Sender: TObject);
var
  El: TElementoQuadroLivre;
begin
  El := GetElementoSelecionado;
  if (El <> nil) and Assigned(FOnEditarTexto) then
    FOnEditarTexto(Self, El, False);
end;

procedure TQuadroLivreCanvas.MnuElCopiarClick(Sender: TObject);
begin
  CopiarSelecao;
end;

procedure TQuadroLivreCanvas.MnuElDuplicarClick(Sender: TObject);
begin
  DuplicarSelecao;
end;

procedure TQuadroLivreCanvas.MnuElFrenteClick(Sender: TObject);
begin
  TrazerSelecaoParaFrente;
end;

procedure TQuadroLivreCanvas.MnuElTrasClick(Sender: TObject);
begin
  EnviarSelecaoParaTras;
end;

procedure TQuadroLivreCanvas.MnuElExcluirClick(Sender: TObject);
begin
  RemoverSelecao;
end;

procedure TQuadroLivreCanvas.MnuFundoColarClick(Sender: TObject);
begin
  ColarClipboard;
end;

procedure TQuadroLivreCanvas.MnuFundoNovoPostItClick(Sender: TObject);
var
  Snap: string;
  El: TElementoQuadroLivre;
begin
  if FCaso = nil then Exit;
  Snap := CapturarSnap;
  El := TElementoQuadroLivre.Create;
  El.Tipo := teqPostIt;
  El.X := AplicarSnapValor(FUltimoCliqueMundoX - 90.0);
  El.Y := AplicarSnapValor(FUltimoCliqueMundoY - 75.0);
  El.Largura := 180.0;
  El.Altura := 150.0;
  El.CorBordaHex := FCorBordaAtivaHex;
  if FCorFundoAtivaHex <> '' then
    El.CorFundoHex := FCorFundoAtivaHex
  else
    El.CorFundoHex := FCorPostItAtivaHex;
  El.Espessura := FEspessuraAtiva;
  El.ZOrdem := FCaso.ProximoZOrdemQuadroLivre;
  FCaso.QuadroLivre.Add(El);
  DefinirSelecaoUnica(El.Id);
  RegistrarUndo(Snap);
  DispararAlterado;
  DispararSelecaoAlterada;
  Invalidate;
  if Assigned(FOnEditarTexto) then
    FOnEditarTexto(Self, El, True);
end;

procedure TQuadroLivreCanvas.MnuFundoNovoRetClick(Sender: TObject);
var
  Snap: string;
  El: TElementoQuadroLivre;
begin
  if FCaso = nil then Exit;
  Snap := CapturarSnap;
  El := TElementoQuadroLivre.Create;
  El.Tipo := teqRetangulo;
  El.X := AplicarSnapValor(FUltimoCliqueMundoX - 80.0);
  El.Y := AplicarSnapValor(FUltimoCliqueMundoY - 45.0);
  El.Largura := 160.0;
  El.Altura := 90.0;
  El.CorBordaHex := FCorBordaAtivaHex;
  El.CorFundoHex := FCorFundoAtivaHex;
  El.Espessura := FEspessuraAtiva;
  El.ZOrdem := FCaso.ProximoZOrdemQuadroLivre;
  FCaso.QuadroLivre.Add(El);
  DefinirSelecaoUnica(El.Id);
  RegistrarUndo(Snap);
  DispararAlterado;
  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.MnuFundoNovoTextoClick(Sender: TObject);
var
  Snap: string;
  El: TElementoQuadroLivre;
begin
  if FCaso = nil then Exit;
  Snap := CapturarSnap;
  El := TElementoQuadroLivre.Create;
  El.Tipo := teqTexto;
  El.X := AplicarSnapValor(FUltimoCliqueMundoX);
  El.Y := AplicarSnapValor(FUltimoCliqueMundoY);
  El.Largura := 190.0;
  El.Altura := 48.0;
  El.CorBordaHex := FCorBordaAtivaHex;
  El.CorFundoHex := FCorFundoAtivaHex;
  El.Espessura := FEspessuraAtiva;
  El.Texto := 'Anotação';
  El.ZOrdem := FCaso.ProximoZOrdemQuadroLivre;
  FCaso.QuadroLivre.Add(El);
  DefinirSelecaoUnica(El.Id);
  RegistrarUndo(Snap);
  DispararAlterado;
  DispararSelecaoAlterada;
  Invalidate;
  if Assigned(FOnEditarTexto) then
    FOnEditarTexto(Self, El, True);
end;

procedure TQuadroLivreCanvas.MnuFundoAjustarClick(Sender: TObject);
begin
  AjustarTela;
end;

procedure TQuadroLivreCanvas.MnuFundoLimparClick(Sender: TObject);
var
  Snap: string;
begin
  if (FCaso = nil) or (FCaso.QuadroLivre.Count = 0) then Exit;
  Snap := CapturarSnap;
  FCaso.QuadroLivre.Clear;
  LimparCacheImagens;
  if FElementosSelIds <> nil then
    FElementosSelIds.Clear;
  FElementoSelId := '';
  FElementoHoverId := '';
  LimparFeedbackAncora;
  RegistrarUndo(Snap);
  DispararAlterado;
  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.Paint;
var
  LX1, LY1, LX2, LY2: Integer;
  CorLaco: TColor;
  SelParaRender: string;
begin
  if FModoCrop then
    SelParaRender := ''
  else
    SelParaRender := FElementoSelId;

  RenderizarQuadroLivreEmCanvas(
    Canvas, FCaso, FOffsetX, FOffsetY, FZoom, FTemaEscuro,
    FMostrarGrade, FTamanhoGrade, Width, Height,
    SelParaRender, FElementoHoverId, FTamanhoFonteBase, FElRascunho,
    FMostrarAncorasNoId, FAncoraAlvoId, FAncoraAtiva,
    FElementosSelIds, FCacheImagens
  );

  // Overlay interativo de recorte (crop não destrutivo estilo Canva)
  if FModoCrop then
  begin
    DesenharOverlayModoCrop;
    Exit;
  end;

  // Retângulo de seleção por laço (marquee)
  if FSelecionandoLaco then
  begin
    LX1 := WorldToScreenX(Min(FLacoInicioX, FLacoAtualX));
    LY1 := WorldToScreenY(Min(FLacoInicioY, FLacoAtualY));
    LX2 := WorldToScreenX(Max(FLacoInicioX, FLacoAtualX));
    LY2 := WorldToScreenY(Max(FLacoInicioY, FLacoAtualY));
    if (Abs(LX2 - LX1) >= 2) or (Abs(LY2 - LY1) >= 2) then
    begin
      if FTemaEscuro then CorLaco := $00F2A75A else CorLaco := $00A65B1C;
      Canvas.Brush.Style := bsClear;
      Canvas.Pen.Style := psDash;
      Canvas.Pen.Color := CorLaco;
      Canvas.Pen.Width := 1;
      Canvas.Rectangle(LX1, LY1, LX2, LY2);
    end;
  end;
end;

procedure TQuadroLivreCanvas.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  El, NovoEl: TElementoQuadroLivre;
  Alca: TAlcaQuadroLivre;
  PtTela: TPoint;
  Snap, AlvoId: string;
  Anc: TAncoraQuadroLivre;
  WX, WY, AX, AY: Double;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if CanFocus then SetFocus;
  if FCaso = nil then Exit;

  WX := ScreenToWorldX(X);
  WY := ScreenToWorldY(Y);

  if FSelecionandoLaco then
  begin
    FLacoAtualX := WX;
    FLacoAtualY := WY;
    AtualizarSelecaoPorLaco;
    Invalidate;
    Exit;
  end;
  FUltimoCliqueMundoX := WX;
  FUltimoCliqueMundoY := WY;

  // Botão do meio: pan em qualquer ferramenta (inclusive em modo crop)
  if Button = mbMiddle then
  begin
    FPanning := True;
    FPanStartScreenX := X;
    FPanStartScreenY := Y;
    FPanStartOffsetX := FOffsetX;
    FPanStartOffsetY := FOffsetY;
    Cursor := crSizeAll;
    Exit;
  end;

  // Modo de recorte interativo (Crop)
  if FModoCrop then
  begin
    if Button = mbLeft then
    begin
      FCropAlcaAtiva := HitTestAlcaCrop(X, Y);
      if FCropAlcaAtiva <> acqNenhuma then
      begin
        FCropArrastando := True;
        FMundoInicioX := WX;
        FMundoInicioY := WY;
        FCropOrigVisEsq := FCropVisEsq;
        FCropOrigVisTopo := FCropVisTopo;
        FCropOrigVisDir := FCropVisDir;
        FCropOrigVisBase := FCropVisBase;
        Exit;
      end;
      // Clique fora da imagem inteira confirma o recorte automaticamente
      if (WX < FCropFullX - 8.0 / Max(0.25, FZoom)) or
         (WX > FCropFullX + FCropFullW + 8.0 / Max(0.25, FZoom)) or
         (WY < FCropFullY - 8.0 / Max(0.25, FZoom)) or
         (WY > FCropFullY + FCropFullH + 8.0 / Max(0.25, FZoom)) then
      begin
        ConfirmarModoCrop;
        Exit;
      end;
    end;
    Exit;
  end;

  // Botão direito: menu de contexto
  if Button = mbRight then
  begin
    if FPopElemento = nil then
      ConstruirMenusContexto;
    El := HitTestElemento(X, Y);
    PtTela := ClientToScreen(Point(X, Y));
    if El <> nil then
    begin
      if not ElementoEstaSelecionado(El.Id) then
      begin
        DefinirSelecaoUnica(El.Id);
        DispararSelecaoAlterada;
        Invalidate;
      end;
      FPopElemento.Items[0].Enabled := (QuantidadeSelecionados = 1) and
        (El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqSeta, teqTexto]);
      FPopElemento.Popup(PtTela.X, PtTela.Y);
    end
    else
    begin
      FPopFundo.Items[0].Enabled := TemClipboard;
      FPopFundo.Items[FPopFundo.Items.Count - 1].Enabled := FCaso.QuadroLivre.Count > 0;
      FPopFundo.Popup(PtTela.X, PtTela.Y);
    end;
    Exit;
  end;

  if Button <> mbLeft then Exit;

  // Ferramenta Borracha
  if FFerramenta = fqlBorracha then
  begin
    FApagando := True;
    FApagouAlgumNoGesto := False;
    FSnapAntesOperacao := '';
    ApagarElementoEm(X, Y);
    Exit;
  end;

  // Ferramenta Texto: cria elemento e abre editor
  if FFerramenta = fqlTexto then
  begin
    Snap := CapturarSnap;
    NovoEl := TElementoQuadroLivre.Create;
    NovoEl.Tipo := teqTexto;
    NovoEl.X := AplicarSnapValor(WX);
    NovoEl.Y := AplicarSnapValor(WY);
    NovoEl.Largura := 190.0;
    NovoEl.Altura := 48.0;
    NovoEl.CorBordaHex := FCorBordaAtivaHex;
    NovoEl.CorFundoHex := FCorFundoAtivaHex;
    NovoEl.Espessura := FEspessuraAtiva;
    NovoEl.Texto := 'Texto';
    NovoEl.ZOrdem := FCaso.ProximoZOrdemQuadroLivre;
    FCaso.QuadroLivre.Add(NovoEl);
    DefinirSelecaoUnica(NovoEl.Id);
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if Assigned(FOnEditarTexto) then
      FOnEditarTexto(Self, NovoEl, True);
    SetFerramenta(fqlSelecionar);
    Exit;
  end;

  // Ferramentas de desenho (Post-it, Retângulo, Elipse, Seta, Traço livre)
  if FFerramenta in [fqlPostIt, fqlRetangulo, fqlElipse, fqlSeta, fqlTracoLivre] then
  begin
    FDesenhandoNovo := True;
    FMundoInicioX := AplicarSnapValor(WX);
    FMundoInicioY := AplicarSnapValor(WY);

    FreeAndNil(FElRascunho);
    FElRascunho := TElementoQuadroLivre.Create;
    case FFerramenta of
      fqlPostIt:     FElRascunho.Tipo := teqPostIt;
      fqlRetangulo:  FElRascunho.Tipo := teqRetangulo;
      fqlElipse:     FElRascunho.Tipo := teqElipse;
      fqlSeta:       FElRascunho.Tipo := teqSeta;
      fqlTracoLivre: FElRascunho.Tipo := teqTracoLivre;
    else
      FElRascunho.Tipo := teqRetangulo;
    end;

    // Para conectores, tenta encaixar origem na âncora mais próxima
    if FFerramenta = fqlSeta then
    begin
      FElRascunho.EstiloConector := FEstiloConectorAtivo;
      if EncontrarAncoraProxima(WX, WY, '', AlvoId, Anc, AX, AY) then
      begin
        FMundoInicioX := AX;
        FMundoInicioY := AY;
        FElRascunho.OrigemId := AlvoId;
        FElRascunho.AncoraOrigem := Anc;
        FAncoraAlvoId := AlvoId;
        FAncoraAtiva := Anc;
        FMostrarAncorasNoId := AlvoId;
      end;
    end;

    FMundoAtualX := FMundoInicioX;
    FMundoAtualY := FMundoInicioY;
    FElRascunho.X := FMundoInicioX;
    FElRascunho.Y := FMundoInicioY;
    FElRascunho.Largura := 0.0;
    FElRascunho.Altura := 0.0;
    FElRascunho.CorBordaHex := FCorBordaAtivaHex;
    if FFerramenta = fqlPostIt then
    begin
      if FCorFundoAtivaHex <> '' then
        FElRascunho.CorFundoHex := FCorFundoAtivaHex
      else
        FElRascunho.CorFundoHex := FCorPostItAtivaHex;
    end
    else
      FElRascunho.CorFundoHex := FCorFundoAtivaHex;
    FElRascunho.Espessura := FEspessuraAtiva;
    if FFerramenta = fqlTracoLivre then
      FElRascunho.AdicionarPonto(0.0, 0.0);
    Invalidate;
    Exit;
  end;

  // Ferramenta Selecionar/Mover
  // 1) Verifica se clicou em uma alça do elemento atualmente selecionado (apenas seleção única)
  if QuantidadeSelecionados = 1 then
  begin
    El := GetElementoSelecionado;
    if El <> nil then
    begin
      Alca := HitTestAlca(El, X, Y);
      if Alca <> aqlNenhuma then
      begin
        FRedimensionando := True;
        FAlcaAtiva := Alca;
        FMundoInicioX := WX;
        FMundoInicioY := WY;
        FOrigElX := El.X;
        FOrigElY := El.Y;
        FOrigElW := El.Largura;
        FOrigElH := El.Altura;
        FMoveuNoArrasto := False;
        FSnapAntesOperacao := CapturarSnap;
        Exit;
      end;
    end;
  end;

  // 2) Verifica se clicou sobre algum elemento
  El := HitTestElemento(X, Y);
  if El <> nil then
  begin
    if ssShift in Shift then
    begin
      AlternarSelecaoId(El.Id);
      DispararSelecaoAlterada;
      Invalidate;
      Exit;
    end;

    if ElementoEstaSelecionado(El.Id) and (QuantidadeSelecionados > 1) then
    begin
      FCliqueEmJaSelecionado := True;
      FIdClicadoNoArrasto := El.Id;
    end
    else
    begin
      DefinirSelecaoUnica(El.Id);
      FCliqueEmJaSelecionado := False;
      FIdClicadoNoArrasto := El.Id;
    end;

    FArrastandoElemento := True;
    FMundoInicioX := WX;
    FMundoInicioY := WY;
    FOrigElX := El.X;
    FOrigElY := El.Y;
    CapturarPosicoesSelecao;
    FMoveuNoArrasto := False;
    FSnapAntesOperacao := CapturarSnap;
    DispararSelecaoAlterada;
    Invalidate;
  end
  else
  begin
    // Ctrl+Arrastar no fundo inicia seleção por laço; arrastar normal no fundo faz pan (explorar)
    if ssCtrl in Shift then
    begin
      FSelecionandoLaco := True;
      FLacoAddShift := ssShift in Shift;
      if FLacoBaseIds <> nil then
      begin
        FLacoBaseIds.Clear;
        if FLacoAddShift and (FElementosSelIds <> nil) then
          FLacoBaseIds.AddStrings(FElementosSelIds);
      end;
      if not FLacoAddShift then
      begin
        if (FElementosSelIds <> nil) and (FElementosSelIds.Count > 0) then
        begin
          FElementosSelIds.Clear;
          FElementoSelId := '';
          DispararSelecaoAlterada;
        end;
      end;
      FLacoInicioX := WX;
      FLacoInicioY := WY;
      FLacoAtualX := WX;
      FLacoAtualY := WY;
      Invalidate;
      Exit;
    end;

    FPanning := True;
    FPanStartScreenX := X;
    FPanStartScreenY := Y;
    FPanStartOffsetX := FOffsetX;
    FPanStartOffsetY := FOffsetY;
    Cursor := crSizeAll;
  end;
end;

procedure TQuadroLivreCanvas.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  WX, WY, DX, DY, NovoX, NovoY, NovoX2, NovoY2, UltX, UltY, AX, AY, PropW, PropH, Ratio: Double;
  El: TElementoQuadroLivre;
  HoverIdNovo, AlvoId, AntAncId, AntMostraId: string;
  AlcaHover: TAlcaQuadroLivre;
  Anc, AntAnc: TAncoraQuadroLivre;
  N: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if FCaso = nil then Exit;

  if FPanning then
  begin
    FOffsetX := FPanStartOffsetX + (X - FPanStartScreenX) / FZoom;
    FOffsetY := FPanStartOffsetY + (Y - FPanStartScreenY) / FZoom;
    Invalidate;
    Exit;
  end;

  if FApagando then
  begin
    ApagarElementoEm(X, Y);
    Exit;
  end;

  WX := ScreenToWorldX(X);
  WY := ScreenToWorldY(Y);

  // Modo de recorte interativo (Crop)
  if FModoCrop then
  begin
    if FCropArrastando and (FCropFullW > 1.0) and (FCropFullH > 1.0) then
    begin
      DX := (WX - FMundoInicioX) / FCropFullW;
      DY := (WY - FMundoInicioY) / FCropFullH;
      NovoX := Min(0.94, Max(0.05, 16.0 / FCropFullW));
      NovoY := Min(0.94, Max(0.05, 16.0 / FCropFullH));
      case FCropAlcaAtiva of
        acqEsq:
          FCropVisEsq := EnsureRange(FCropOrigVisEsq + DX, 0.0, Max(0.0, 1.0 - FCropOrigVisDir - NovoX));
        acqDir:
          FCropVisDir := EnsureRange(FCropOrigVisDir - DX, 0.0, Max(0.0, 1.0 - FCropOrigVisEsq - NovoX));
        acqTopo:
          FCropVisTopo := EnsureRange(FCropOrigVisTopo + DY, 0.0, Max(0.0, 1.0 - FCropOrigVisBase - NovoY));
        acqBase:
          FCropVisBase := EnsureRange(FCropOrigVisBase - DY, 0.0, Max(0.0, 1.0 - FCropOrigVisTopo - NovoY));
        acqTopoEsq:
          begin
            FCropVisEsq := EnsureRange(FCropOrigVisEsq + DX, 0.0, Max(0.0, 1.0 - FCropOrigVisDir - NovoX));
            FCropVisTopo := EnsureRange(FCropOrigVisTopo + DY, 0.0, Max(0.0, 1.0 - FCropOrigVisBase - NovoY));
          end;
        acqTopoDir:
          begin
            FCropVisDir := EnsureRange(FCropOrigVisDir - DX, 0.0, Max(0.0, 1.0 - FCropOrigVisEsq - NovoX));
            FCropVisTopo := EnsureRange(FCropOrigVisTopo + DY, 0.0, Max(0.0, 1.0 - FCropOrigVisBase - NovoY));
          end;
        acqBaseEsq:
          begin
            FCropVisEsq := EnsureRange(FCropOrigVisEsq + DX, 0.0, Max(0.0, 1.0 - FCropOrigVisDir - NovoX));
            FCropVisBase := EnsureRange(FCropOrigVisBase - DY, 0.0, Max(0.0, 1.0 - FCropOrigVisTopo - NovoY));
          end;
        acqBaseDir:
          begin
            FCropVisDir := EnsureRange(FCropOrigVisDir - DX, 0.0, Max(0.0, 1.0 - FCropOrigVisEsq - NovoX));
            FCropVisBase := EnsureRange(FCropOrigVisBase - DY, 0.0, Max(0.0, 1.0 - FCropOrigVisTopo - NovoY));
          end;
      else ;
      end;
      NormalizarCropQL(FCropVisEsq, FCropVisTopo, FCropVisDir, FCropVisBase);
      Invalidate;
    end
    else
    begin
      case HitTestAlcaCrop(X, Y) of
        acqTopoEsq, acqBaseDir: Cursor := crSizeNWSE;
        acqTopoDir, acqBaseEsq: Cursor := crSizeNESW;
        acqTopo, acqBase: Cursor := crSizeNS;
        acqEsq, acqDir: Cursor := crSizeWE;
      else
        Cursor := crDefault;
      end;
    end;
    Exit;
  end;

  if FSelecionandoLaco then
  begin
    FLacoAtualX := WX;
    FLacoAtualY := WY;
    AtualizarSelecaoPorLaco;
    Invalidate;
    Exit;
  end;

  if FDesenhandoNovo and (FElRascunho <> nil) then
  begin
    if FFerramenta = fqlTracoLivre then
    begin
      FMundoAtualX := WX;
      FMundoAtualY := WY;
      N := Length(FElRascunho.Pontos);
      if N > 0 then
      begin
        UltX := FElRascunho.X + FElRascunho.Pontos[N - 1].X;
        UltY := FElRascunho.Y + FElRascunho.Pontos[N - 1].Y;
        if Hypot(WX - UltX, WY - UltY) >= 3.0 then
          FElRascunho.AdicionarPonto(WX - FElRascunho.X, WY - FElRascunho.Y);
      end
      else
        FElRascunho.AdicionarPonto(WX - FElRascunho.X, WY - FElRascunho.Y);
    end
    else if FFerramenta = fqlSeta then
    begin
      if EncontrarAncoraProxima(WX, WY, FElRascunho.OrigemId, AlvoId, Anc, AX, AY) then
      begin
        FMundoAtualX := AX;
        FMundoAtualY := AY;
        FElRascunho.DestinoId := AlvoId;
        FElRascunho.AncoraDestino := Anc;
        FAncoraAlvoId := AlvoId;
        FAncoraAtiva := Anc;
        FMostrarAncorasNoId := AlvoId;
      end
      else
      begin
        FMundoAtualX := AplicarSnapValor(WX);
        FMundoAtualY := AplicarSnapValor(WY);
        FElRascunho.DestinoId := '';
        FElRascunho.AncoraDestino := ancNenhuma;
        LimparFeedbackAncora;
      end;
      FElRascunho.X := FMundoInicioX;
      FElRascunho.Y := FMundoInicioY;
      FElRascunho.Largura := FMundoAtualX - FMundoInicioX;
      FElRascunho.Altura := FMundoAtualY - FMundoInicioY;
    end
    else
    begin
      FMundoAtualX := AplicarSnapValor(WX);
      FMundoAtualY := AplicarSnapValor(WY);
      FElRascunho.X := FMundoInicioX;
      FElRascunho.Y := FMundoInicioY;
      FElRascunho.Largura := FMundoAtualX - FMundoInicioX;
      FElRascunho.Altura := FMundoAtualY - FMundoInicioY;
    end;
    Invalidate;
    Exit;
  end;

  if FRedimensionando then
  begin
    El := GetElementoSelecionado;
    if El <> nil then
    begin
      FMoveuNoArrasto := True;
      if El.Tipo = teqSeta then
      begin
        if FAlcaAtiva = aqlSetaInicio then
        begin
          NovoX2 := El.X + El.Largura;
          NovoY2 := El.Y + El.Altura;
          if EncontrarAncoraProxima(WX, WY, El.DestinoId, AlvoId, Anc, AX, AY) then
          begin
            El.X := AX;
            El.Y := AY;
            El.OrigemId := AlvoId;
            El.AncoraOrigem := Anc;
            FAncoraAlvoId := AlvoId;
            FAncoraAtiva := Anc;
            FMostrarAncorasNoId := AlvoId;
          end
          else
          begin
            El.X := AplicarSnapValor(WX);
            El.Y := AplicarSnapValor(WY);
            El.OrigemId := '';
            El.AncoraOrigem := ancNenhuma;
            LimparFeedbackAncora;
          end;
          El.Largura := NovoX2 - El.X;
          El.Altura := NovoY2 - El.Y;
        end
        else if FAlcaAtiva = aqlSetaFim then
        begin
          if EncontrarAncoraProxima(WX, WY, El.OrigemId, AlvoId, Anc, AX, AY) then
          begin
            El.Largura := AX - El.X;
            El.Altura := AY - El.Y;
            El.DestinoId := AlvoId;
            El.AncoraDestino := Anc;
            FAncoraAlvoId := AlvoId;
            FAncoraAtiva := Anc;
            FMostrarAncorasNoId := AlvoId;
          end
          else
          begin
            El.Largura := AplicarSnapValor(WX) - El.X;
            El.Altura := AplicarSnapValor(WY) - El.Y;
            El.DestinoId := '';
            El.AncoraDestino := ancNenhuma;
            LimparFeedbackAncora;
          end;
        end;
      end
      else
      begin
        NovoX := FOrigElX;
        NovoY := FOrigElY;
        NovoX2 := FOrigElX + FOrigElW;
        NovoY2 := FOrigElY + FOrigElH;
        case FAlcaAtiva of
          aqlTopoEsq:
            begin
              NovoX := Min(NovoX2 - 24.0, AplicarSnapValor(WX));
              NovoY := Min(NovoY2 - 20.0, AplicarSnapValor(WY));
            end;
          aqlTopoDir:
            begin
              NovoX2 := Max(NovoX + 24.0, AplicarSnapValor(WX));
              NovoY := Min(NovoY2 - 20.0, AplicarSnapValor(WY));
            end;
          aqlBaseEsq:
            begin
              NovoX := Min(NovoX2 - 24.0, AplicarSnapValor(WX));
              NovoY2 := Max(NovoY + 20.0, AplicarSnapValor(WY));
            end;
          aqlBaseDir:
            begin
              NovoX2 := Max(NovoX + 24.0, AplicarSnapValor(WX));
              NovoY2 := Max(NovoY + 20.0, AplicarSnapValor(WY));
            end;
        else ;
        end;
        El.X := NovoX;
        El.Y := NovoY;
        El.Largura := Max(24.0, NovoX2 - NovoX);
        El.Altura := Max(20.0, NovoY2 - NovoY);
        if (El.Tipo = teqImagem) and (not (ssShift in Shift)) and
           (FOrigElW > 1.0) and (FOrigElH > 1.0) then
        begin
          Ratio := FOrigElW / FOrigElH;
          PropW := El.Largura;
          PropH := El.Altura;
          if Abs(PropW - FOrigElW) / FOrigElW >= Abs(PropH - FOrigElH) / FOrigElH then
            PropH := Max(20.0, PropW / Ratio)
          else
            PropW := Max(24.0, PropH * Ratio);
          case FAlcaAtiva of
            aqlTopoEsq:
              begin
                El.X := (FOrigElX + FOrigElW) - PropW;
                El.Y := (FOrigElY + FOrigElH) - PropH;
              end;
            aqlTopoDir:
              begin
                El.X := FOrigElX;
                El.Y := (FOrigElY + FOrigElH) - PropH;
              end;
            aqlBaseEsq:
              begin
                El.X := (FOrigElX + FOrigElW) - PropW;
                El.Y := FOrigElY;
              end;
            aqlBaseDir:
              begin
                El.X := FOrigElX;
                El.Y := FOrigElY;
              end;
          else ;
          end;
          El.Largura := PropW;
          El.Altura := PropH;
        end;
        AtualizarConectoresVinculadosQL(FCaso);
      end;
      Invalidate;
    end;
    Exit;
  end;

  if FArrastandoElemento then
  begin
    if Length(FOrigSelPos) > 0 then
    begin
      DX := AplicarSnapValor(FOrigElX + (WX - FMundoInicioX)) - FOrigElX;
      DY := AplicarSnapValor(FOrigElY + (WY - FMundoInicioY)) - FOrigElY;
      if (Abs(WX - FMundoInicioX) > 1.5) or (Abs(WY - FMundoInicioY) > 1.5) then
      begin
        FMoveuNoArrasto := True;
        for N := 0 to High(FOrigSelPos) do
        begin
          El := FCaso.BuscarElementoQuadroLivrePorId(FOrigSelPos[N].Id);
          if El = nil then Continue;
          if El.Tipo = teqSeta then
          begin
            // Se nenhum extremo está ancorado a um nó selecionado, move a seta inteira e solta âncoras
            if ((El.OrigemId = '') or (not ElementoEstaSelecionado(El.OrigemId))) and
               ((El.DestinoId = '') or (not ElementoEstaSelecionado(El.DestinoId))) then
            begin
              El.OrigemId := '';
              El.AncoraOrigem := ancNenhuma;
              El.DestinoId := '';
              El.AncoraDestino := ancNenhuma;
              El.X := FOrigSelPos[N].X + DX;
              El.Y := FOrigSelPos[N].Y + DY;
            end
            else
            begin
              // Se apenas um extremo é solto, desloca a ponta solta junto com o grupo
              if El.OrigemId = '' then
              begin
                El.X := FOrigSelPos[N].X + DX;
                El.Y := FOrigSelPos[N].Y + DY;
              end;
              if El.DestinoId = '' then
              begin
                El.Largura := (FOrigSelPos[N].X + FOrigSelPos[N].Largura + DX) - El.X;
                El.Altura := (FOrigSelPos[N].Y + FOrigSelPos[N].Altura + DY) - El.Y;
              end;
            end;
          end
          else
          begin
            El.X := FOrigSelPos[N].X + DX;
            El.Y := FOrigSelPos[N].Y + DY;
          end;
        end;
        AtualizarConectoresVinculadosQL(FCaso);
        Invalidate;
      end;
    end;
    Exit;
  end;

  // Hover de âncoras quando ferramenta Seta está ativa
  if FFerramenta = fqlSeta then
  begin
    AntAncId := FAncoraAlvoId;
    AntAnc := FAncoraAtiva;
    AntMostraId := FMostrarAncorasNoId;
    if EncontrarAncoraProxima(WX, WY, '', AlvoId, Anc, AX, AY) then
    begin
      FAncoraAlvoId := AlvoId;
      FAncoraAtiva := Anc;
      FMostrarAncorasNoId := AlvoId;
    end
    else
      LimparFeedbackAncora;
    if (AntAncId <> FAncoraAlvoId) or (AntAnc <> FAncoraAtiva) or (AntMostraId <> FMostrarAncorasNoId) then
      Invalidate;
    Exit;
  end;

  // Hover e cursor de alças em modo Selecionar
  if FFerramenta = fqlSelecionar then
  begin
    if QuantidadeSelecionados = 1 then
    begin
      El := GetElementoSelecionado;
      if El <> nil then
      begin
        AlcaHover := HitTestAlca(El, X, Y);
        case AlcaHover of
          aqlTopoEsq, aqlBaseDir: Cursor := crSizeNWSE;
          aqlTopoDir, aqlBaseEsq: Cursor := crSizeNESW;
          aqlSetaInicio, aqlSetaFim: Cursor := crSizeAll;
        else
          Cursor := crDefault;
        end;
        if AlcaHover <> aqlNenhuma then Exit;
      end;
    end;

    El := HitTestElemento(X, Y);
    if El <> nil then
    begin
      HoverIdNovo := El.Id;
      Cursor := crHandPoint;
    end
    else
    begin
      HoverIdNovo := '';
      Cursor := crDefault;
    end;
    if HoverIdNovo <> FElementoHoverId then
    begin
      FElementoHoverId := HoverIdNovo;
      Invalidate;
    end;
  end;
end;

procedure TQuadroLivreCanvas.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Snap: string;
  NovoEl: TElementoQuadroLivre;
  MinX, MinY, MaxX, MaxY: Double;
  EhPostItClique: Boolean;
begin
  inherited MouseUp(Button, Shift, X, Y);

  if FPanning then
  begin
    FPanning := False;
    AtualizarCursor;
    // Clique simples (sem arrasto) no fundo vazio limpa a seleção atual
    if (Button = mbLeft) and
       (Abs(X - FPanStartScreenX) <= 3) and (Abs(Y - FPanStartScreenY) <= 3) and
       (not (ssShift in Shift)) and
       (FElementosSelIds <> nil) and (FElementosSelIds.Count > 0) then
    begin
      FElementosSelIds.Clear;
      FElementoSelId := '';
      DispararSelecaoAlterada;
      Invalidate;
    end;
    Exit;
  end;

  if FModoCrop then
  begin
    if FCropArrastando then
    begin
      FCropArrastando := False;
      FCropAlcaAtiva := acqNenhuma;
      Invalidate;
    end;
    Exit;
  end;

  if FSelecionandoLaco then
  begin
    FSelecionandoLaco := False;
    if (Abs(FLacoAtualX - FLacoInicioX) >= 3.0) or (Abs(FLacoAtualY - FLacoInicioY) >= 3.0) then
      AtualizarSelecaoPorLaco;
    DispararSelecaoAlterada;
    Invalidate;
    Exit;
  end;

  if FApagando then
  begin
    FApagando := False;
    if FApagouAlgumNoGesto then
    begin
      RegistrarUndo(FSnapAntesOperacao);
      DispararAlterado;
      DispararSelecaoAlterada;
    end;
    FSnapAntesOperacao := '';
    FApagouAlgumNoGesto := False;
    Exit;
  end;

  if FDesenhandoNovo and (FElRascunho <> nil) and (FCaso <> nil) then
  begin
    FDesenhandoNovo := False;
    LimparFeedbackAncora;
    Snap := CapturarSnap;
    NovoEl := FElRascunho;
    FElRascunho := nil;
    EhPostItClique := False;

    case NovoEl.Tipo of
      teqPostIt:
        begin
          MinX := Min(NovoEl.X, NovoEl.X + NovoEl.Largura);
          MaxX := Max(NovoEl.X, NovoEl.X + NovoEl.Largura);
          MinY := Min(NovoEl.Y, NovoEl.Y + NovoEl.Altura);
          MaxY := Max(NovoEl.Y, NovoEl.Y + NovoEl.Altura);
          if (MaxX - MinX < 14.0) and (MaxY - MinY < 14.0) then
          begin
            NovoEl.X := AplicarSnapValor(MinX - 90.0);
            NovoEl.Y := AplicarSnapValor(MinY - 75.0);
            NovoEl.Largura := 180.0;
            NovoEl.Altura := 150.0;
            EhPostItClique := True;
          end
          else
          begin
            NovoEl.X := MinX;
            NovoEl.Y := MinY;
            NovoEl.Largura := Max(80.0, MaxX - MinX);
            NovoEl.Altura := Max(60.0, MaxY - MinY);
            EhPostItClique := True;
          end;
        end;

      teqRetangulo, teqElipse:
        begin
          MinX := Min(NovoEl.X, NovoEl.X + NovoEl.Largura);
          MaxX := Max(NovoEl.X, NovoEl.X + NovoEl.Largura);
          MinY := Min(NovoEl.Y, NovoEl.Y + NovoEl.Altura);
          MaxY := Max(NovoEl.Y, NovoEl.Y + NovoEl.Altura);
          NovoEl.X := MinX;
          NovoEl.Y := MinY;
          if (MaxX - MinX < 10.0) and (MaxY - MinY < 10.0) then
          begin
            NovoEl.Largura := 160.0;
            NovoEl.Altura := 90.0;
          end
          else
          begin
            NovoEl.Largura := Max(24.0, MaxX - MinX);
            NovoEl.Altura := Max(20.0, MaxY - MinY);
          end;
        end;

      teqSeta:
        begin
          if Hypot(NovoEl.Largura, NovoEl.Altura) < 10.0 then
          begin
            NovoEl.Largura := 140.0;
            NovoEl.Altura := 0.0;
            NovoEl.DestinoId := '';
            NovoEl.AncoraDestino := ancNenhuma;
          end;
        end;

      teqTracoLivre:
        begin
          if Length(NovoEl.Pontos) = 0 then
            NovoEl.AdicionarPonto(0.0, 0.0);
          NovoEl.NormalizarTracoLivre;
        end;
    else ;
    end;

    NovoEl.ZOrdem := FCaso.ProximoZOrdemQuadroLivre;
    FCaso.QuadroLivre.Add(NovoEl);
    DefinirSelecaoUnica(NovoEl.Id);
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;

    // Post-it recém-criado abre o editor de texto para preenchimento ágil
    if EhPostItClique and Assigned(FOnEditarTexto) then
      FOnEditarTexto(Self, NovoEl, True);

    if FFerramenta <> fqlTracoLivre then
      SetFerramenta(fqlSelecionar);
    Exit;
  end;

  if FArrastandoElemento or FRedimensionando then
  begin
    if FArrastandoElemento and (not FMoveuNoArrasto) and FCliqueEmJaSelecionado and (FIdClicadoNoArrasto <> '') then
    begin
      DefinirSelecaoUnica(FIdClicadoNoArrasto);
      DispararSelecaoAlterada;
    end;
    FArrastandoElemento := False;
    FRedimensionando := False;
    FAlcaAtiva := aqlNenhuma;
    FCliqueEmJaSelecionado := False;
    FIdClicadoNoArrasto := '';
    SetLength(FOrigSelPos, 0);
    LimparFeedbackAncora;
    if FMoveuNoArrasto then
    begin
      AtualizarConectoresVinculadosQL(FCaso);
      RegistrarUndo(FSnapAntesOperacao);
      DispararAlterado;
    end;
    FSnapAntesOperacao := '';
    FMoveuNoArrasto := False;
    Invalidate;
  end;
end;

procedure TQuadroLivreCanvas.DblClick;
var
  El: TElementoQuadroLivre;
begin
  inherited DblClick;
  if FModoCrop then Exit;
  El := GetElementoSelecionado;
  if El = nil then Exit;
  if (El.Tipo = teqImagem) and (QuantidadeSelecionados = 1) then
  begin
    IniciarModoCrop;
    Exit;
  end;
  if El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqSeta, teqTexto] then
  begin
    if Assigned(FOnEditarTexto) then
      FOnEditarTexto(Self, El, False);
  end;
end;

function TQuadroLivreCanvas.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
var
  WXAntes, WYAntes, Fator, NovoZoom: Double;
begin
  Result := True;
  WXAntes := ScreenToWorldX(MousePos.X);
  WYAntes := ScreenToWorldY(MousePos.Y);
  if WheelDelta > 0 then
    Fator := 1.12
  else
    Fator := 1.0 / 1.12;
  NovoZoom := EnsureRange(FZoom * Fator, 0.25, 3.0);
  if Abs(NovoZoom - FZoom) < 1e-4 then Exit;
  FZoom := NovoZoom;
  FOffsetX := (MousePos.X / FZoom) - WXAntes;
  FOffsetY := (MousePos.Y / FZoom) - WYAntes;
  DispararZoomAlterado;
  Invalidate;
end;

procedure TQuadroLivreCanvas.KeyDown(var Key: Word; Shift: TShiftState);
var
  El: TElementoQuadroLivre;
begin
  inherited KeyDown(Key, Shift);

  if FModoCrop then
  begin
    if Key = VK_RETURN then
    begin
      ConfirmarModoCrop;
      Key := 0;
    end
    else if Key = VK_ESCAPE then
    begin
      CancelarModoCrop;
      Key := 0;
    end;
    Exit;
  end;

  if (Key = VK_DELETE) or (Key = VK_BACK) then
  begin
    if RemoverSelecao then Key := 0;
    Exit;
  end;

  if Key = VK_ESCAPE then
  begin
    if FDesenhandoNovo then
    begin
      FDesenhandoNovo := False;
      FreeAndNil(FElRascunho);
      LimparFeedbackAncora;
      Invalidate;
    end
    else if FFerramenta <> fqlSelecionar then
      SetFerramenta(fqlSelecionar)
    else if (FElementoSelId <> '') or (QuantidadeSelecionados > 0) then
    begin
      if FElementosSelIds <> nil then
        FElementosSelIds.Clear;
      FElementoSelId := '';
      DispararSelecaoAlterada;
      Invalidate;
    end;
    Key := 0;
    Exit;
  end;

  if (Key = VK_RETURN) or (Key = VK_F2) then
  begin
    if QuantidadeSelecionados = 1 then
    begin
      El := GetElementoSelecionado;
      if (El <> nil) and (El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqSeta, teqTexto]) and
         Assigned(FOnEditarTexto) then
      begin
        FOnEditarTexto(Self, El, False);
        Key := 0;
      end;
    end;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('A')) then
  begin
    SelecionarTodos;
    Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('C')) then
  begin
    if CopiarSelecao then Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('V')) then
  begin
    if ColarClipboard then Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('D')) then
  begin
    if DuplicarSelecao then Key := 0;
    Exit;
  end;

  // Atalhos rápidos sem modificadores (estilo Miro/Excalidraw)
  if Shift = [] then
  begin
    case Key of
      Ord('1'), Ord('V'): begin SetFerramenta(fqlSelecionar); Key := 0; end;
      Ord('2'), Ord('N'): begin SetFerramenta(fqlPostIt); Key := 0; end;
      Ord('3'), Ord('R'): begin SetFerramenta(fqlRetangulo); Key := 0; end;
      Ord('4'), Ord('O'): begin SetFerramenta(fqlElipse); Key := 0; end;
      Ord('5'), Ord('T'): begin SetFerramenta(fqlTexto); Key := 0; end;
      Ord('6'), Ord('A'): begin SetFerramenta(fqlSeta); Key := 0; end;
      Ord('7'), Ord('P'): begin SetFerramenta(fqlTracoLivre); Key := 0; end;
      Ord('8'), Ord('E'): begin SetFerramenta(fqlBorracha); Key := 0; end;
      Ord('0'): begin AjustarTela; Key := 0; end;
      VK_ADD, VK_OEM_PLUS: begin ZoomIn; Key := 0; end;
      VK_SUBTRACT, VK_OEM_MINUS: begin ZoomOut; Key := 0; end;
    end;
  end;
end;

procedure TQuadroLivreCanvas.AjustarTela;
var
  I: Integer;
  MinX, MinY, MaxX, MaxY, EMinX, EMinY, EMaxX, EMaxY, LargW, AltW, ZX, ZY: Double;
begin
  if (FCaso = nil) or (FCaso.QuadroLivre.Count = 0) then
  begin
    ResetZoom;
    Exit;
  end;

  AtualizarConectoresVinculadosQL(FCaso);
  FCaso.QuadroLivre[0].ObterRetanguloMundo(MinX, MinY, MaxX, MaxY);
  for I := 1 to FCaso.QuadroLivre.Count - 1 do
  begin
    FCaso.QuadroLivre[I].ObterRetanguloMundo(EMinX, EMinY, EMaxX, EMaxY);
    if EMinX < MinX then MinX := EMinX;
    if EMinY < MinY then MinY := EMinY;
    if EMaxX > MaxX then MaxX := EMaxX;
    if EMaxY > MaxY then MaxY := EMaxY;
  end;

  LargW := Max(120.0, (MaxX - MinX) + 96.0);
  AltW := Max(100.0, (MaxY - MinY) + 96.0);
  ZX := Max(100, Width) / LargW;
  ZY := Max(100, Height) / AltW;
  FZoom := EnsureRange(Min(ZX, ZY), 0.25, 1.5);
  FOffsetX := (Width / (2.0 * FZoom)) - ((MinX + MaxX) * 0.5);
  FOffsetY := (Height / (2.0 * FZoom)) - ((MinY + MaxY) * 0.5);
  DispararZoomAlterado;
  Invalidate;
end;

procedure TQuadroLivreCanvas.ZoomIn;
var
  CX, CY: Double;
begin
  CX := ScreenToWorldX(Width div 2);
  CY := ScreenToWorldY(Height div 2);
  FZoom := EnsureRange(FZoom * 1.18, 0.25, 3.0);
  FOffsetX := (Width / (2.0 * FZoom)) - CX;
  FOffsetY := (Height / (2.0 * FZoom)) - CY;
  DispararZoomAlterado;
  Invalidate;
end;

procedure TQuadroLivreCanvas.ZoomOut;
var
  CX, CY: Double;
begin
  CX := ScreenToWorldX(Width div 2);
  CY := ScreenToWorldY(Height div 2);
  FZoom := EnsureRange(FZoom / 1.18, 0.25, 3.0);
  FOffsetX := (Width / (2.0 * FZoom)) - CX;
  FOffsetY := (Height / (2.0 * FZoom)) - CY;
  DispararZoomAlterado;
  Invalidate;
end;

procedure TQuadroLivreCanvas.ResetZoom;
begin
  FZoom := 1.0;
  FOffsetX := 0.0;
  FOffsetY := 0.0;
  DispararZoomAlterado;
  Invalidate;
end;

procedure TQuadroLivreCanvas.LimparSelecaoEInteracao;
begin
  if FModoCrop then
    CancelarModoCrop;
  if FElementosSelIds <> nil then
    FElementosSelIds.Clear;
  if FLacoBaseIds <> nil then
    FLacoBaseIds.Clear;
  FElementoSelId := '';
  FElementoHoverId := '';
  FArrastandoElemento := False;
  FRedimensionando := False;
  FAlcaAtiva := aqlNenhuma;
  FDesenhandoNovo := False;
  FPanning := False;
  FApagando := False;
  FSelecionandoLaco := False;
  FCliqueEmJaSelecionado := False;
  FIdClicadoNoArrasto := '';
  SetLength(FOrigSelPos, 0);
  LimparFeedbackAncora;
  FreeAndNil(FElRascunho);
  AtualizarCursor;
  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.SelecionarPorId(const AId: string);
begin
  DefinirSelecaoUnica(AId);
  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.SelecionarVariosPorIds(const Ids: TStrings);
var
  I: Integer;
begin
  if FElementosSelIds = nil then Exit;
  FElementosSelIds.Clear;
  if (Ids <> nil) and (FCaso <> nil) then
  begin
    for I := 0 to Ids.Count - 1 do
      if (Ids[I] <> '') and (FCaso.BuscarElementoQuadroLivrePorId(Ids[I]) <> nil) then
        FElementosSelIds.Add(Ids[I]);
  end;
  SincronizarSelecaoPrimaria;
  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.SelecionarTodos;
var
  I: Integer;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) then Exit;
  FElementosSelIds.Clear;
  for I := 0 to FCaso.QuadroLivre.Count - 1 do
    FElementosSelIds.Add(FCaso.QuadroLivre[I].Id);
  SincronizarSelecaoPrimaria;
  DispararSelecaoAlterada;
  Invalidate;
end;

function TQuadroLivreCanvas.ElementoEstaSelecionado(const AId: string): Boolean;
begin
  Result := (AId <> '') and (FElementosSelIds <> nil) and (FElementosSelIds.IndexOf(AId) >= 0);
end;

procedure TQuadroLivreCanvas.ObterIdsSelecionados(Destino: TStrings);
begin
  if Destino = nil then Exit;
  Destino.Clear;
  if FElementosSelIds <> nil then
    Destino.AddStrings(FElementosSelIds);
end;

function TQuadroLivreCanvas.CopiarSelecaoParaJSON: string;
var
  JRoot: TJSONObject;
  JArr: TJSONArray;
  I: Integer;
  El: TElementoQuadroLivre;
begin
  Result := '';
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;

  JRoot := TJSONObject.Create;
  try
    JRoot.Add('formato', 'bfaboard_clip');
    JRoot.Add('versao', 1);
    JArr := TJSONArray.Create;
    for I := 0 to FElementosSelIds.Count - 1 do
    begin
      El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
      if El <> nil then
        JArr.Add(ElementoQuadroLivreParaJSON(El));
    end;
    if JArr.Count = 0 then
    begin
      JArr.Free;
      Exit;
    end;
    JRoot.Add('elementos', JArr);
    Result := JRoot.AsJSON;
  finally
    JRoot.Free;
  end;
end;

function TQuadroLivreCanvas.ColarDeJSON(const TextoJSON: string; DeslocX: Double; DeslocY: Double): Integer;
var
  Dado, DEls: TJSONData;
  JRoot: TJSONObject;
  JArr: TJSONArray;
  Clones: array of TElementoQuadroLivre;
  OldIds, NewIds: TStringList;
  I, IdxMap: Integer;
  El: TElementoQuadroLivre;
  Snap: string;
begin
  Result := 0;
  if (FCaso = nil) or (Trim(TextoJSON) = '') then Exit;

  Dado := nil;
  try
    Dado := GetJSON(TextoJSON);
  except
    Exit(0);
  end;

  if (Dado = nil) or (Dado.JSONType <> jtObject) then
  begin
    Dado.Free;
    Exit(0);
  end;

  OldIds := TStringList.Create;
  NewIds := TStringList.Create;
  SetLength(Clones, 0);
  try
    JRoot := TJSONObject(Dado);
    DEls := JRoot.Find('elementos');
    if (DEls = nil) or (DEls.JSONType <> jtArray) then Exit(0);
    JArr := TJSONArray(DEls);
    if JArr.Count = 0 then Exit(0);

    Snap := CapturarSnap;

    // 1) Cria clones com novos IDs e guarda mapa OldId -> NewId
    SetLength(Clones, JArr.Count);
    for I := 0 to JArr.Count - 1 do
    begin
      Clones[I] := nil;
      if JArr.Items[I].JSONType <> jtObject then Continue;
      El := JSONParaElementoQuadroLivre(TJSONObject(JArr.Items[I]));
      OldIds.Add(El.Id);
      El.Id := GerarId('ql-');
      NewIds.Add(El.Id);
      El.X := El.X + DeslocX;
      El.Y := El.Y + DeslocY;
      El.ZOrdem := FCaso.ProximoZOrdemQuadroLivre + I;
      Clones[I] := El;
    end;

    // 2) Remapeia âncoras dos conectores colados para os novos IDs copiados juntos
    for I := 0 to High(Clones) do
    begin
      El := Clones[I];
      if (El = nil) or (El.Tipo <> teqSeta) then Continue;

      if El.OrigemId <> '' then
      begin
        IdxMap := OldIds.IndexOf(El.OrigemId);
        if IdxMap >= 0 then
          El.OrigemId := NewIds[IdxMap]
        else
        begin
          El.OrigemId := '';
          El.AncoraOrigem := ancNenhuma;
        end;
      end;

      if El.DestinoId <> '' then
      begin
        IdxMap := OldIds.IndexOf(El.DestinoId);
        if IdxMap >= 0 then
          El.DestinoId := NewIds[IdxMap]
        else
        begin
          El.DestinoId := '';
          El.AncoraDestino := ancNenhuma;
        end;
      end;
    end;

    // 3) Adiciona ao quadro e seleciona os elementos colados
    if FElementosSelIds <> nil then
      FElementosSelIds.Clear;
    for I := 0 to High(Clones) do
    begin
      if Clones[I] = nil then Continue;
      FCaso.QuadroLivre.Add(Clones[I]);
      if FElementosSelIds <> nil then
        FElementosSelIds.Add(Clones[I].Id);
      Inc(Result);
    end;

    if Result > 0 then
    begin
      AtualizarConectoresVinculadosQL(FCaso);
      SincronizarSelecaoPrimaria;
      RegistrarUndo(Snap);
      DispararAlterado;
      DispararSelecaoAlterada;
      Invalidate;
    end;
  finally
    OldIds.Free;
    NewIds.Free;
    Dado.Free;
  end;
end;

function TQuadroLivreCanvas.CopiarSelecao: Boolean;
var
  Json: string;
begin
  Json := CopiarSelecaoParaJSON;
  Result := Json <> '';
  if Result then
  begin
    FClipboardJSON := Json;
    FContadorColagem := 0;
  end;
end;

function TQuadroLivreCanvas.ColarClipboard: Boolean;
var
  Offset: Double;
begin
  Result := False;
  if not TemClipboard then Exit;
  Inc(FContadorColagem);
  Offset := 20.0 * FContadorColagem;
  Result := ColarDeJSON(FClipboardJSON, Offset, Offset) > 0;
end;

function TQuadroLivreCanvas.RemoverSelecao: Boolean;
var
  Snap: string;
  IdsRemover: TStringList;
  I: Integer;
begin
  Result := False;
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;

  IdsRemover := TStringList.Create;
  try
    for I := 0 to FElementosSelIds.Count - 1 do
      if FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]) <> nil then
        IdsRemover.Add(FElementosSelIds[I]);
    if IdsRemover.Count = 0 then Exit;

    Snap := CapturarSnap;
    for I := 0 to IdsRemover.Count - 1 do
      FCaso.RemoverElementoQuadroLivrePorId(IdsRemover[I]);

    FElementosSelIds.Clear;
    FElementoSelId := '';
    FElementoHoverId := '';
    LimparFeedbackAncora;
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    Result := True;
  finally
    IdsRemover.Free;
  end;
end;

function TQuadroLivreCanvas.DuplicarSelecao: Boolean;
var
  Json: string;
begin
  Result := False;
  Json := CopiarSelecaoParaJSON;
  if Json = '' then Exit;
  Result := ColarDeJSON(Json, 24.0, 24.0) > 0;
end;

function TQuadroLivreCanvas.TrazerSelecaoParaFrente: Boolean;
var
  El: TElementoQuadroLivre;
  SelOrd: array of TIndiceOrdemQL;
  Chave: TIndiceOrdemQL;
  I, J, K, ProxZ: Integer;
  Snap: string;
begin
  Result := False;
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;

  SetLength(SelOrd, FElementosSelIds.Count);
  K := 0;
  for I := 0 to FCaso.QuadroLivre.Count - 1 do
  begin
    El := FCaso.QuadroLivre[I];
    if ElementoEstaSelecionado(El.Id) then
    begin
      if K >= Length(SelOrd) then SetLength(SelOrd, K + 1);
      SelOrd[K].Idx := I;
      SelOrd[K].ZOrdem := El.ZOrdem;
      Inc(K);
    end;
  end;
  SetLength(SelOrd, K);
  if K = 0 then Exit;

  for I := 1 to High(SelOrd) do
  begin
    Chave := SelOrd[I];
    J := I - 1;
    while (J >= 0) and (SelOrd[J].ZOrdem > Chave.ZOrdem) do
    begin
      SelOrd[J + 1] := SelOrd[J];
      Dec(J);
    end;
    SelOrd[J + 1] := Chave;
  end;

  Snap := CapturarSnap;
  ProxZ := FCaso.ProximoZOrdemQuadroLivre;
  for I := 0 to High(SelOrd) do
  begin
    FCaso.QuadroLivre[SelOrd[I].Idx].ZOrdem := ProxZ;
    Inc(ProxZ);
  end;
  RegistrarUndo(Snap);
  DispararAlterado;
  Invalidate;
  Result := True;
end;

function TQuadroLivreCanvas.EnviarSelecaoParaTras: Boolean;
var
  El: TElementoQuadroLivre;
  SelOrd: array of TIndiceOrdemQL;
  Chave: TIndiceOrdemQL;
  I, J, K, MinZ: Integer;
  Snap: string;
begin
  Result := False;
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;

  MinZ := 0;
  for I := 0 to FCaso.QuadroLivre.Count - 1 do
    if (I = 0) or (FCaso.QuadroLivre[I].ZOrdem < MinZ) then
      MinZ := FCaso.QuadroLivre[I].ZOrdem;

  SetLength(SelOrd, FElementosSelIds.Count);
  K := 0;
  for I := 0 to FCaso.QuadroLivre.Count - 1 do
  begin
    El := FCaso.QuadroLivre[I];
    if ElementoEstaSelecionado(El.Id) then
    begin
      if K >= Length(SelOrd) then SetLength(SelOrd, K + 1);
      SelOrd[K].Idx := I;
      SelOrd[K].ZOrdem := El.ZOrdem;
      Inc(K);
    end;
  end;
  SetLength(SelOrd, K);
  if K = 0 then Exit;

  for I := 1 to High(SelOrd) do
  begin
    Chave := SelOrd[I];
    J := I - 1;
    while (J >= 0) and (SelOrd[J].ZOrdem > Chave.ZOrdem) do
    begin
      SelOrd[J + 1] := SelOrd[J];
      Dec(J);
    end;
    SelOrd[J + 1] := Chave;
  end;

  Snap := CapturarSnap;
  for I := 0 to High(SelOrd) do
    FCaso.QuadroLivre[SelOrd[I].Idx].ZOrdem := MinZ - K + I;
  RegistrarUndo(Snap);
  DispararAlterado;
  Invalidate;
  Result := True;
end;

procedure TQuadroLivreCanvas.AplicarCorBordaSelecao(const ACorHex: string);
var
  El: TElementoQuadroLivre;
  Snap, Norm: string;
  I: Integer;
  Alterou: Boolean;
begin
  Norm := NormalizarHexCorQL(ACorHex);
  FCorBordaAtivaHex := Norm;
  if FElRascunho <> nil then
    FElRascunho.CorBordaHex := Norm;

  Alterou := False;
  if (FCaso <> nil) and (FElementosSelIds <> nil) and (FElementosSelIds.Count > 0) then
  begin
    Snap := CapturarSnap;
    for I := 0 to FElementosSelIds.Count - 1 do
    begin
      El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
      if (El <> nil) and (not SameText(NormalizarHexCorQL(El.CorBordaHex), Norm)) then
      begin
        El.CorBordaHex := Norm;
        Alterou := True;
      end;
    end;
    if Alterou then
    begin
      RegistrarUndo(Snap);
      DispararAlterado;
      DispararSelecaoAlterada;
      Invalidate;
      if HandleAllocated then Update;
      Exit;
    end;
  end;

  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.AplicarCorFundoSelecao(const ACorHex: string);
var
  El: TElementoQuadroLivre;
  Snap, Norm, NormEl: string;
  I: Integer;
  Alterou: Boolean;
begin
  Norm := NormalizarHexCorQL(ACorHex);
  FCorFundoAtivaHex := Norm;
  if Norm <> '' then
    FCorPostItAtivaHex := Norm;
  if FElRascunho <> nil then
  begin
    if (FElRascunho.Tipo = teqPostIt) and (Norm = '') then
      FElRascunho.CorFundoHex := FCorPostItAtivaHex
    else
      FElRascunho.CorFundoHex := Norm;
  end;

  Alterou := False;
  if (FCaso <> nil) and (FElementosSelIds <> nil) and (FElementosSelIds.Count > 0) then
  begin
    Snap := CapturarSnap;
    for I := 0 to FElementosSelIds.Count - 1 do
    begin
      El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
      if (El = nil) or (not (El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqTexto])) then
        Continue;
      NormEl := Norm;
      // Post-it não fica transparente: se pedir vazio, volta ao amarelo padrão
      if (El.Tipo = teqPostIt) and (NormEl = '') then
        NormEl := COR_POSTIT_PADRAO_HEX;
      if not SameText(NormalizarHexCorQL(El.CorFundoHex), NormEl) then
      begin
        El.CorFundoHex := NormEl;
        Alterou := True;
      end;
    end;
    if Alterou then
    begin
      RegistrarUndo(Snap);
      DispararAlterado;
      DispararSelecaoAlterada;
      Invalidate;
      if HandleAllocated then Update;
      Exit;
    end;
  end;

  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.AplicarEspessuraSelecao(AEspessura: Integer);
var
  El: TElementoQuadroLivre;
  Snap: string;
  Esp, I: Integer;
  Alterou: Boolean;
begin
  Esp := EnsureRange(AEspessura, 1, 8);
  FEspessuraAtiva := Esp;
  if FElRascunho <> nil then
    FElRascunho.Espessura := Esp;

  Alterou := False;
  if (FCaso <> nil) and (FElementosSelIds <> nil) and (FElementosSelIds.Count > 0) then
  begin
    Snap := CapturarSnap;
    for I := 0 to FElementosSelIds.Count - 1 do
    begin
      El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
      if (El <> nil) and (El.Espessura <> Esp) then
      begin
        El.Espessura := Esp;
        Alterou := True;
      end;
    end;
    if Alterou then
    begin
      RegistrarUndo(Snap);
      DispararAlterado;
      DispararSelecaoAlterada;
      Invalidate;
      if HandleAllocated then Update;
      Exit;
    end;
  end;

  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.AplicarEstiloConectorSelecao(AEstilo: TEstiloConectorQL);
var
  El: TElementoQuadroLivre;
  Snap: string;
  I: Integer;
  Alterou: Boolean;
begin
  FEstiloConectorAtivo := AEstilo;
  if FElRascunho <> nil then
    FElRascunho.EstiloConector := AEstilo;

  Alterou := False;
  if (FCaso <> nil) and (FElementosSelIds <> nil) and (FElementosSelIds.Count > 0) then
  begin
    Snap := CapturarSnap;
    for I := 0 to FElementosSelIds.Count - 1 do
    begin
      El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
      if (El <> nil) and (El.Tipo = teqSeta) and (El.EstiloConector <> AEstilo) then
      begin
        El.EstiloConector := AEstilo;
        Alterou := True;
      end;
    end;
    if Alterou then
    begin
      RegistrarUndo(Snap);
      DispararAlterado;
      DispararSelecaoAlterada;
      Invalidate;
      if HandleAllocated then Update;
      Exit;
    end;
  end;

  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TQuadroLivreCanvas.LimparCacheImagens;
begin
  if FCacheImagens <> nil then
    FCacheImagens.Limpar;
end;

function TQuadroLivreCanvas.InserirImagemDeArquivo(const Caminho: string): TElementoQuadroLivre;
const
  MAX_DIM_INICIAL = 420.0;
var
  FS: TFileStream;
  Bytes: RawByteString;
  B64, Mime, Snap: string;
  Img: TFPMemoryImage;
  OrigW, OrigH: Integer;
  Esc, W, H, CentroX, CentroY: Double;
  El: TElementoQuadroLivre;
begin
  Result := nil;
  if (FCaso = nil) or (Trim(Caminho) = '') or (not FileExists(Caminho)) then
    raise Exception.Create('Arquivo de imagem não encontrado.');

  FS := TFileStream.Create(Caminho, fmOpenRead or fmShareDenyWrite);
  try
    if FS.Size <= 0 then
      raise Exception.Create('O arquivo de imagem está vazio.');
    if FS.Size > 25 * 1024 * 1024 then
      raise Exception.Create('A imagem excede o limite de 25 MB para incorporação portátil no quadro.');
    SetLength(Bytes, FS.Size);
    FS.ReadBuffer(Bytes[1], FS.Size);
  finally
    FS.Free;
  end;

  Mime := DetectarMimeImagemBytesQL(Bytes, ExtractFileExt(Caminho));
  B64 := EncodeStringBase64(string(Bytes));
  Img := DecodificarBase64ParaFPImageQL(B64, Mime);
  if Img = nil then
    raise Exception.Create('Não foi possível decodificar a imagem. Utilize arquivos PNG ou JPG válidos.');
  try
    OrigW := Img.Width;
    OrigH := Img.Height;
  finally
    Img.Free;
  end;

  if (OrigW <= 0) or (OrigH <= 0) then
    raise Exception.Create('Dimensões da imagem inválidas.');

  Esc := Min(1.0, MAX_DIM_INICIAL / Max(OrigW, OrigH));
  W := Max(24.0, Round(OrigW * Esc));
  H := Max(24.0, Round(OrigH * Esc));

  if (Width > 40) and (Height > 40) then
  begin
    CentroX := ScreenToWorldX(Width div 2);
    CentroY := ScreenToWorldY(Height div 2);
  end
  else
  begin
    CentroX := 260.0;
    CentroY := 180.0;
  end;

  Snap := CapturarSnap;
  El := TElementoQuadroLivre.Create;
  El.Tipo := teqImagem;
  El.X := AplicarSnapValor(CentroX - W * 0.5);
  El.Y := AplicarSnapValor(CentroY - H * 0.5);
  El.Largura := W;
  El.Altura := H;
  El.CorBordaHex := '';
  El.CorFundoHex := '';
  El.Espessura := 2;
  El.ImagemBase64 := B64;
  El.ImagemMime := Mime;
  El.Opacidade := 100;
  El.RotacaoGraus := 0;
  El.EspelharH := False;
  El.EspelharV := False;
  El.CropEsq := 0.0;
  El.CropTopo := 0.0;
  El.CropDir := 0.0;
  El.CropBase := 0.0;
  El.ZOrdem := FCaso.ProximoZOrdemQuadroLivre;
  FCaso.QuadroLivre.Add(El);

  FFerramenta := fqlSelecionar;
  AtualizarCursor;
  DefinirSelecaoUnica(El.Id);
  RegistrarUndo(Snap);
  DispararFerramentaAlterada;
  DispararAlterado;
  DispararSelecaoAlterada;
  Invalidate;
  if HandleAllocated then Update;
  Result := El;
end;

procedure TQuadroLivreCanvas.GirarSelecaoImagem(DeltaGraus: Integer);
var
  El: TElementoQuadroLivre;
  Snap: string;
  I, NovoRot: Integer;
  Alterou: Boolean;
  CX, CY, TmpW: Double;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  Snap := CapturarSnap;
  Alterou := False;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if (El <> nil) and (El.Tipo = teqImagem) then
    begin
      NovoRot := (((El.RotacaoGraus + DeltaGraus) mod 360) + 360) mod 360;
      El.RotacaoGraus := NovoRot;
      // Ao girar em múltiplos ímpares de 90°, troca largura e altura preservando o centro
      if (Abs(DeltaGraus) mod 180) = 90 then
      begin
        CX := El.X + El.Largura * 0.5;
        CY := El.Y + El.Altura * 0.5;
        TmpW := El.Largura;
        El.Largura := El.Altura;
        El.Altura := TmpW;
        El.X := CX - El.Largura * 0.5;
        El.Y := CY - El.Altura * 0.5;
      end;
      Alterou := True;
    end;
  end;
  if Alterou then
  begin
    AtualizarConectoresVinculadosQL(FCaso);
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if HandleAllocated then Update;
  end;
end;

procedure TQuadroLivreCanvas.EspelharSelecaoImagemH;
var
  El: TElementoQuadroLivre;
  Snap: string;
  I: Integer;
  Alterou: Boolean;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  Snap := CapturarSnap;
  Alterou := False;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if (El <> nil) and (El.Tipo = teqImagem) then
    begin
      El.EspelharH := not El.EspelharH;
      Alterou := True;
    end;
  end;
  if Alterou then
  begin
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if HandleAllocated then Update;
  end;
end;

procedure TQuadroLivreCanvas.EspelharSelecaoImagemV;
var
  El: TElementoQuadroLivre;
  Snap: string;
  I: Integer;
  Alterou: Boolean;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  Snap := CapturarSnap;
  Alterou := False;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if (El <> nil) and (El.Tipo = teqImagem) then
    begin
      El.EspelharV := not El.EspelharV;
      Alterou := True;
    end;
  end;
  if Alterou then
  begin
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if HandleAllocated then Update;
  end;
end;

procedure TQuadroLivreCanvas.AplicarOpacidadeSelecaoImagem(AOpacidade: Integer);
var
  El: TElementoQuadroLivre;
  Snap: string;
  I, Op: Integer;
  Alterou: Boolean;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  Op := EnsureRange(AOpacidade, 0, 100);
  Snap := CapturarSnap;
  Alterou := False;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if (El <> nil) and (El.Tipo = teqImagem) and (El.Opacidade <> Op) then
    begin
      El.Opacidade := Op;
      Alterou := True;
    end;
  end;
  if Alterou then
  begin
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if HandleAllocated then Update;
  end;
end;

procedure TQuadroLivreCanvas.LiberarBitmapsCrop;
begin
  FreeAndNil(FCropBmpInteiro);
  FreeAndNil(FCropBmpEscurecido);
end;

procedure TQuadroLivreCanvas.ObterRetangulosCropTela(out RFull, RCrop: TRect);
var
  CX1, CY1, CX2, CY2: Double;
begin
  RFull := Rect(
    WorldToScreenX(FCropFullX),
    WorldToScreenY(FCropFullY),
    WorldToScreenX(FCropFullX + FCropFullW),
    WorldToScreenY(FCropFullY + FCropFullH)
  );
  CX1 := FCropFullX + FCropVisEsq * FCropFullW;
  CY1 := FCropFullY + FCropVisTopo * FCropFullH;
  CX2 := FCropFullX + (1.0 - FCropVisDir) * FCropFullW;
  CY2 := FCropFullY + (1.0 - FCropVisBase) * FCropFullH;
  RCrop := Rect(
    WorldToScreenX(CX1),
    WorldToScreenY(CY1),
    WorldToScreenX(CX2),
    WorldToScreenY(CY2)
  );
end;

function TQuadroLivreCanvas.HitTestAlcaCrop(SX, SY: Integer): TAlcaCropQL;
const
  TOL_C = 9;
  TOL_L = 8;
var
  RFull, RCrop: TRect;
  MX, MY: Integer;
begin
  Result := acqNenhuma;
  if not FModoCrop then Exit;
  ObterRetangulosCropTela(RFull, RCrop);

  // Cantos primeiro (prioridade sobre os lados)
  if (Abs(SX - RCrop.Left) <= TOL_C) and (Abs(SY - RCrop.Top) <= TOL_C) then Exit(acqTopoEsq);
  if (Abs(SX - RCrop.Right) <= TOL_C) and (Abs(SY - RCrop.Top) <= TOL_C) then Exit(acqTopoDir);
  if (Abs(SX - RCrop.Left) <= TOL_C) and (Abs(SY - RCrop.Bottom) <= TOL_C) then Exit(acqBaseEsq);
  if (Abs(SX - RCrop.Right) <= TOL_C) and (Abs(SY - RCrop.Bottom) <= TOL_C) then Exit(acqBaseDir);

  // Alças dos 4 lados (meio ou toda a borda)
  MX := (RCrop.Left + RCrop.Right) div 2;
  MY := (RCrop.Top + RCrop.Bottom) div 2;
  if (Abs(SY - RCrop.Top) <= TOL_L) and (SX >= RCrop.Left + TOL_C) and (SX <= RCrop.Right - TOL_C) then Exit(acqTopo);
  if (Abs(SY - RCrop.Bottom) <= TOL_L) and (SX >= RCrop.Left + TOL_C) and (SX <= RCrop.Right - TOL_C) then Exit(acqBase);
  if (Abs(SX - RCrop.Left) <= TOL_L) and (SY >= RCrop.Top + TOL_C) and (SY <= RCrop.Bottom - TOL_C) then Exit(acqEsq);
  if (Abs(SX - RCrop.Right) <= TOL_L) and (SY >= RCrop.Top + TOL_C) and (SY <= RCrop.Bottom - TOL_C) then Exit(acqDir);
  if (Abs(SX - MX) <= 14) and (Abs(SY - RCrop.Top) <= TOL_C) then Exit(acqTopo);
  if (Abs(SX - MX) <= 14) and (Abs(SY - RCrop.Bottom) <= TOL_C) then Exit(acqBase);
  if (Abs(SX - RCrop.Left) <= TOL_C) and (Abs(SY - MY) <= 14) then Exit(acqEsq);
  if (Abs(SX - RCrop.Right) <= TOL_C) and (Abs(SY - MY) <= 14) then Exit(acqDir);
end;

procedure TQuadroLivreCanvas.DesenharOverlayModoCrop;
var
  RFull, RCrop: TRect;
  SavedDC, MX, MY, T1, T2, AlcaC, AlcaL: Integer;
  CorMoldura, CorAlcaBorda: TColor;
begin
  if not FModoCrop then Exit;
  ObterRetangulosCropTela(RFull, RCrop);

  // 1. Imagem inteira levemente escurecida fora da área de recorte
  if (FCropBmpEscurecido <> nil) and (FCropBmpEscurecido.Width > 0) and (FCropBmpEscurecido.Height > 0) then
    Canvas.StretchDraw(RFull, FCropBmpEscurecido);

  // Contorno suave da imagem completa original
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Style := psDot;
  Canvas.Pen.Width := 1;
  if FTemaEscuro then Canvas.Pen.Color := $00A0988C else Canvas.Pen.Color := $00706A62;
  Canvas.Rectangle(RFull);

  // 2. Área de recorte ativa em brilho pleno (usando ClipRect)
  if (FCropBmpInteiro <> nil) and (FCropBmpInteiro.Width > 0) and (FCropBmpInteiro.Height > 0) and
     (RCrop.Right > RCrop.Left) and (RCrop.Bottom > RCrop.Top) then
  begin
    SavedDC := SaveDC(Canvas.Handle);
    try
      IntersectClipRect(Canvas.Handle, RCrop.Left, RCrop.Top, RCrop.Right, RCrop.Bottom);
      Canvas.StretchDraw(RFull, FCropBmpInteiro);
    finally
      RestoreDC(Canvas.Handle, SavedDC);
    end;
  end;

  // 3. Grade de terços sutil dentro da área de recorte
  if (RCrop.Right - RCrop.Left >= 36) and (RCrop.Bottom - RCrop.Top >= 36) then
  begin
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := $00DCDCDC;
    T1 := RCrop.Left + (RCrop.Right - RCrop.Left) div 3;
    T2 := RCrop.Left + ((RCrop.Right - RCrop.Left) * 2) div 3;
    Canvas.MoveTo(T1, RCrop.Top + 1);
    Canvas.LineTo(T1, RCrop.Bottom - 1);
    Canvas.MoveTo(T2, RCrop.Top + 1);
    Canvas.LineTo(T2, RCrop.Bottom - 1);

    T1 := RCrop.Top + (RCrop.Bottom - RCrop.Top) div 3;
    T2 := RCrop.Top + ((RCrop.Bottom - RCrop.Top) * 2) div 3;
    Canvas.MoveTo(RCrop.Left + 1, T1);
    Canvas.LineTo(RCrop.Right - 1, T1);
    Canvas.MoveTo(RCrop.Left + 1, T2);
    Canvas.LineTo(RCrop.Right - 1, T2);
  end;

  // 4. Moldura da área de recorte
  if FTemaEscuro then
  begin
    CorMoldura := $00F2A75A;
    CorAlcaBorda := $00262421;
  end
  else
  begin
    CorMoldura := $00A65B1C;
    CorAlcaBorda := $00222222;
  end;
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Color := CorMoldura;
  Canvas.Pen.Width := 2;
  Canvas.Rectangle(RCrop);

  // 5. Alças de recorte nos 4 cantos e 4 lados
  AlcaC := 5;
  AlcaL := 12;
  MX := (RCrop.Left + RCrop.Right) div 2;
  MY := (RCrop.Top + RCrop.Bottom) div 2;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := clWhite;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Color := CorAlcaBorda;
  Canvas.Pen.Width := 1;

  // 4 cantos
  Canvas.Rectangle(RCrop.Left - AlcaC, RCrop.Top - AlcaC, RCrop.Left + AlcaC, RCrop.Top + AlcaC);
  Canvas.Rectangle(RCrop.Right - AlcaC, RCrop.Top - AlcaC, RCrop.Right + AlcaC, RCrop.Top + AlcaC);
  Canvas.Rectangle(RCrop.Left - AlcaC, RCrop.Bottom - AlcaC, RCrop.Left + AlcaC, RCrop.Bottom + AlcaC);
  Canvas.Rectangle(RCrop.Right - AlcaC, RCrop.Bottom - AlcaC, RCrop.Right + AlcaC, RCrop.Bottom + AlcaC);

  // 4 lados (barras retangulares estilo Canva)
  Canvas.Rectangle(MX - AlcaL, RCrop.Top - 3, MX + AlcaL, RCrop.Top + 4);
  Canvas.Rectangle(MX - AlcaL, RCrop.Bottom - 3, MX + AlcaL, RCrop.Bottom + 4);
  Canvas.Rectangle(RCrop.Left - 3, MY - AlcaL, RCrop.Left + 4, MY + AlcaL);
  Canvas.Rectangle(RCrop.Right - 3, MY - AlcaL, RCrop.Right + 4, MY + AlcaL);
end;

function TQuadroLivreCanvas.IniciarModoCrop: Boolean;
var
  El: TElementoQuadroLivre;
  VEsq, VTopo, VDir, VBase, FracW, FracH: Double;
begin
  Result := False;
  if FModoCrop then Exit(True);
  if (FCaso = nil) or (QuantidadeSelecionados <> 1) then Exit;
  El := GetElementoSelecionado;
  if (El = nil) or (El.Tipo <> teqImagem) or (El.ImagemBase64 = '') then Exit;

  if FCacheImagens = nil then
    FCacheImagens := TCacheImagensQL.Create;

  LiberarBitmapsCrop;
  FCropBmpInteiro := FCacheImagens.ObterBitmapSemCrop(El, 1.0);
  FCropBmpEscurecido := FCacheImagens.ObterBitmapSemCrop(El, 0.42);
  if (FCropBmpInteiro = nil) or (FCropBmpEscurecido = nil) then
  begin
    LiberarBitmapsCrop;
    Exit;
  end;

  CropBaseParaVisualQL(
    El.CropEsq, El.CropTopo, El.CropDir, El.CropBase,
    El.RotacaoGraus, El.EspelharH, El.EspelharV,
    VEsq, VTopo, VDir, VBase
  );

  FracW := Max(0.05, 1.0 - VEsq - VDir);
  FracH := Max(0.05, 1.0 - VTopo - VBase);

  FCropFullW := Abs(El.Largura) / FracW;
  FCropFullH := Abs(El.Altura) / FracH;
  FCropFullX := Min(El.X, El.X + El.Largura) - VEsq * FCropFullW;
  FCropFullY := Min(El.Y, El.Y + El.Altura) - VTopo * FCropFullH;

  FCropVisEsq := VEsq;
  FCropVisTopo := VTopo;
  FCropVisDir := VDir;
  FCropVisBase := VBase;
  FCropElId := El.Id;
  FCropArrastando := False;
  FCropAlcaAtiva := acqNenhuma;
  FModoCrop := True;

  FArrastandoElemento := False;
  FRedimensionando := False;
  FDesenhandoNovo := False;
  FSelecionandoLaco := False;

  DispararSelecaoAlterada;
  Invalidate;
  if HandleAllocated then Update;
  Result := True;
end;

function TQuadroLivreCanvas.ConfirmarModoCrop: Boolean;
var
  El: TElementoQuadroLivre;
  Snap: string;
  CEsq, CTopo, CDir, CBase: Double;
  NovoX, NovoY, NovoW, NovoH: Double;
  Mudou: Boolean;
begin
  Result := False;
  if not FModoCrop then Exit;
  FModoCrop := False;
  FCropArrastando := False;
  FCropAlcaAtiva := acqNenhuma;
  LiberarBitmapsCrop;

  El := nil;
  if (FCaso <> nil) and (FCropElId <> '') then
    El := FCaso.BuscarElementoQuadroLivrePorId(FCropElId);
  FCropElId := '';

  if (El <> nil) and (El.Tipo = teqImagem) then
  begin
    CropVisualParaBaseQL(
      FCropVisEsq, FCropVisTopo, FCropVisDir, FCropVisBase,
      El.RotacaoGraus, El.EspelharH, El.EspelharV,
      CEsq, CTopo, CDir, CBase
    );
    NovoX := FCropFullX + FCropVisEsq * FCropFullW;
    NovoY := FCropFullY + FCropVisTopo * FCropFullH;
    NovoW := Max(16.0, (1.0 - FCropVisEsq - FCropVisDir) * FCropFullW);
    NovoH := Max(16.0, (1.0 - FCropVisTopo - FCropVisBase) * FCropFullH);

    Mudou :=
      (Abs(El.CropEsq - CEsq) > 0.0005) or
      (Abs(El.CropTopo - CTopo) > 0.0005) or
      (Abs(El.CropDir - CDir) > 0.0005) or
      (Abs(El.CropBase - CBase) > 0.0005) or
      (Abs(El.X - NovoX) > 0.5) or
      (Abs(El.Y - NovoY) > 0.5) or
      (Abs(El.Largura - NovoW) > 0.5) or
      (Abs(El.Altura - NovoH) > 0.5);

    if Mudou then
    begin
      Snap := CapturarSnap;
      El.CropEsq := CEsq;
      El.CropTopo := CTopo;
      El.CropDir := CDir;
      El.CropBase := CBase;
      El.X := NovoX;
      El.Y := NovoY;
      El.Largura := NovoW;
      El.Altura := NovoH;
      AtualizarConectoresVinculadosQL(FCaso);
      RegistrarUndo(Snap);
      DispararAlterado;
      Result := True;
    end;
  end;

  AtualizarCursor;
  DispararSelecaoAlterada;
  Invalidate;
  if HandleAllocated then Update;
end;

procedure TQuadroLivreCanvas.CancelarModoCrop;
begin
  if not FModoCrop then Exit;
  FModoCrop := False;
  FCropArrastando := False;
  FCropAlcaAtiva := acqNenhuma;
  FCropElId := '';
  LiberarBitmapsCrop;
  AtualizarCursor;
  DispararSelecaoAlterada;
  Invalidate;
  if HandleAllocated then Update;
end;

procedure TQuadroLivreCanvas.RestaurarCropSelecaoImagem;
var
  El: TElementoQuadroLivre;
  Snap: string;
  I: Integer;
  Alterou: Boolean;
  VEsq, VTopo, VDir, VBase, FracW, FracH, FullW, FullH: Double;
begin
  if FModoCrop then
  begin
    FCropVisEsq := 0.0;
    FCropVisTopo := 0.0;
    FCropVisDir := 0.0;
    FCropVisBase := 0.0;
    Invalidate;
    if HandleAllocated then Update;
    Exit;
  end;

  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  Snap := CapturarSnap;
  Alterou := False;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if (El <> nil) and (El.Tipo = teqImagem) and
       ((El.CropEsq > 0.0001) or (El.CropTopo > 0.0001) or (El.CropDir > 0.0001) or (El.CropBase > 0.0001)) then
    begin
      CropBaseParaVisualQL(
        El.CropEsq, El.CropTopo, El.CropDir, El.CropBase,
        El.RotacaoGraus, El.EspelharH, El.EspelharV,
        VEsq, VTopo, VDir, VBase
      );
      FracW := Max(0.05, 1.0 - VEsq - VDir);
      FracH := Max(0.05, 1.0 - VTopo - VBase);
      FullW := Abs(El.Largura) / FracW;
      FullH := Abs(El.Altura) / FracH;
      El.X := Min(El.X, El.X + El.Largura) - VEsq * FullW;
      El.Y := Min(El.Y, El.Y + El.Altura) - VTopo * FullH;
      El.Largura := FullW;
      El.Altura := FullH;
      El.CropEsq := 0.0;
      El.CropTopo := 0.0;
      El.CropDir := 0.0;
      El.CropBase := 0.0;
      Alterou := True;
    end;
  end;
  if Alterou then
  begin
    AtualizarConectoresVinculadosQL(FCaso);
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if HandleAllocated then Update;
  end;
end;

procedure TQuadroLivreCanvas.AplicarRaioCantoSelecaoImagem(ARaioCanto: Integer);
var
  El: TElementoQuadroLivre;
  Snap: string;
  I, RaioC: Integer;
  Alterou: Boolean;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  RaioC := EnsureRange(ARaioCanto, 0, 50);
  Snap := CapturarSnap;
  Alterou := False;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if (El <> nil) and (El.Tipo = teqImagem) and (El.RaioCanto <> RaioC) then
    begin
      El.RaioCanto := RaioC;
      Alterou := True;
    end;
  end;
  if Alterou then
  begin
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if HandleAllocated then Update;
  end;
end;

procedure TQuadroLivreCanvas.AplicarBrilhoContrasteSelecaoImagem(ABrilho, AContraste: Integer);
var
  El: TElementoQuadroLivre;
  Snap: string;
  I, Bril, Contr: Integer;
  Alterou: Boolean;
begin
  if (FCaso = nil) or (FElementosSelIds = nil) or (FElementosSelIds.Count = 0) then Exit;
  Bril := EnsureRange(ABrilho, -100, 100);
  Contr := EnsureRange(AContraste, -100, 100);
  Snap := CapturarSnap;
  Alterou := False;
  for I := 0 to FElementosSelIds.Count - 1 do
  begin
    El := FCaso.BuscarElementoQuadroLivrePorId(FElementosSelIds[I]);
    if (El <> nil) and (El.Tipo = teqImagem) and
       ((El.Brilho <> Bril) or (El.Contraste <> Contr)) then
    begin
      El.Brilho := Bril;
      El.Contraste := Contr;
      Alterou := True;
    end;
  end;
  if Alterou then
  begin
    RegistrarUndo(Snap);
    DispararAlterado;
    DispararSelecaoAlterada;
    Invalidate;
    if HandleAllocated then Update;
  end;
end;

end.
