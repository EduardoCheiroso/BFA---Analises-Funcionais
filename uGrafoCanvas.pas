unit uGrafoCanvas;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, Controls, Graphics, Menus, ExtCtrls, LCLType, LCLIntf, Math,
  uModelo, uPersistencia;

type
  TNoEvento = procedure(Sender: TObject; Linha: TLinha) of object;
  TCriarNoEvento = procedure(Sender: TObject; WorldX, WorldY: Double) of object;
  TGrafoAvisoEvento = procedure(Sender: TObject; const Mensagem: string; EhCiclo: Boolean) of object;
  TEditarSetaEvento = procedure(Sender: TObject; const OrigemId, DestinoId: string; Ligacao: TLigacaoVisual) of object;

  TNoOrganogramaEvento = procedure(Sender: TObject; No: TNoOrganograma) of object;
  TArestaOrganogramaEvento = procedure(Sender: TObject; Aresta: TArestaOrganograma) of object;
  TConectarNosOrganogramaEvento = procedure(Sender: TObject; Origem, Destino: TNoOrganograma) of object;
  TCapturarSnapshotEvento = function: string of object;
  TRegistrarUndoEvento = procedure(const SnapAnterior: string) of object;

  TModoOrganizacaoGrafo = (
    mogLivre,
    mogLinhaReta,
    mogEmCamadas
  );

  TPontosWorld = array of TPontoLigacao;

  TRotaSetaCache = record
    OrigemId: string;
    DestinoId: string;
    Pontos: TPontosWorld;
    AlcasMeio: TPontosWorld;
    PontosControle: TPontosWorld;
    PontoMedio: TPontoLigacao;
    ZOrdem: string;
    Rotulo: string;
    CorHex: string;
    Espessura: Integer;
    EhManual: Boolean;
    EhOrtogonal: Boolean;
    EhRetroalimentacao: Boolean;
  end;

  { TGrafoCanvas }
  TGrafoCanvas = class(TCustomControl)
  private
    FCaso: TCaso;
    FTemaEscuro: Boolean;
    FSnapGrade: Boolean;
    FTamanhoGrade: Integer;
    FMostrarMinimapa: Boolean;
    FModoSolto: Boolean;
    FRoteamentoOrtogonal: Boolean;
    FModoOrganizacao: TModoOrganizacaoGrafo;
    FTamanhoFonteBase: Integer;
    FZoom: Double;
    FOffsetX: Double;
    FOffsetY: Double;

    FTextoFiltro: string;
    FFiltroComportamentoId: string;
    FFiltroFase: string;

    FLinhaSelecionadaId: string;
    FChaveSelecionada: string;
    FConexaoOrigemId: string;
    FConexaoDestinoId: string;

    // Estado de interação
    FArrastandoNo: Boolean;
    FNoArrastadoChave: string;
    FArrastoOffsetWorldX: Double;
    FArrastoOffsetWorldY: Double;
    FArrastoMoveu: Boolean;
    FEstadoAntesArrasto: string;

    FPanning: Boolean;
    FPanInicioX: Integer;
    FPanInicioY: Integer;
    FPanOffsetInicialX: Double;
    FPanOffsetInicialY: Double;

    FConectando: Boolean;
    FModoLigarClique: Boolean;
    FConectandoOrigemId: string;
    FNoAlvoConexaoId: string;
    FNoHoverId: string;
    FAnimFase: Integer;
    FTimerAnimacao: TTimer;
    FMouseAtualX: Integer;
    FMouseAtualY: Integer;
    FPopupWorldX: Double;
    FPopupWorldY: Double;

    FArrastandoMinimapa: Boolean;
    FMinimapaRect: TRect;

    FArrastandoPontoIdx: Integer;
    FInserindoPontoSegIdx: Integer;
    FArrastandoPontoMoveu: Boolean;
    FRotasCache: array of TRotaSetaCache;
    FRotasSujas: Boolean;

    // Menus de contexto (nó, seta e fundo)
    FPopNo: TPopupMenu;
    FMnuNoEditar: TMenuItem;
    FMnuNoDuplicar: TMenuItem;
    FMnuNoLigarA: TMenuItem;
    FMnuNoReunirSeparar: TMenuItem;
    FMnuNoExcluir: TMenuItem;

    FPopSeta: TPopupMenu;
    FMnuSetaEditar: TMenuItem;
    FMnuSetaAuto: TMenuItem;
    FMnuSetaModo: TMenuItem;
    FMnuSetaFrente: TMenuItem;
    FMnuSetaTras: TMenuItem;
    FMnuSetaInverter: TMenuItem;
    FMnuSetaRemover: TMenuItem;

    FPopFundo: TPopupMenu;
    FMnuFundoNovaLinha: TMenuItem;

    // Pilha Undo / Redo (snapshots completos do caso + modo do grafo)
    FUndoStack: TStringList;
    FRedoStack: TStringList;

    FOnSelecionarNo: TNoEvento;
    FOnEditarNo: TNoEvento;
    FOnDuplicarNo: TNoEvento;
    FOnCriarNo: TCriarNoEvento;
    FOnExcluirNo: TNoEvento;
    FOnAlterado: TNotifyEvent;
    FOnEstruturaAlterada: TNotifyEvent;
    FOnAvisoGrafo: TGrafoAvisoEvento;
    FOnEditarSeta: TEditarSetaEvento;

    procedure SetCaso(AValue: TCaso);
    procedure SetTemaEscuro(AValue: Boolean);
    procedure SetSnapGrade(AValue: Boolean);
    procedure SetMostrarMinimapa(AValue: Boolean);
    procedure SetModoSolto(AValue: Boolean);
    procedure SetRoteamentoOrtogonal(AValue: Boolean);
    procedure SetModoOrganizacao(AValue: TModoOrganizacaoGrafo);
    procedure SetTamanhoFonteBase(AValue: Integer);
    procedure SetTextoFiltro(const AValue: string);
    procedure SetFiltroComportamentoId(const AValue: string);
    procedure SetFiltroFase(const AValue: string);
    function GetLinhaSelecionada: TLinha;
    procedure SetLinhaSelecionada(AValue: TLinha);
    function GetPodeDesfazer: Boolean;
    function GetPodeRefazer: Boolean;

    function CapturarSnapshot: string;
    procedure RestaurarSnapshot(const Snap: string);
    procedure RegistrarUndoSnapshot(const SnapAnterior: string);
    procedure AplicarOrganizacao(Modo: TModoOrganizacaoGrafo; const SnapExterno: string = '');

    function ScreenToWorldX(SX: Integer): Double;
    function ScreenToWorldY(SY: Integer): Double;
    function WorldToScreenX(WX: Double): Integer;
    function WorldToScreenY(WY: Double): Integer;

    function HitTestAlca(SX, SY: Integer): TLinha;
    function HitTestPosicao(SX, SY: Integer; out LinhaOut: TLinha; out ChaveOut: string): TPosicaoNo;
    function HitTestConexao(SX, SY: Integer; out OrigemId, DestinoId: string): Boolean;
    function HitTestAlcaSeta(SX, SY: Integer; out IdxPontoControle, IdxSegMeio: Integer): Boolean;
    function BuscarRotaCache(const OrigemId, DestinoId: string): Integer;
    procedure GarantirRotasCache;
    procedure DesenharAlcasSetaSelecionada(ACanvas: TCanvas);
    procedure NavegarPeloMinimapa(SX, SY: Integer);
    procedure DesenharMinimapa(ACanvas: TCanvas);
    procedure DispararAlterado;
    procedure DispararEstruturaAlterada;
    procedure ConstruirMenusContexto;
    procedure AtualizarEstadoTimerAnimacao;
    procedure CancelarModoConexao;
    procedure TimerAnimacaoTick(Sender: TObject);
    procedure MnuNoEditarClick(Sender: TObject);
    procedure MnuNoDuplicarClick(Sender: TObject);
    procedure MnuNoLigarAClick(Sender: TObject);
    procedure MnuNoReunirSepararClick(Sender: TObject);
    procedure MnuNoExcluirClick(Sender: TObject);
    procedure MnuSetaEditarClick(Sender: TObject);
    procedure MnuSetaAutoClick(Sender: TObject);
    procedure MnuSetaModoClick(Sender: TObject);
    procedure MnuSetaFrenteClick(Sender: TObject);
    procedure MnuSetaTrasClick(Sender: TObject);
    procedure MnuSetaInverterClick(Sender: TObject);
    procedure MnuSetaRemoverClick(Sender: TObject);
    procedure MnuFundoNovaLinhaClick(Sender: TObject);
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

    procedure GarantirPosicoes;
    procedure InvalidarRotas;
    procedure AlternarModoSolto;
    procedure AlternarRoteamentoOrtogonal;
    procedure ReunirOuSoltarLinhaSelecionada;
    function LinhaSelecionadaEstaSolta: Boolean;
    procedure OrganizarLinhaReta;
    procedure OrganizarEmCamadas;
    procedure OrganizarAutomaticamente;
    procedure AjustarTela;
    procedure CentralizarEmLinha(Linha: TLinha);
    procedure ZoomIn;
    procedure ZoomOut;
    procedure ResetZoom;
    procedure Desfazer;
    procedure Refazer;
    procedure LimparUndoRedo;
    procedure LimparSelecaoEInteracao;
    function CapturarSnapshotEstado: string;
    procedure RegistrarUndoExterno(const SnapAnterior: string);
    procedure ObterCentroVisivelWorld(out WX, WY: Double);
    procedure IniciarModoLigarPara(Origem: TLinha);
    function ConectarLinhas(Origem, Destino: TLinha; RegistrarUndo: Boolean = True): Boolean;
    function RemoverConexaoSelecionada: Boolean;
    function InverterConexaoSelecionada: Boolean;
    function TrajetoAutomaticoSetaSelecionada: Boolean;
    function AlternarModoSetaSelecionada: Boolean;
    function DefinirZOrdemSetaSelecionada(const ZOrdem: string): Boolean;
    function DuplicarLinhaSelecionada: TLinha;

    property Caso: TCaso read FCaso write SetCaso;
    property TemaEscuro: Boolean read FTemaEscuro write SetTemaEscuro;
    property SnapGrade: Boolean read FSnapGrade write SetSnapGrade;
    property TamanhoGrade: Integer read FTamanhoGrade write FTamanhoGrade;
    property MostrarMinimapa: Boolean read FMostrarMinimapa write SetMostrarMinimapa;
    property ModoSolto: Boolean read FModoSolto write SetModoSolto;
    property RoteamentoOrtogonal: Boolean read FRoteamentoOrtogonal write SetRoteamentoOrtogonal;
    property ModoOrganizacao: TModoOrganizacaoGrafo read FModoOrganizacao write SetModoOrganizacao;
    property TamanhoFonteBase: Integer read FTamanhoFonteBase write SetTamanhoFonteBase;
    property Zoom: Double read FZoom;
    property TextoFiltro: string read FTextoFiltro write SetTextoFiltro;
    property FiltroComportamentoId: string read FFiltroComportamentoId write SetFiltroComportamentoId;
    property FiltroFase: string read FFiltroFase write SetFiltroFase;
    property LinhaSelecionada: TLinha read GetLinhaSelecionada write SetLinhaSelecionada;
    property PodeDesfazer: Boolean read GetPodeDesfazer;
    property PodeRefazer: Boolean read GetPodeRefazer;

    property OnSelecionarNo: TNoEvento read FOnSelecionarNo write FOnSelecionarNo;
    property OnEditarNo: TNoEvento read FOnEditarNo write FOnEditarNo;
    property OnDuplicarNo: TNoEvento read FOnDuplicarNo write FOnDuplicarNo;
    property OnCriarNo: TCriarNoEvento read FOnCriarNo write FOnCriarNo;
    property OnExcluirNo: TNoEvento read FOnExcluirNo write FOnExcluirNo;
    property OnAlterado: TNotifyEvent read FOnAlterado write FOnAlterado;
    property OnEstruturaAlterada: TNotifyEvent read FOnEstruturaAlterada write FOnEstruturaAlterada;
    property OnAvisoGrafo: TGrafoAvisoEvento read FOnAvisoGrafo write FOnAvisoGrafo;
    property OnEditarSeta: TEditarSetaEvento read FOnEditarSeta write FOnEditarSeta;
  end;

function LinhaEstaSoltaNoModo(Caso: TCaso; const LinhaId: string; ModoSolto: Boolean): Boolean;
function ObterPosicaoEntradaNoGrafo(Caso: TCaso; const LinhaId: string; ModoSolto: Boolean): TPosicaoNo;
function ObterPosicaoSaidaNoGrafo(Caso: TCaso; const LinhaId: string; ModoSolto: Boolean): TPosicaoNo;
procedure CalcularLimitesGrafo(Caso: TCaso; out MinX, MinY, MaxX, MaxY: Double; ModoSolto: Boolean = False);
procedure RenderizarGrafoEmCanvasComCache(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  PintarFundo: Boolean;
  LarguraPx, AlturaPx: Integer;
  const SelecionadaId: string;
  const ChaveSelecionada: string;
  const ConexaoSelOrig: string;
  const ConexaoSelDest: string;
  const TextoFiltro: string;
  const FiltroCompId: string;
  const FiltroFase: string;
  ModoSolto: Boolean;
  MostrarAlcas: Boolean;
  TamanhoFonteBase: Integer;
  const AlvoConexaoId: string;
  RoteamentoOrtogonal: Boolean;
  const NoHoverId: string;
  const CacheRotas: array of TRotaSetaCache;
  UsarCache: Boolean
);
procedure RenderizarGrafoEmCanvas(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  PintarFundo: Boolean;
  LarguraPx, AlturaPx: Integer;
  const SelecionadaId: string = '';
  const ChaveSelecionada: string = '';
  const ConexaoSelOrig: string = '';
  const ConexaoSelDest: string = '';
  const TextoFiltro: string = '';
  const FiltroCompId: string = '';
  const FiltroFase: string = '';
  ModoSolto: Boolean = False;
  MostrarAlcas: Boolean = False;
  TamanhoFonteBase: Integer = 10;
  const AlvoConexaoId: string = '';
  RoteamentoOrtogonal: Boolean = False;
  const NoHoverId: string = ''
);
procedure CalcularPontosRotaSeta(
  Caso: TCaso;
  Origem: TLinha;
  const DestinoId: string;
  ModoSolto: Boolean;
  PadraoOrtogonal: Boolean;
  out Pontos: TPontosWorld
);
function EhSetaRetroalimentacao(
  Caso: TCaso;
  Origem: TLinha;
  const DestinoId: string;
  ModoSolto: Boolean
): Boolean;
function CorBadgeFuncao(const Funcao: string; TemaEscuro: Boolean): TColor;

type
  TRotaOrganogramaCache = record
    ArestaId: string;
    OrigemId: string;
    DestinoId: string;
    TipoSeta: TTipoSetaOrganograma;
    Rotulo: string;
    Pontos: TPontosWorld;
    PontoMedio: TPontoLigacao;
  end;

  { TOrganogramaCanvas — canvas interativo do Organograma Funcional (OBM) }
  TOrganogramaCanvas = class(TCustomControl)
  private
    FCaso: TCaso;
    FTemaEscuro: Boolean;
    FMostrarGrade: Boolean;
    FSnapGrade: Boolean;
    FTamanhoGrade: Integer;
    FTamanhoFonteBase: Integer;
    FZoom: Double;
    FOffsetX: Double;
    FOffsetY: Double;

    FNoSelecionadoId: string;
    FArestaSelecionadaId: string;
    FNoHoverId: string;

    // Estado de arrasto e navegação
    FArrastandoNo: Boolean;
    FNoArrastadoId: string;
    FArrastoOffsetWorldX: Double;
    FArrastoOffsetWorldY: Double;
    FArrastoMoveu: Boolean;
    FEstadoAntesArrasto: string;

    FPanning: Boolean;
    FPanInicioX: Integer;
    FPanInicioY: Integer;
    FPanOffsetInicialX: Double;
    FPanOffsetInicialY: Double;

    // Conexão (arrasto de alça ou modo 2 cliques)
    FConectandoArrasto: Boolean;
    FModoConectar: Boolean;
    FConectandoOrigemId: string;
    FNoAlvoConexaoId: string;
    FMouseAtualX: Integer;
    FMouseAtualY: Integer;
    FPopupWorldX: Double;
    FPopupWorldY: Double;

    FRotasCache: array of TRotaOrganogramaCache;
    FRotasSujas: Boolean;

    // Menus de contexto
    FPopNo: TPopupMenu;
    FMnuNoEditar: TMenuItem;
    FMnuNoConectar: TMenuItem;
    FMnuNoExcluir: TMenuItem;

    FPopAresta: TPopupMenu;
    FMnuArestaEditar: TMenuItem;
    FMnuArestaInverter: TMenuItem;
    FMnuArestaExcluir: TMenuItem;

    FPopFundo: TPopupMenu;
    FMnuFundoNovoNo: TMenuItem;
    FMnuFundoOrganizar: TMenuItem;
    FMnuFundoAjustar: TMenuItem;

    // Eventos
    FOnCapturarSnapshot: TCapturarSnapshotEvento;
    FOnRegistrarUndo: TRegistrarUndoEvento;
    FOnAlterado: TNotifyEvent;
    FOnSelecaoAlterada: TNotifyEvent;
    FOnEditarNo: TNoOrganogramaEvento;
    FOnEditarAresta: TArestaOrganogramaEvento;
    FOnCriarNoEm: TCriarNoEvento;
    FOnConectarNos: TConectarNosOrganogramaEvento;
    FOnModoConectarAlterado: TNotifyEvent;

    procedure SetCaso(AValue: TCaso);
    procedure SetTemaEscuro(AValue: Boolean);
    procedure SetMostrarGrade(AValue: Boolean);
    procedure SetSnapGrade(AValue: Boolean);
    procedure SetTamanhoFonteBase(AValue: Integer);
    procedure SetModoConectar(AValue: Boolean);
    function GetNoSelecionado: TNoOrganograma;
    function GetArestaSelecionada: TArestaOrganograma;

    function ScreenToWorldX(SX: Integer): Double;
    function ScreenToWorldY(SY: Integer): Double;
    function WorldToScreenX(WX: Double): Integer;
    function WorldToScreenY(WY: Double): Integer;

    function CapturarSnap: string;
    procedure RegistrarUndo(const SnapAnt: string);
    procedure DispararAlterado;
    procedure DispararSelecaoAlterada;

    function HitTestAlcaNo(SX, SY: Integer): TNoOrganograma;
    function HitTestNo(SX, SY: Integer): TNoOrganograma;
    function HitTestAresta(SX, SY: Integer): TArestaOrganograma;
    procedure GarantirRotasCache;
    procedure ConstruirMenusContexto;

    procedure MnuNoEditarClick(Sender: TObject);
    procedure MnuNoConectarClick(Sender: TObject);
    procedure MnuNoExcluirClick(Sender: TObject);
    procedure MnuArestaEditarClick(Sender: TObject);
    procedure MnuArestaInverterClick(Sender: TObject);
    procedure MnuArestaExcluirClick(Sender: TObject);
    procedure MnuFundoNovoNoClick(Sender: TObject);
    procedure MnuFundoOrganizarClick(Sender: TObject);
    procedure MnuFundoAjustarClick(Sender: TObject);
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

    procedure InvalidarRotas;
    procedure OrganizarEmCamadas;
    procedure AjustarTela;
    procedure ZoomIn;
    procedure ZoomOut;
    procedure ResetZoom;
    procedure LimparSelecaoEInteracao;
    procedure ObterCentroVisivelWorld(out WX, WY: Double);
    procedure IniciarModoConectar(Origem: TNoOrganograma = nil);
    procedure CancelarModoConectar;
    function RemoverSelecao: Boolean;
    function InverterArestaSelecionada: Boolean;
    procedure SelecionarNoPorId(const AId: string);
    procedure SelecionarArestaPorId(const AId: string);

    property Caso: TCaso read FCaso write SetCaso;
    property TemaEscuro: Boolean read FTemaEscuro write SetTemaEscuro;
    property MostrarGrade: Boolean read FMostrarGrade write SetMostrarGrade;
    property SnapGrade: Boolean read FSnapGrade write SetSnapGrade;
    property TamanhoGrade: Integer read FTamanhoGrade write FTamanhoGrade;
    property TamanhoFonteBase: Integer read FTamanhoFonteBase write SetTamanhoFonteBase;
    property Zoom: Double read FZoom;
    property ModoConectar: Boolean read FModoConectar write SetModoConectar;
    property NoSelecionadoId: string read FNoSelecionadoId;
    property ArestaSelecionadaId: string read FArestaSelecionadaId;
    property NoSelecionado: TNoOrganograma read GetNoSelecionado;
    property ArestaSelecionada: TArestaOrganograma read GetArestaSelecionada;

    property OnCapturarSnapshot: TCapturarSnapshotEvento read FOnCapturarSnapshot write FOnCapturarSnapshot;
    property OnRegistrarUndo: TRegistrarUndoEvento read FOnRegistrarUndo write FOnRegistrarUndo;
    property OnAlterado: TNotifyEvent read FOnAlterado write FOnAlterado;
    property OnSelecaoAlterada: TNotifyEvent read FOnSelecaoAlterada write FOnSelecaoAlterada;
    property OnEditarNo: TNoOrganogramaEvento read FOnEditarNo write FOnEditarNo;
    property OnEditarAresta: TArestaOrganogramaEvento read FOnEditarAresta write FOnEditarAresta;
    property OnCriarNoEm: TCriarNoEvento read FOnCriarNoEm write FOnCriarNoEm;
    property OnConectarNos: TConectarNosOrganogramaEvento read FOnConectarNos write FOnConectarNos;
    property OnModoConectarAlterado: TNotifyEvent read FOnModoConectarAlterado write FOnModoConectarAlterado;
  end;

function CorTipoNoOrganograma(ATipo: TTipoNoOrganograma; TemaEscuro: Boolean): TColor;
function CorTipoSetaOrganograma(ATipo: TTipoSetaOrganograma; TemaEscuro: Boolean): TColor;
function CorSeloOrganograma(ASelo: TSeloOrganograma; TemaEscuro: Boolean): TColor;
function RotuloSeloOrganogramaCurto(ASelo: TSeloOrganograma): string;
function OrganizarOrganogramaEmCamadas(Caso: TCaso): Boolean;
procedure CalcularPontosRotaOrganograma(
  Caso: TCaso;
  Aresta: TArestaOrganograma;
  out Pontos: TPontosWorld
);
procedure RenderizarOrganogramaEmCanvas(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  MostrarGrade: Boolean;
  TamanhoGrade: Integer;
  LarguraPx, AlturaPx: Integer;
  const NoSelId, ArestaSelId, NoHoverId, NoAlvoConexaoId: string;
  TamanhoFonteBase: Integer;
  const CacheRotas: array of TRotaOrganogramaCache;
  UsarCache: Boolean
);

implementation

uses
  StrUtils;

const
  MAX_UNDO_ITEMS = 50;
  ALCA_RAIO_WORLD = 8.5;

function LinhaEstaSoltaNoModo(Caso: TCaso; const LinhaId: string; ModoSolto: Boolean): Boolean;
begin
  Result := ModoSolto and (Caso <> nil) and Caso.LinhaTemPosicoesSoltas(LinhaId);
end;

function ObterPosicaoEntradaNoGrafo(Caso: TCaso; const LinhaId: string; ModoSolto: Boolean): TPosicaoNo;
begin
  if LinhaEstaSoltaNoModo(Caso, LinhaId, ModoSolto) then
    Result := Caso.ObterOuCriarPosicaoBlocoSolto(LinhaId, 'A')
  else
    Result := Caso.ObterOuCriarPosicao(LinhaId);
end;

function ObterPosicaoSaidaNoGrafo(Caso: TCaso; const LinhaId: string; ModoSolto: Boolean): TPosicaoNo;
begin
  if LinhaEstaSoltaNoModo(Caso, LinhaId, ModoSolto) then
    Result := Caso.ObterOuCriarPosicaoBlocoSolto(LinhaId, 'C')
  else
    Result := Caso.ObterOuCriarPosicao(LinhaId);
end;

function CorBadgeFuncao(const Funcao: string; TemaEscuro: Boolean): TColor;
var
  F: string;
begin
  F := Trim(Funcao);
  if Pos('R⁺', F) > 0 then Result := $003C8E38       // Verde reforço positivo
  else if Pos('R⁻', F) > 0 then Result := $00D86F1D  // Azul reforço negativo
  else if Pos('P⁺', F) > 0 then Result := $003539C6  // Vermelho punição positiva
  else if Pos('P⁻', F) > 0 then Result := $002068D9  // Laranja punição negativa
  else if Pos('∅', F) > 0 then Result := $00757575   // Cinza extinção
  else if Pos('Auto', F) > 0 then Result := $009E4784 // Roxo automático/sensorial
  else if TemaEscuro then Result := $005A6270
  else Result := $008C96A5;
end;

function LinhaCombinaFiltros(
  Caso: TCaso;
  L: TLinha;
  const TextoFiltro, FiltroCompId, FiltroFase: string
): Boolean;
var
  F: string;
  Comp: TComportamento;
begin
  if (FiltroCompId <> '') and (L.ComportamentoId <> FiltroCompId) then
    Exit(False);

  if (Trim(FiltroFase) <> '') and (not SameText(Trim(L.Fase), Trim(FiltroFase))) then
    Exit(False);

  F := LowerCase(Trim(TextoFiltro));
  if F = '' then Exit(True);

  Result :=
    (Pos(F, LowerCase(L.Antecedente)) > 0) or
    (Pos(F, LowerCase(L.Resposta)) > 0) or
    (Pos(F, LowerCase(L.Consequencia)) > 0) or
    (Pos(F, LowerCase(L.Funcao)) > 0) or
    (Pos(F, LowerCase(L.Fase)) > 0) or
    (Pos(F, LowerCase(L.OperacaoMotivadora)) > 0) or
    (Pos(F, LowerCase(L.Observacoes)) > 0) or
    (Pos(F, '#' + IntToStr(L.NumeroCurto)) > 0);
  if (not Result) and (Caso <> nil) then
  begin
    Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
    if Comp <> nil then
      Result := Pos(F, LowerCase(Comp.Nome)) > 0;
  end;
end;

function MisturarCor(C1, C2: TColor; Fator: Double): TColor;
var
  RGB1, RGB2: LongInt;
  R, G, B: Byte;
begin
  RGB1 := ColorToRGB(C1);
  RGB2 := ColorToRGB(C2);
  R := Round(Red(RGB1) * (1 - Fator) + Red(RGB2) * Fator);
  G := Round(Green(RGB1) * (1 - Fator) + Green(RGB2) * Fator);
  B := Round(Blue(RGB1) * (1 - Fator) + Blue(RGB2) * Fator);
  Result := RGBToColor(R, G, B);
end;

function PontoBezier(T, P0, P1, P2, P3: Double): Double;
var
  MT: Double;
begin
  MT := 1.0 - T;
  Result := MT * MT * MT * P0 + 3.0 * MT * MT * T * P1 + 3.0 * MT * T * T * P2 + T * T * T * P3;
end;

procedure CalcularPontosCurva(
  const P1, P2: TPosicaoNo;
  out SX, SY, C1X, C1Y, C2X, C2Y, EX, EY: Double
);
var
  DX, DY, DistCtrl: Double;
begin
  if P2.X >= P1.X + P1.Largura * 0.35 then
  begin
    SX := P1.X + P1.Largura;
    SY := P1.Y + P1.Altura * 0.5;
    EX := P2.X;
    EY := P2.Y + P2.Altura * 0.5;
    DX := Abs(EX - SX);
    DistCtrl := Max(36.0, DX * 0.45);
    C1X := SX + DistCtrl;
    C1Y := SY;
    C2X := EX - DistCtrl;
    C2Y := EY;
  end
  else
  begin
    SX := P1.X + P1.Largura;
    SY := P1.Y + P1.Altura * 0.5;
    EX := P2.X;
    EY := P2.Y + P2.Altura * 0.5;
    DY := EY - SY;
    if Abs(DY) < 60 then DY := 90;
    C1X := SX + 85.0;
    C1Y := SY + Sign(DY) * 80.0;
    C2X := EX - 85.0;
    C2Y := EY - Sign(DY) * 80.0;
  end;
end;

procedure DesenharSetaBezier(
  ACanvas: TCanvas;
  SX, SY, C1X, C1Y, C2X, C2Y, EX, EY: Double;
  OffsetX, OffsetY, Zoom: Double;
  Cor: TColor;
  Espessura: Integer;
  EstiloTraco: TPenStyle = psSolid
);
const
  PASSOS = 24;
var
  Pts: array[0..PASSOS] of TPoint;
  I: Integer;
  T, WX, WY: Double;
  PrevX, PrevY, EndX, EndY, Ang, TamSeta: Double;
  SetaPts: array[0..2] of TPoint;
begin
  for I := 0 to PASSOS do
  begin
    T := I / PASSOS;
    WX := PontoBezier(T, SX, C1X, C2X, EX);
    WY := PontoBezier(T, SY, C1Y, C2Y, EY);
    Pts[I].X := Round(WX * Zoom + OffsetX);
    Pts[I].Y := Round(WY * Zoom + OffsetY);
  end;

  ACanvas.Pen.Color := Cor;
  ACanvas.Pen.Width := Max(1, Espessura);
  ACanvas.Pen.Style := EstiloTraco;
  ACanvas.Polyline(Pts);
  ACanvas.Pen.Style := psSolid;

  PrevX := Pts[PASSOS - 1].X;
  PrevY := Pts[PASSOS - 1].Y;
  EndX := Pts[PASSOS].X;
  EndY := Pts[PASSOS].Y;
  Ang := ArcTan2(EndY - PrevY, EndX - PrevX);
  TamSeta := Max(6.5, 10.5 * Zoom);

  SetaPts[0] := Point(Round(EndX), Round(EndY));
  SetaPts[1] := Point(
    Round(EndX - TamSeta * Cos(Ang - 0.42)),
    Round(EndY - TamSeta * Sin(Ang - 0.42))
  );
  SetaPts[2] := Point(
    Round(EndX - TamSeta * Cos(Ang + 0.42)),
    Round(EndY - TamSeta * Sin(Ang + 0.42))
  );

  ACanvas.Brush.Color := Cor;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Polygon(SetaPts);
end;

procedure PontoBordaMaisProximo(Pos: TPosicaoNo; AlvoX, AlvoY: Double; out BX, BY: Double);
var
  CX, CY, DX, DY: Double;
begin
  if Pos = nil then
  begin
    BX := AlvoX;
    BY := AlvoY;
    Exit;
  end;
  CX := Pos.X + Pos.Largura * 0.5;
  CY := Pos.Y + Pos.Altura * 0.5;
  DX := AlvoX - CX;
  DY := AlvoY - CY;
  if Abs(DX) * Pos.Altura >= Abs(DY) * Pos.Largura then
  begin
    if DX >= 0 then
      BX := Pos.X + Pos.Largura
    else
      BX := Pos.X;
    BY := CY;
  end
  else
  begin
    BX := CX;
    if DY >= 0 then
      BY := Pos.Y + Pos.Altura
    else
      BY := Pos.Y;
  end;
end;

function SegmentoInterceptaAABB(X1, Y1, X2, Y2, RX1, RY1, RX2, RY2: Double): Boolean;
var
  T0, T1, DX, DY, P, Q, R: Double;
  K: Integer;
begin
  if (Max(X1, X2) < RX1) or (Min(X1, X2) > RX2) or
     (Max(Y1, Y2) < RY1) or (Min(Y1, Y2) > RY2) then
    Exit(False);

  T0 := 0.0;
  T1 := 1.0;
  DX := X2 - X1;
  DY := Y2 - Y1;
  for K := 0 to 3 do
  begin
    case K of
      0: begin P := -DX; Q := X1 - RX1; end;
      1: begin P := DX;  Q := RX2 - X1; end;
      2: begin P := -DY; Q := Y1 - RY1; end;
      else begin P := DY; Q := RY2 - Y1; end;
    end;
    if Abs(P) < 1e-6 then
    begin
      if Q < 0 then Exit(False);
    end
    else
    begin
      R := Q / P;
      if P < 0 then
      begin
        if R > T1 then Exit(False);
        if R > T0 then T0 := R;
      end
      else
      begin
        if R < T0 then Exit(False);
        if R < T1 then T1 := R;
      end;
    end;
  end;
  Result := T0 <= T1;
end;

function AmostraCatmullRom(const Ctrl: array of TPontoLigacao; Subdiv: Integer): TPontosWorld;
var
  N, I, S, OutIdx: Integer;
  P0, P1, P2, P3: TPontoLigacao;
  T, T2, T3: Double;
begin
  N := Length(Ctrl);
  if N <= 2 then
  begin
    SetLength(Result, N);
    for I := 0 to N - 1 do Result[I] := Ctrl[I];
    Exit;
  end;

  SetLength(Result, (N - 1) * Subdiv + 1);
  OutIdx := 0;
  for I := 0 to N - 2 do
  begin
    if I = 0 then P0 := Ctrl[0] else P0 := Ctrl[I - 1];
    P1 := Ctrl[I];
    P2 := Ctrl[I + 1];
    if I + 2 >= N then P3 := Ctrl[N - 1] else P3 := Ctrl[I + 2];

    for S := 0 to Subdiv - 1 do
    begin
      T := S / Subdiv;
      T2 := T * T;
      T3 := T2 * T;
      Result[OutIdx].X := 0.5 * (
        (2.0 * P1.X) +
        (-P0.X + P2.X) * T +
        (2.0 * P0.X - 5.0 * P1.X + 4.0 * P2.X - P3.X) * T2 +
        (-P0.X + 3.0 * P1.X - 3.0 * P2.X + P3.X) * T3
      );
      Result[OutIdx].Y := 0.5 * (
        (2.0 * P1.Y) +
        (-P0.Y + P2.Y) * T +
        (2.0 * P0.Y - 5.0 * P1.Y + 4.0 * P2.Y - P3.Y) * T2 +
        (-P0.Y + 3.0 * P1.Y - 3.0 * P2.Y + P3.Y) * T3
      );
      Inc(OutIdx);
    end;
  end;
  Result[OutIdx] := Ctrl[N - 1];
end;

function ConstruirOrtogonalPorWaypoints(const Waypoints: array of TPontoLigacao): TPontosWorld;
var
  Buf: array of TPontoLigacao;
  Count, I: Integer;

  procedure AddPt(AX, AY: Double);
  begin
    if (Count > 0) and (Abs(Buf[Count - 1].X - AX) < 0.5) and (Abs(Buf[Count - 1].Y - AY) < 0.5) then
      Exit;
    if Count >= Length(Buf) then
      SetLength(Buf, Max(8, Length(Buf) * 2));
    Buf[Count].X := AX;
    Buf[Count].Y := AY;
    Inc(Count);
  end;

var
  P1, P2: TPontoLigacao;
  MidX: Double;
begin
  Buf := nil;
  Count := 0;
  if Length(Waypoints) = 0 then
  begin
    SetLength(Result, 0);
    Exit;
  end;
  AddPt(Waypoints[0].X, Waypoints[0].Y);
  for I := 0 to Length(Waypoints) - 2 do
  begin
    P1 := Waypoints[I];
    P2 := Waypoints[I + 1];
    if (Abs(P1.X - P2.X) > 1.0) and (Abs(P1.Y - P2.Y) > 1.0) then
    begin
      if (I = 0) and (Length(Waypoints) = 2) then
      begin
        MidX := (P1.X + P2.X) * 0.5;
        AddPt(MidX, P1.Y);
        AddPt(MidX, P2.Y);
      end
      else if (I mod 2) = 0 then
        AddPt(P2.X, P1.Y)
      else
        AddPt(P1.X, P2.Y);
    end;
    AddPt(P2.X, P2.Y);
  end;
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    Result[I] := Buf[I];
end;

function EhSetaRetroalimentacao(
  Caso: TCaso;
  Origem: TLinha;
  const DestinoId: string;
  ModoSolto: Boolean
): Boolean;
var
  P1, P2: TPosicaoNo;
  CX1, CX2, CY1, CY2: Double;
begin
  Result := False;
  if (Caso = nil) or (Origem = nil) or (DestinoId = '') then Exit;

  P1 := ObterPosicaoSaidaNoGrafo(Caso, Origem.Id, ModoSolto);
  P2 := ObterPosicaoEntradaNoGrafo(Caso, DestinoId, ModoSolto);
  if (P1 = nil) or (P2 = nil) then Exit;

  CX1 := P1.X + P1.Largura * 0.5;
  CX2 := P2.X + P2.Largura * 0.5;
  CY1 := P1.Y + P1.Altura * 0.5;
  CY2 := P2.Y + P2.Altura * 0.5;

  // Destino à esquerda da origem (retorno visual C -> A)
  if CX2 < P1.X + P1.Largura * 0.25 then
    Exit(True);

  // Destino na mesma coluna aproximada, retornando para cima
  if (Abs(CX2 - CX1) <= Max(P1.Largura, P2.Largura) * 0.45) and (CY2 < CY1 - 12.0) then
    Exit(True);
end;

function SuavizarPolilinhaOrtogonal(
  const Pts: array of TPontoLigacao;
  RaioMax: Double;
  PassosCanto: Integer = 5
): TPontosWorld;
var
  Clean, Buf: array of TPontoLigacao;
  CleanCount, OutCount, I, S: Integer;
  PPrev, PCur, PNext, A, B: TPontoLigacao;
  V1X, V1Y, V2X, V2Y, L1, L2, R, T, MT: Double;

  procedure AddOut(AX, AY: Double);
  begin
    if (OutCount > 0) and
       (Abs(Buf[OutCount - 1].X - AX) < 0.35) and
       (Abs(Buf[OutCount - 1].Y - AY) < 0.35) then
      Exit;
    if OutCount >= Length(Buf) then
      SetLength(Buf, Max(16, Length(Buf) * 2));
    Buf[OutCount].X := AX;
    Buf[OutCount].Y := AY;
    Inc(OutCount);
  end;

begin
  Result := nil;
  Clean := nil;
  Buf := nil;
  if Length(Pts) <= 2 then
  begin
    SetLength(Result, Length(Pts));
    for I := 0 to High(Pts) do
      Result[I] := Pts[I];
    Exit;
  end;

  // Remove pontos duplicados e vértices colineares redundantes
  SetLength(Clean, Length(Pts));
  CleanCount := 0;
  for I := 0 to High(Pts) do
  begin
    if (CleanCount > 0) and
       (Abs(Clean[CleanCount - 1].X - Pts[I].X) < 0.5) and
       (Abs(Clean[CleanCount - 1].Y - Pts[I].Y) < 0.5) then
      Continue;
    if CleanCount >= 2 then
    begin
      PPrev := Clean[CleanCount - 2];
      PCur := Clean[CleanCount - 1];
      if ((Abs(PPrev.X - PCur.X) < 0.5) and (Abs(PCur.X - Pts[I].X) < 0.5)) or
         ((Abs(PPrev.Y - PCur.Y) < 0.5) and (Abs(PCur.Y - Pts[I].Y) < 0.5)) then
      begin
        Clean[CleanCount - 1] := Pts[I];
        Continue;
      end;
    end;
    Clean[CleanCount] := Pts[I];
    Inc(CleanCount);
  end;
  SetLength(Clean, CleanCount);

  if (CleanCount <= 2) or (RaioMax <= 1.0) or (PassosCanto < 2) then
  begin
    Result := Clean;
    Exit;
  end;

  OutCount := 0;
  AddOut(Clean[0].X, Clean[0].Y);

  for I := 1 to CleanCount - 2 do
  begin
    PPrev := Clean[I - 1];
    PCur := Clean[I];
    PNext := Clean[I + 1];

    V1X := PPrev.X - PCur.X;
    V1Y := PPrev.Y - PCur.Y;
    V2X := PNext.X - PCur.X;
    V2Y := PNext.Y - PCur.Y;
    L1 := Sqrt(V1X * V1X + V1Y * V1Y);
    L2 := Sqrt(V2X * V2X + V2Y * V2Y);
    R := Min(RaioMax, Min(L1, L2) * 0.45);

    if (L1 < 1e-3) or (L2 < 1e-3) or (R < 2.0) then
    begin
      AddOut(PCur.X, PCur.Y);
      Continue;
    end;

    A.X := PCur.X + (V1X / L1) * R;
    A.Y := PCur.Y + (V1Y / L1) * R;
    B.X := PCur.X + (V2X / L2) * R;
    B.Y := PCur.Y + (V2Y / L2) * R;

    for S := 0 to PassosCanto do
    begin
      T := S / PassosCanto;
      MT := 1.0 - T;
      AddOut(
        MT * MT * A.X + 2.0 * MT * T * PCur.X + T * T * B.X,
        MT * MT * A.Y + 2.0 * MT * T * PCur.Y + T * T * B.Y
      );
    end;
  end;

  AddOut(Clean[CleanCount - 1].X, Clean[CleanCount - 1].Y);
  SetLength(Result, OutCount);
  for I := 0 to OutCount - 1 do
    Result[I] := Buf[I];
end;

procedure CalcularPontosRotaSeta(
  Caso: TCaso;
  Origem: TLinha;
  const DestinoId: string;
  ModoSolto: Boolean;
  PadraoOrtogonal: Boolean;
  out Pontos: TPontosWorld
);
const
  MARGEM_OBS = 14.0;
  PASSOS_BEZIER = 24;
type
  TRectWorld = record
    X1, Y1, X2, Y2: Double;
  end;
  TIntervaloY = record
    Y1, Y2: Double;
  end;
var
  P1, P2, PPos: TPosicaoNo;
  DestLinha: TLinha;
  LV: TLigacaoVisual;
  Modo: string;
  EhOrtogonal, EhRetro, Encontrou: Boolean;
  Obs: array of TRectWorld;
  ObsCount, I, J, K, CandCount, IntCount, DestNum: Integer;
  RectP1, RectP2: TRectWorld;
  LItem: TLinha;
  SX, SY, EX, EY, CX1, CX2, C1X, C1Y, C2X, C2Y: Double;
  Ctrl, Way, CandPts, MelhorWay: TPontosWorld;
  CanaisY: array of Double;
  CustosY: array of Double;
  Intervalos: array of TIntervaloY;
  T, MidX, MidY, ExitX, EntryX, LaneOff: Double;
  FaixaX1, FaixaX2, MinYFaixa, MaxYFaixa, GlobalMinY, GlobalMaxY: Double;
  ObsProxDir, ObsProxEsq, OutY, InY, TmpY, TmpC, CurY2: Double;
  TmpInt: TIntervaloY;

  procedure AddObs(APos: TPosicaoNo);
  begin
    if APos = nil then Exit;
    if (APos = P1) or (APos = P2) then Exit;
    if (APos.LinhaId = P1.LinhaId) or (APos.LinhaId = P2.LinhaId) then Exit;
    if ObsCount >= Length(Obs) then
      SetLength(Obs, Max(16, Length(Obs) * 2));
    Obs[ObsCount].X1 := APos.X - MARGEM_OBS;
    Obs[ObsCount].Y1 := APos.Y - MARGEM_OBS;
    Obs[ObsCount].X2 := APos.X + APos.Largura + MARGEM_OBS;
    Obs[ObsCount].Y2 := APos.Y + APos.Altura + MARGEM_OBS;
    Inc(ObsCount);
  end;

  function CaminhoColide(const Pts: array of TPontoLigacao; ChecarExtremos: Boolean = True): Boolean;
  var
    A, B, UltimoSeg: Integer;
  begin
    Result := False;
    UltimoSeg := Length(Pts) - 2;
    if UltimoSeg < 0 then Exit;
    for A := 0 to UltimoSeg do
    begin
      for B := 0 to ObsCount - 1 do
        if SegmentoInterceptaAABB(Pts[A].X, Pts[A].Y, Pts[A + 1].X, Pts[A + 1].Y,
             Obs[B].X1, Obs[B].Y1, Obs[B].X2, Obs[B].Y2) then
          Exit(True);

      if ChecarExtremos then
      begin
        if (A >= 1) and
           SegmentoInterceptaAABB(Pts[A].X, Pts[A].Y, Pts[A + 1].X, Pts[A + 1].Y,
             RectP1.X1, RectP1.Y1, RectP1.X2, RectP1.Y2) then
          Exit(True);
        if (A <= UltimoSeg - 1) and
           SegmentoInterceptaAABB(Pts[A].X, Pts[A].Y, Pts[A + 1].X, Pts[A + 1].Y,
             RectP2.X1, RectP2.Y1, RectP2.X2, RectP2.Y2) then
          Exit(True);
      end;
    end;
  end;

  procedure AddCanal(AY, CustoExtra: Double);
  var
    M: Integer;
  begin
    for M := 0 to CandCount - 1 do
      if Abs(CanaisY[M] - AY) < 6.0 then Exit;
    if CandCount >= Length(CanaisY) then
    begin
      SetLength(CanaisY, Max(16, Length(CanaisY) * 2));
      SetLength(CustosY, Length(CanaisY));
    end;
    CanaisY[CandCount] := AY;
    CustosY[CandCount] := Abs(AY - SY) + Abs(AY - EY) + CustoExtra;
    Inc(CandCount);
  end;

  function TestarCanal(BypassY: Double; out RotaValida: TPontosWorld): Boolean;
  var
    Forma: Integer;
    WLocal: TPontosWorld;
  begin
    Result := False;
    SetLength(RotaValida, 0);

    if BypassY < SY then OutY := P1.Y else OutY := P1.Y + P1.Altura;
    if BypassY < EY then InY := P2.Y else InY := P2.Y + P2.Altura;

    for Forma := 0 to 3 do
    begin
      case Forma of
        0:
          begin
            // Saída pela direita de P1 e entrada pela esquerda de P2 (padrão clássico)
            SetLength(WLocal, 6);
            WLocal[0].X := SX;     WLocal[0].Y := SY;
            WLocal[1].X := ExitX;  WLocal[1].Y := SY;
            WLocal[2].X := ExitX;  WLocal[2].Y := BypassY;
            WLocal[3].X := EntryX; WLocal[3].Y := BypassY;
            WLocal[4].X := EntryX; WLocal[4].Y := EY;
            WLocal[5].X := EX;     WLocal[5].Y := EY;
          end;
        1:
          begin
            // Saída pelo topo/base de P1 e entrada pelo topo/base de P2 (quando corredores laterais estão bloqueados)
            SetLength(WLocal, 4);
            WLocal[0].X := CX1; WLocal[0].Y := OutY;
            WLocal[1].X := CX1; WLocal[1].Y := BypassY;
            WLocal[2].X := CX2; WLocal[2].Y := BypassY;
            WLocal[3].X := CX2; WLocal[3].Y := InY;
          end;
        2:
          begin
            // Híbrida: saída direita de P1, entrada pelo topo/base de P2
            SetLength(WLocal, 5);
            WLocal[0].X := SX;    WLocal[0].Y := SY;
            WLocal[1].X := ExitX; WLocal[1].Y := SY;
            WLocal[2].X := ExitX; WLocal[2].Y := BypassY;
            WLocal[3].X := CX2;   WLocal[3].Y := BypassY;
            WLocal[4].X := CX2;   WLocal[4].Y := InY;
          end;
        else
          begin
            // Híbrida: saída pelo topo/base de P1, entrada pela esquerda de P2
            SetLength(WLocal, 5);
            WLocal[0].X := CX1;    WLocal[0].Y := OutY;
            WLocal[1].X := CX1;    WLocal[1].Y := BypassY;
            WLocal[2].X := EntryX; WLocal[2].Y := BypassY;
            WLocal[3].X := EntryX; WLocal[3].Y := EY;
            WLocal[4].X := EX;     WLocal[4].Y := EY;
          end;
      end;

      if not CaminhoColide(WLocal, True) then
      begin
        RotaValida := WLocal;
        Exit(True);
      end;
    end;
  end;

  function FinalizarRotaCurvaOuOrtogonal(const WayBase: TPontosWorld): TPontosWorld;
  var
    TentRaio: Double;
    Suave: TPontosWorld;
  begin
    if EhOrtogonal then
      Exit(WayBase);

    if EhRetro then
      TentRaio := 30.0
    else
      TentRaio := 22.0;

    while TentRaio >= 6.0 do
    begin
      Suave := SuavizarPolilinhaOrtogonal(WayBase, TentRaio, 5);
      if not CaminhoColide(Suave, True) then
        Exit(Suave);
      TentRaio := TentRaio * 0.5;
    end;
    Result := WayBase;
  end;

begin
  SetLength(Pontos, 0);
  if (Caso = nil) or (Origem = nil) then Exit;

  P1 := ObterPosicaoSaidaNoGrafo(Caso, Origem.Id, ModoSolto);
  P2 := ObterPosicaoEntradaNoGrafo(Caso, DestinoId, ModoSolto);
  if (P1 = nil) or (P2 = nil) then Exit;

  LV := Origem.BuscarLigacaoVisual(DestinoId);
  if LV <> nil then
    Modo := LowerCase(Trim(LV.Modo))
  else
    Modo := '';

  if Modo = 'ortogonal' then
    EhOrtogonal := True
  else if Modo = 'curva' then
    EhOrtogonal := False
  else
    EhOrtogonal := PadraoOrtogonal;

  // 1) Pontos de dobra manuais definidos pelo usuário
  if (LV <> nil) and (Length(LV.Pontos) > 0) then
  begin
    PontoBordaMaisProximo(P1, LV.Pontos[0].X, LV.Pontos[0].Y, SX, SY);
    PontoBordaMaisProximo(P2, LV.Pontos[High(LV.Pontos)].X, LV.Pontos[High(LV.Pontos)].Y, EX, EY);
    SetLength(Ctrl, Length(LV.Pontos) + 2);
    Ctrl[0].X := SX;
    Ctrl[0].Y := SY;
    for I := 0 to High(LV.Pontos) do
      Ctrl[I + 1] := LV.Pontos[I];
    Ctrl[High(Ctrl)].X := EX;
    Ctrl[High(Ctrl)].Y := EY;

    if EhOrtogonal then
      Pontos := ConstruirOrtogonalPorWaypoints(Ctrl)
    else
      Pontos := AmostraCatmullRom(Ctrl, 10);
    Exit;
  end;

  // 2) Roteamento automático com detecção de colisão real e canais livres
  SX := P1.X + P1.Largura;
  SY := P1.Y + P1.Altura * 0.5;
  EX := P2.X;
  EY := P2.Y + P2.Altura * 0.5;
  CX1 := P1.X + P1.Largura * 0.5;
  CX2 := P2.X + P2.Largura * 0.5;

  RectP1.X1 := P1.X + 2.0;
  RectP1.Y1 := P1.Y + 2.0;
  RectP1.X2 := P1.X + P1.Largura - 2.0;
  RectP1.Y2 := P1.Y + P1.Altura - 2.0;

  RectP2.X1 := P2.X + 2.0;
  RectP2.Y1 := P2.Y + 2.0;
  RectP2.X2 := P2.X + P2.Largura - 2.0;
  RectP2.Y2 := P2.Y + P2.Altura - 2.0;

  EhRetro := EhSetaRetroalimentacao(Caso, Origem, DestinoId, ModoSolto);

  Obs := nil;
  ObsCount := 0;
  for I := 0 to Caso.Linhas.Count - 1 do
  begin
    LItem := Caso.Linhas[I];
    if LinhaEstaSoltaNoModo(Caso, LItem.Id, ModoSolto) then
    begin
      AddObs(Caso.ObterOuCriarPosicaoBlocoSolto(LItem.Id, 'A'));
      AddObs(Caso.ObterOuCriarPosicaoBlocoSolto(LItem.Id, 'R'));
      AddObs(Caso.ObterOuCriarPosicaoBlocoSolto(LItem.Id, 'C'));
    end
    else
    begin
      PPos := Caso.ObterOuCriarPosicao(LItem.Id);
      AddObs(PPos);
    end;
  end;

  // 2a) Caminho direto para arestas progressivas (esquerda -> direita) sem colisão
  if (not EhRetro) and (EX > SX + 16.0) then
  begin
    if not EhOrtogonal then
    begin
      CalcularPontosCurva(P1, P2, SX, SY, C1X, C1Y, C2X, C2Y, EX, EY);
      SetLength(CandPts, PASSOS_BEZIER + 1);
      for I := 0 to PASSOS_BEZIER do
      begin
        T := I / PASSOS_BEZIER;
        CandPts[I].X := PontoBezier(T, SX, C1X, C2X, EX);
        CandPts[I].Y := PontoBezier(T, SY, C1Y, C2Y, EY);
      end;
      if not CaminhoColide(CandPts, True) then
      begin
        Pontos := CandPts;
        Exit;
      end;
    end
    else
    begin
      // Tenta corredor vertical central e deslocados (1/3 e 2/3) antes de desviar por cima/baixo
      for K := 0 to 2 do
      begin
        case K of
          0: MidX := (SX + EX) * 0.5;
          1: MidX := SX + (EX - SX) * 0.30;
          else MidX := SX + (EX - SX) * 0.70;
        end;
        SetLength(Way, 4);
        Way[0].X := SX;   Way[0].Y := SY;
        Way[1].X := MidX; Way[1].Y := SY;
        Way[2].X := MidX; Way[2].Y := EY;
        Way[3].X := EX;   Way[3].Y := EY;
        if not CaminhoColide(Way, True) then
        begin
          Pontos := Way;
          Exit;
        end;
      end;
    end;
  end;

  // 2b) Desvio por canais livres (corredores entre camadas ou canais externos superior/inferior)
  DestLinha := Caso.BuscarLinhaPorId(DestinoId);
  if DestLinha <> nil then
    DestNum := DestLinha.NumeroCurto
  else
    DestNum := 0;
  LaneOff := (((Origem.NumeroCurto * 3 + DestNum * 5) and 3)) * 10.0;

  // Calcula folga lateral segura à direita de P1 (ExitX) e à esquerda de P2 (EntryX)
  ObsProxDir := 1e9;
  ObsProxEsq := -1e9;
  for I := 0 to ObsCount - 1 do
  begin
    if (Obs[I].Y1 <= SY) and (Obs[I].Y2 >= SY) and (Obs[I].X1 >= SX - 2.0) then
      if Obs[I].X1 < ObsProxDir then
        ObsProxDir := Obs[I].X1;
    if (Obs[I].Y1 <= EY) and (Obs[I].Y2 >= EY) and (Obs[I].X2 <= EX + 2.0) then
      if Obs[I].X2 > ObsProxEsq then
        ObsProxEsq := Obs[I].X2;
  end;

  if EhRetro then
  begin
    ExitX := SX + 26.0 + LaneOff * 0.4;
    EntryX := EX - 26.0 - LaneOff * 0.4;
  end
  else
  begin
    ExitX := SX + 24.0;
    EntryX := EX - 24.0;
  end;

  if (ObsProxDir < 1e8) and (ExitX > ObsProxDir - 2.0) then
    ExitX := Max(SX + 8.0, (SX + (ObsProxDir + MARGEM_OBS)) * 0.5);
  if (ObsProxEsq > -1e8) and (EntryX < ObsProxEsq + 2.0) then
    EntryX := Min(EX - 8.0, (EX + (ObsProxEsq - MARGEM_OBS)) * 0.5);

  FaixaX1 := Min(Min(SX, EX), Min(ExitX, EntryX)) - 16.0;
  FaixaX2 := Max(Max(SX, EX), Max(ExitX, EntryX)) + 16.0;

  MinYFaixa := Min(P1.Y, P2.Y) - MARGEM_OBS;
  MaxYFaixa := Max(P1.Y + P1.Altura, P2.Y + P2.Altura) + MARGEM_OBS;
  GlobalMinY := MinYFaixa;
  GlobalMaxY := MaxYFaixa;

  Intervalos := nil;
  IntCount := 0;
  for I := 0 to ObsCount - 1 do
  begin
    if Obs[I].Y1 < GlobalMinY then GlobalMinY := Obs[I].Y1;
    if Obs[I].Y2 > GlobalMaxY then GlobalMaxY := Obs[I].Y2;
    if (Obs[I].X2 >= FaixaX1) and (Obs[I].X1 <= FaixaX2) then
    begin
      if Obs[I].Y1 < MinYFaixa then MinYFaixa := Obs[I].Y1;
      if Obs[I].Y2 > MaxYFaixa then MaxYFaixa := Obs[I].Y2;
      if IntCount >= Length(Intervalos) then
        SetLength(Intervalos, Max(16, Length(Intervalos) * 2));
      Intervalos[IntCount].Y1 := Obs[I].Y1;
      Intervalos[IntCount].Y2 := Obs[I].Y2;
      Inc(IntCount);
    end;
  end;

  // Ordena intervalos Y dos obstáculos na faixa X para descobrir corredores livres entre camadas
  for I := 0 to IntCount - 2 do
    for J := I + 1 to IntCount - 1 do
      if Intervalos[J].Y1 < Intervalos[I].Y1 then
      begin
        TmpInt := Intervalos[I];
        Intervalos[I] := Intervalos[J];
        Intervalos[J] := TmpInt;
      end;

  CanaisY := nil;
  CustosY := nil;
  CandCount := 0;
  MidY := (SY + EY) * 0.5;

  if EhRetro then
  begin
    // Retroalimentação: prioriza arco/canal externo (preferência sutil pelo topo)
    AddCanal(MinYFaixa - 22.0 - LaneOff, -24.0);
    AddCanal(MaxYFaixa + 22.0 + LaneOff, 0.0);
    AddCanal(GlobalMinY - 26.0 - LaneOff, -16.0);
    AddCanal(GlobalMaxY + 26.0 + LaneOff, 8.0);
  end
  else
  begin
    AddCanal(MinYFaixa - 18.0 - LaneOff, 0.0);
    AddCanal(MaxYFaixa + 18.0 + LaneOff, 0.0);
    AddCanal(GlobalMinY - 24.0 - LaneOff, 12.0);
    AddCanal(GlobalMaxY + 24.0 + LaneOff, 12.0);
  end;

  // Corredores livres entre camadas/fileiras de cartões
  if IntCount >= 2 then
  begin
    CurY2 := Intervalos[0].Y2;
    for I := 1 to IntCount - 1 do
    begin
      if Intervalos[I].Y1 - CurY2 >= 6.0 then
      begin
        if EhRetro then
          AddCanal((CurY2 + Intervalos[I].Y1) * 0.5, 48.0)
        else
          AddCanal((CurY2 + Intervalos[I].Y1) * 0.5, -10.0);
      end;
      if Intervalos[I].Y2 > CurY2 then
        CurY2 := Intervalos[I].Y2;
    end;
  end;

  // Ordena canais candidatos do menor custo para o maior
  for I := 0 to CandCount - 2 do
    for J := I + 1 to CandCount - 1 do
      if CustosY[J] < CustosY[I] then
      begin
        TmpY := CanaisY[I]; CanaisY[I] := CanaisY[J]; CanaisY[J] := TmpY;
        TmpC := CustosY[I]; CustosY[I] := CustosY[J]; CustosY[J] := TmpC;
      end;

  Encontrou := False;
  SetLength(MelhorWay, 0);
  for I := 0 to CandCount - 1 do
  begin
    if TestarCanal(CanaisY[I], MelhorWay) then
    begin
      Encontrou := True;
      Break;
    end;
  end;

  // Fallback garantido: expande além dos limites globais do grafo até achar canal 100% livre
  if not Encontrou then
  begin
    for K := 0 to 6 do
    begin
      if Abs(GlobalMinY - MidY) <= Abs(GlobalMaxY - MidY) + 40.0 then
      begin
        if TestarCanal(GlobalMinY - 26.0 - LaneOff - K * 28.0, MelhorWay) then
        begin
          Encontrou := True;
          Break;
        end;
        if TestarCanal(GlobalMaxY + 26.0 + LaneOff + K * 28.0, MelhorWay) then
        begin
          Encontrou := True;
          Break;
        end;
      end
      else
      begin
        if TestarCanal(GlobalMaxY + 26.0 + LaneOff + K * 28.0, MelhorWay) then
        begin
          Encontrou := True;
          Break;
        end;
        if TestarCanal(GlobalMinY - 26.0 - LaneOff - K * 28.0, MelhorWay) then
        begin
          Encontrou := True;
          Break;
        end;
      end;
    end;
  end;

  if not Encontrou then
  begin
    // Último recurso absoluto: canal externo superior acima de tudo
    SetLength(MelhorWay, 4);
    MelhorWay[0].X := CX1; MelhorWay[0].Y := P1.Y;
    MelhorWay[1].X := CX1; MelhorWay[1].Y := GlobalMinY - 36.0 - LaneOff;
    MelhorWay[2].X := CX2; MelhorWay[2].Y := GlobalMinY - 36.0 - LaneOff;
    MelhorWay[3].X := CX2; MelhorWay[3].Y := P2.Y;
  end;

  Pontos := FinalizarRotaCurvaOuOrtogonal(MelhorWay);
end;

function PontoMedioPolilinha(const Pts: TPontosWorld): TPontoLigacao;
var
  Total, Acum, SegLen, F: Double;
  I: Integer;
begin
  Result.X := 0;
  Result.Y := 0;
  if Length(Pts) = 0 then Exit;
  if Length(Pts) = 1 then Exit(Pts[0]);

  Total := 0.0;
  for I := 0 to Length(Pts) - 2 do
    Total := Total + Sqrt(Sqr(Pts[I + 1].X - Pts[I].X) + Sqr(Pts[I + 1].Y - Pts[I].Y));
  if Total < 1e-3 then Exit(Pts[0]);

  Acum := 0.0;
  for I := 0 to Length(Pts) - 2 do
  begin
    SegLen := Sqrt(Sqr(Pts[I + 1].X - Pts[I].X) + Sqr(Pts[I + 1].Y - Pts[I].Y));
    if Acum + SegLen >= Total * 0.5 then
    begin
      if SegLen > 1e-3 then
        F := (Total * 0.5 - Acum) / SegLen
      else
        F := 0.5;
      Result.X := Pts[I].X + (Pts[I + 1].X - Pts[I].X) * F;
      Result.Y := Pts[I].Y + (Pts[I + 1].Y - Pts[I].Y) * F;
      Exit;
    end;
    Acum := Acum + SegLen;
  end;
  Result := Pts[High(Pts)];
end;

procedure DesenharSetaPolilinha(
  ACanvas: TCanvas;
  const PtsWorld: TPontosWorld;
  OffsetX, OffsetY, Zoom: Double;
  Cor: TColor;
  Espessura: Integer;
  const Rotulo: string;
  TemaEscuro: Boolean;
  EstiloTraco: TPenStyle = psSolid
);
var
  PtsScreen: array of TPoint;
  I, N, PrevIdx, LabelW, LabelH, LX, LY: Integer;
  PrevX, PrevY, EndX, EndY, Ang, TamSeta: Double;
  DashLen, GapLen, Restante, SegLen, PosSeg, Passo, UX, UY, X0, Y0, X1, Y1: Double;
  EmTraco: Boolean;
  SetaPts: array[0..2] of TPoint;
  PM: TPontoLigacao;
  RLabel: TRect;
begin
  N := Length(PtsWorld);
  if N < 2 then Exit;

  SetLength(PtsScreen, N);
  for I := 0 to N - 1 do
  begin
    PtsScreen[I].X := Round(PtsWorld[I].X * Zoom + OffsetX);
    PtsScreen[I].Y := Round(PtsWorld[I].Y * Zoom + OffsetY);
  end;

  ACanvas.Pen.Color := Cor;
  ACanvas.Pen.Width := Max(1, Espessura);
  ACanvas.Pen.Style := psSolid;
  if EstiloTraco = psSolid then
    ACanvas.Polyline(PtsScreen)
  else
  begin
    // Tracejado/pontilhado uniforme por comprimento de arco em pixels (consistente em curvas e retas)
    if EstiloTraco = psDot then
    begin
      DashLen := Max(2.2, 3.0 * Zoom);
      GapLen := Max(3.8, 5.2 * Zoom);
    end
    else
    begin
      DashLen := Max(5.0, 9.0 * Zoom);
      GapLen := Max(3.5, 5.5 * Zoom);
    end;
    EmTraco := True;
    Restante := DashLen;
    for I := 0 to N - 2 do
    begin
      X0 := PtsScreen[I].X;
      Y0 := PtsScreen[I].Y;
      X1 := PtsScreen[I + 1].X;
      Y1 := PtsScreen[I + 1].Y;
      SegLen := Sqrt(Sqr(X1 - X0) + Sqr(Y1 - Y0));
      if SegLen < 0.25 then Continue;
      UX := (X1 - X0) / SegLen;
      UY := (Y1 - Y0) / SegLen;
      PosSeg := 0.0;
      while PosSeg < SegLen do
      begin
        Passo := Min(Restante, SegLen - PosSeg);
        if EmTraco then
          ACanvas.Line(
            Round(X0 + UX * PosSeg),
            Round(Y0 + UY * PosSeg),
            Round(X0 + UX * (PosSeg + Passo)),
            Round(Y0 + UY * (PosSeg + Passo))
          );
        PosSeg := PosSeg + Passo;
        Restante := Restante - Passo;
        if Restante <= 0.01 then
        begin
          EmTraco := not EmTraco;
          if EmTraco then Restante := DashLen else Restante := GapLen;
        end;
      end;
    end;
  end;

  PrevIdx := N - 2;
  while (PrevIdx > 0) and
        (Abs(PtsScreen[N - 1].X - PtsScreen[PrevIdx].X) + Abs(PtsScreen[N - 1].Y - PtsScreen[PrevIdx].Y) < 3) do
    Dec(PrevIdx);

  PrevX := PtsScreen[PrevIdx].X;
  PrevY := PtsScreen[PrevIdx].Y;
  EndX := PtsScreen[N - 1].X;
  EndY := PtsScreen[N - 1].Y;
  Ang := ArcTan2(EndY - PrevY, EndX - PrevX);
  TamSeta := Max(6.5, 10.5 * Zoom);

  SetaPts[0] := Point(Round(EndX), Round(EndY));
  SetaPts[1] := Point(
    Round(EndX - TamSeta * Cos(Ang - 0.42)),
    Round(EndY - TamSeta * Sin(Ang - 0.42))
  );
  SetaPts[2] := Point(
    Round(EndX - TamSeta * Cos(Ang + 0.42)),
    Round(EndY - TamSeta * Sin(Ang + 0.42))
  );

  ACanvas.Brush.Color := Cor;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Pen.Width := 1;
  ACanvas.Polygon(SetaPts);

  if (Trim(Rotulo) <> '') and (Zoom >= 0.45) then
  begin
    PM := PontoMedioPolilinha(PtsWorld);
    LX := Round(PM.X * Zoom + OffsetX);
    LY := Round(PM.Y * Zoom + OffsetY);
    ACanvas.Font.Size := Max(7, Round(8.2 * Zoom));
    ACanvas.Font.Style := [fsBold];
    LabelW := ACanvas.TextWidth(Trim(Rotulo)) + Max(10, Round(12 * Zoom));
    LabelH := ACanvas.TextHeight('Ag') + Max(4, Round(6 * Zoom));
    RLabel := Rect(LX - LabelW div 2, LY - LabelH div 2, LX + LabelW div 2, LY + LabelH div 2);

    if TemaEscuro then
      ACanvas.Brush.Color := $002B221D
    else
      ACanvas.Brush.Color := $00FFFFFF;
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Pen.Color := Cor;
    ACanvas.Pen.Width := 1;
    ACanvas.RoundRect(RLabel.Left, RLabel.Top, RLabel.Right, RLabel.Bottom, 6, 6);

    ACanvas.Brush.Style := bsClear;
    if TemaEscuro then
      ACanvas.Font.Color := $00F3ECE6
    else
      ACanvas.Font.Color := $002B241E;
    ACanvas.TextOut(RLabel.Left + (LabelW - ACanvas.TextWidth(Trim(Rotulo))) div 2,
      RLabel.Top + (LabelH - ACanvas.TextHeight('Ag')) div 2, Trim(Rotulo));
  end;
end;

procedure DesenharSetaBezierAnimada(
  ACanvas: TCanvas;
  SX, SY, C1X, C1Y, C2X, C2Y, EX, EY: Double;
  OffsetX, OffsetY, Zoom: Double;
  Cor: TColor;
  Espessura: Integer;
  FaseAnim: Integer
);
const
  PASSOS = 36;
var
  Pts: array[0..PASSOS] of TPoint;
  I, IdxPulso, RaioPulso: Integer;
  T, WX, WY, PrevX, PrevY, EndX, EndY, Ang, TamSeta: Double;
  SetaPts: array[0..2] of TPoint;
begin
  for I := 0 to PASSOS do
  begin
    T := I / PASSOS;
    WX := PontoBezier(T, SX, C1X, C2X, EX);
    WY := PontoBezier(T, SY, C1Y, C2Y, EY);
    Pts[I].X := Round(WX * Zoom + OffsetX);
    Pts[I].Y := Round(WY * Zoom + OffsetY);
  end;

  ACanvas.Pen.Color := Cor;
  ACanvas.Pen.Width := Max(2, Espessura);
  ACanvas.Pen.Style := psSolid;
  for I := 0 to PASSOS - 1 do
  begin
    if ((I + (64 - (FaseAnim mod 32))) mod 4) < 2 then
      ACanvas.Line(Pts[I].X, Pts[I].Y, Pts[I + 1].X, Pts[I + 1].Y);
  end;

  // Ponto luminoso animado percorrendo a seta da origem ao destino
  IdxPulso := EnsureRange(((FaseAnim mod 32) * PASSOS) div 32, 0, PASSOS);
  RaioPulso := Max(3, Round(4.2 * Zoom));
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := Cor;
  ACanvas.Pen.Style := psClear;
  ACanvas.Ellipse(
    Pts[IdxPulso].X - RaioPulso, Pts[IdxPulso].Y - RaioPulso,
    Pts[IdxPulso].X + RaioPulso, Pts[IdxPulso].Y + RaioPulso
  );

  PrevX := Pts[PASSOS - 1].X;
  PrevY := Pts[PASSOS - 1].Y;
  EndX := Pts[PASSOS].X;
  EndY := Pts[PASSOS].Y;
  Ang := ArcTan2(EndY - PrevY, EndX - PrevX);
  TamSeta := Max(7.5, 11.5 * Zoom);

  SetaPts[0] := Point(Round(EndX), Round(EndY));
  SetaPts[1] := Point(
    Round(EndX - TamSeta * Cos(Ang - 0.42)),
    Round(EndY - TamSeta * Sin(Ang - 0.42))
  );
  SetaPts[2] := Point(
    Round(EndX - TamSeta * Cos(Ang + 0.42)),
    Round(EndY - TamSeta * Sin(Ang + 0.42))
  );

  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := 1;
  ACanvas.Pen.Color := Cor;
  ACanvas.Brush.Color := Cor;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Polygon(SetaPts);
end;

function EmpilharClipRect(ACanvas: TCanvas; const R: TRect): Integer;
begin
  Result := SaveDC(ACanvas.Handle);
  if Result <> 0 then
    IntersectClipRect(ACanvas.Handle, R.Left, R.Top, R.Right, R.Bottom);
end;

procedure RestaurarClipRect(ACanvas: TCanvas; SavedDC: Integer);
begin
  if SavedDC <> 0 then
    RestoreDC(ACanvas.Handle, SavedDC);
end;

function TruncarTextoComReticencias(
  ACanvas: TCanvas;
  const Texto: string;
  LarguraMax: Integer
): string;
const
  RETICENCIAS = '…';
var
  LimInf, LimSup, Meio, Melhor: Integer;
  Cand: string;
begin
  if (Texto = '') or (LarguraMax <= 0) then
    Exit('');

  if LarguraTextoAC(ACanvas, Texto) <= LarguraMax then
    Exit(Texto);

  if LarguraTextoAC(ACanvas, RETICENCIAS) > LarguraMax then
    Exit('');

  // Busca binária sobre o limite em bytes usando CortarUTF8Seguro
  LimInf := 0;
  LimSup := Length(Texto);
  Melhor := 0;
  while LimInf <= LimSup do
  begin
    Meio := (LimInf + LimSup) div 2;
    Cand := TrimRight(CortarUTF8Seguro(Texto, Meio)) + RETICENCIAS;
    if LarguraTextoAC(ACanvas, Cand) <= LarguraMax then
    begin
      Melhor := Meio;
      LimInf := Meio + 1;
    end
    else
      LimSup := Meio - 1;
  end;

  if Melhor <= 0 then
    Result := RETICENCIAS
  else
    Result := TrimRight(CortarUTF8Seguro(Texto, Melhor)) + RETICENCIAS;
end;

function DesenharTextoQuebrado(
  ACanvas: TCanvas;
  const Prefixo, Texto: string;
  X, Y, LarguraMax, MaxLinhas, AlturaLinha: Integer;
  CorPrefixo, CorTexto: TColor
): Integer;
var
  Palavras: TStringList;
  LinhaAtual, Palavra, Teste, TextoBase, TextoLimpo: string;
  LinhasUsadas, I, PrefW, MaxW: Integer;
begin
  Result := 0;
  if (LarguraMax <= 4) or (MaxLinhas <= 0) or (AlturaLinha <= 0) then
    Exit;

  ACanvas.Brush.Style := bsClear;
  if Prefixo <> '' then
  begin
    ACanvas.Font.Style := [fsBold];
    ACanvas.Font.Color := CorPrefixo;
    TextoLimpo := TruncarTextoComReticencias(ACanvas, Prefixo, LarguraMax);
    if TextoLimpo = '' then Exit;
    DesenharTextoAC(ACanvas, X, Y, TextoLimpo);
    PrefW := LarguraTextoAC(ACanvas, Prefixo + ' ');
  end
  else
    PrefW := 0;

  ACanvas.Font.Style := [];
  ACanvas.Font.Color := CorTexto;
  TextoBase := CortarUTF8Seguro(Trim(Texto), 420);
  if TextoBase = '' then
  begin
    if LarguraMax - PrefW >= LarguraTextoAC(ACanvas, '—') then
      DesenharTextoAC(ACanvas, X + PrefW, Y, '—');
    Exit(1);
  end;

  Palavras := TStringList.Create;
  try
    Palavras.Delimiter := ' ';
    Palavras.StrictDelimiter := True;
    Palavras.DelimitedText := StringReplace(TextoBase, LineEnding, ' ', [rfReplaceAll]);

    LinhaAtual := '';
    LinhasUsadas := 0;
    for I := 0 to Palavras.Count - 1 do
    begin
      Palavra := Palavras[I];
      if Palavra = '' then Continue;

      if LinhasUsadas = 0 then
        MaxW := LarguraMax - PrefW
      else
        MaxW := LarguraMax;

      if MaxW <= 4 then
      begin
        // Não há espaço horizontal na linha 0 após o prefixo; avança se houver mais linhas
        if (LinhasUsadas = 0) and (MaxLinhas > 1) then
        begin
          Inc(LinhasUsadas);
          MaxW := LarguraMax;
          if MaxW <= 4 then Exit(1);
        end
        else
          Exit(Max(1, LinhasUsadas));
      end;

      if LinhaAtual = '' then
        Teste := Palavra
      else
        Teste := LinhaAtual + ' ' + Palavra;

      if LarguraTextoAC(ACanvas, Teste) <= MaxW then
        LinhaAtual := Teste
      else if LinhaAtual = '' then
      begin
        // Palavra isolada maior que MaxW: trunca na linha atual
        if LinhasUsadas = MaxLinhas - 1 then
        begin
          TextoLimpo := TruncarTextoComReticencias(ACanvas, Palavra, MaxW);
          if LinhasUsadas = 0 then
            DesenharTextoAC(ACanvas, X + PrefW, Y, TextoLimpo)
          else
            DesenharTextoAC(ACanvas, X, Y + LinhasUsadas * AlturaLinha, TextoLimpo);
          Exit(LinhasUsadas + 1);
        end;
        TextoLimpo := TruncarTextoComReticencias(ACanvas, Palavra, MaxW);
        if LinhasUsadas = 0 then
          DesenharTextoAC(ACanvas, X + PrefW, Y, TextoLimpo)
        else
          DesenharTextoAC(ACanvas, X, Y + LinhasUsadas * AlturaLinha, TextoLimpo);
        Inc(LinhasUsadas);
        LinhaAtual := '';
      end
      else
      begin
        if LinhasUsadas = MaxLinhas - 1 then
        begin
          // Há mais palavras depois desta linha: garante reticências
          TextoLimpo := TruncarTextoComReticencias(ACanvas, LinhaAtual + ' ' + Palavra, MaxW);
          if LinhasUsadas = 0 then
            DesenharTextoAC(ACanvas, X + PrefW, Y, TextoLimpo)
          else
            DesenharTextoAC(ACanvas, X, Y + LinhasUsadas * AlturaLinha, TextoLimpo);
          Exit(LinhasUsadas + 1);
        end;

        if LinhasUsadas = 0 then
          DesenharTextoAC(ACanvas, X + PrefW, Y, LinhaAtual)
        else
          DesenharTextoAC(ACanvas, X, Y + LinhasUsadas * AlturaLinha, LinhaAtual);

        Inc(LinhasUsadas);
        LinhaAtual := Palavra;
      end;
    end;

    if LinhaAtual <> '' then
    begin
      if LinhasUsadas = 0 then
        MaxW := LarguraMax - PrefW
      else
        MaxW := LarguraMax;
      if MaxW > 4 then
      begin
        TextoLimpo := TruncarTextoComReticencias(ACanvas, LinhaAtual, MaxW);
        if LinhasUsadas = 0 then
          DesenharTextoAC(ACanvas, X + PrefW, Y, TextoLimpo)
        else
          DesenharTextoAC(ACanvas, X, Y + LinhasUsadas * AlturaLinha, TextoLimpo);
        Inc(LinhasUsadas);
      end;
    end;

    Result := Max(1, LinhasUsadas);
  finally
    Palavras.Free;
  end;
end;

procedure CalcularLimitesGrafo(Caso: TCaso; out MinX, MinY, MaxX, MaxY: Double; ModoSolto: Boolean);
var
  I: Integer;
  LId: string;

  procedure ExpandirComPos(Pos: TPosicaoNo);
  begin
    if Pos = nil then Exit;
    if Pos.X < MinX then MinX := Pos.X;
    if Pos.Y < MinY then MinY := Pos.Y;
    if Pos.X + Pos.Largura > MaxX then MaxX := Pos.X + Pos.Largura;
    if Pos.Y + Pos.Altura > MaxY then MaxY := Pos.Y + Pos.Altura;
  end;

begin
  MinX := 0; MinY := 0; MaxX := 600; MaxY := 400;
  if (Caso = nil) or (Caso.Linhas.Count = 0) then Exit;

  MinX := 1e9; MinY := 1e9;
  MaxX := -1e9; MaxY := -1e9;
  for I := 0 to Caso.Linhas.Count - 1 do
  begin
    LId := Caso.Linhas[I].Id;
    if LinhaEstaSoltaNoModo(Caso, LId, ModoSolto) then
    begin
      ExpandirComPos(Caso.ObterOuCriarPosicaoBlocoSolto(LId, 'A'));
      ExpandirComPos(Caso.ObterOuCriarPosicaoBlocoSolto(LId, 'R'));
      ExpandirComPos(Caso.ObterOuCriarPosicaoBlocoSolto(LId, 'C'));
    end
    else
      ExpandirComPos(Caso.ObterOuCriarPosicao(LId));
  end;
end;

procedure RenderizarGrafoEmCanvasComCache(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  PintarFundo: Boolean;
  LarguraPx, AlturaPx: Integer;
  const SelecionadaId: string;
  const ChaveSelecionada: string;
  const ConexaoSelOrig: string;
  const ConexaoSelDest: string;
  const TextoFiltro: string;
  const FiltroCompId: string;
  const FiltroFase: string;
  ModoSolto: Boolean;
  MostrarAlcas: Boolean;
  TamanhoFonteBase: Integer;
  const AlvoConexaoId: string;
  RoteamentoOrtogonal: Boolean;
  const NoHoverId: string;
  const CacheRotas: array of TRotaSetaCache;
  UsarCache: Boolean
);
var
  CorFundo, CorGrade, CorCard, CorBorda, CorTexto, CorTextoSec, CorDivisor: TColor;
  CorAresta, CorArestaRetro, CorArestaDestaque, CorArestaSel, CorAlvoConexao: TColor;
  CorAccent, CorHeaderText, CorBadge, CorCorpoTxt, CorSetaIntra: TColor;
  I, GX, GY, PassoGrade: Integer;
  L: TLinha;
  P1, PA, PR, PC: TPosicaoNo;
  Comp: TComportamento;
  SX, SY, C1X, C1Y, C2X, C2Y, EX, EY: Double;
  RCard, RHeader, RBadge, RClip: TRect;
  Raio, AltHeader, PadX, AltLinhaTxt, YCursor, FontSizeBase: Integer;
  SavedDC, LarguraInterna, LarguraMaxTit, AltLinhaReal, AltRodape: Integer;
  YCorpoTop, YCorpoMax, YRodape, GapSecao, EspacoCorpo: Integer;
  MaxLinhasA, MaxLinhasR, MaxLinhasC, LinhasUsadasSec: Integer;
  MostrarBadge, MostrarRodape: Boolean;
  TemFiltro, Selecionada, ConectadaSel, Combina, Dimmed: Boolean;
  TituloNo, FuncTxt, FuncBadgeTxt, Rodape: string;
  AlcaX, AlcaY, AlcaR: Integer;
  EscalaFonte: Double;

  procedure DesenharAlcaSaida(const RBox: TRect; MostrarTodasBordas: Boolean = False);
    procedure PintarPontoConexao(PX, PY: Integer; Destaque: Boolean);
    begin
      ACanvas.Brush.Style := bsSolid;
      if Destaque then
        ACanvas.Brush.Color := $0022C7F7
      else
        ACanvas.Brush.Color := $00FFFFFF;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Color := $00145B8A;
      ACanvas.Pen.Width := Max(1, Round(1.5 * Zoom));
      ACanvas.Ellipse(PX - AlcaR, PY - AlcaR, PX + AlcaR, PY + AlcaR);
    end;
  begin
    if not MostrarAlcas then Exit;
    AlcaR := Max(5, Round(ALCA_RAIO_WORLD * Zoom));
    AlcaX := RBox.Right;
    AlcaY := (RBox.Top + RBox.Bottom) div 2;
    PintarPontoConexao(AlcaX, AlcaY, True);
    if MostrarTodasBordas then
    begin
      PintarPontoConexao((RBox.Left + RBox.Right) div 2, RBox.Top, False);
      PintarPontoConexao((RBox.Left + RBox.Right) div 2, RBox.Bottom, False);
      PintarPontoConexao(RBox.Left, (RBox.Top + RBox.Bottom) div 2, False);
    end;
  end;

  procedure DesenharArestasCamada(const CamadaAlvo: string);
  var
    IdxL, IdxJ, Esp: Integer;
    Orig, DestL: TLinha;
    LV: TLigacaoVisual;
    ZStr, Rot: string;
    CorAtual: TColor;
    PtsRota: TPontosWorld;
    DimOrig, EhRetro: Boolean;
    EstiloAtual: TPenStyle;
  begin
    if UsarCache then
    begin
      for IdxL := 0 to High(CacheRotas) do
      begin
        if LowerCase(Trim(CacheRotas[IdxL].ZOrdem)) = 'frente' then
          ZStr := 'frente'
        else
          ZStr := 'tras';
        if ZStr <> CamadaAlvo then Continue;
        if Length(CacheRotas[IdxL].Pontos) < 2 then Continue;

        Orig := Caso.BuscarLinhaPorId(CacheRotas[IdxL].OrigemId);
        DestL := Caso.BuscarLinhaPorId(CacheRotas[IdxL].DestinoId);
        if (Orig = nil) or (DestL = nil) then Continue;
        DimOrig := TemFiltro and (not LinhaCombinaFiltros(Caso, Orig, TextoFiltro, FiltroCompId, FiltroFase));
        EhRetro := CacheRotas[IdxL].EhRetroalimentacao;
        if EhRetro then EstiloAtual := psDash else EstiloAtual := psSolid;

        if Trim(CacheRotas[IdxL].CorHex) <> '' then
          CorAtual := HexParaCor(CacheRotas[IdxL].CorHex, CorAresta)
        else if EhRetro then
          CorAtual := CorArestaRetro
        else
          CorAtual := CorAresta;

        if CacheRotas[IdxL].Espessura > 0 then
          Esp := Max(1, Round(CacheRotas[IdxL].Espessura * Zoom))
        else if EhRetro then
          Esp := Max(1, Round(2.1 * Zoom))
        else
          Esp := Max(1, Round(1.9 * Zoom));

        if (Orig.Id = ConexaoSelOrig) and (DestL.Id = ConexaoSelDest) then
        begin
          CorAtual := CorArestaSel;
          Esp := Max(2, Round(3.0 * Zoom));
        end
        else if (SelecionadaId <> '') and ((Orig.Id = SelecionadaId) or (DestL.Id = SelecionadaId)) then
        begin
          CorAtual := CorArestaDestaque;
          Esp := Max(2, Round(2.6 * Zoom));
        end
        else if DimOrig and (not LinhaCombinaFiltros(Caso, DestL, TextoFiltro, FiltroCompId, FiltroFase)) then
        begin
          CorAtual := MisturarCor(CorAtual, CorFundo, 0.70);
          Esp := Max(1, Round(1.4 * Zoom));
        end;

        DesenharSetaPolilinha(ACanvas, CacheRotas[IdxL].Pontos, OffsetX, OffsetY, Zoom,
          CorAtual, Esp, CacheRotas[IdxL].Rotulo, TemaEscuro, EstiloAtual);
      end;
      Exit;
    end;

    for IdxL := 0 to Caso.Linhas.Count - 1 do
    begin
      Orig := Caso.Linhas[IdxL];
      DimOrig := TemFiltro and (not LinhaCombinaFiltros(Caso, Orig, TextoFiltro, FiltroCompId, FiltroFase));
      for IdxJ := 0 to Orig.LigaSeA.Count - 1 do
      begin
        DestL := Caso.BuscarLinhaPorId(Orig.LigaSeA[IdxJ]);
        if DestL = nil then Continue;
        LV := Orig.BuscarLigacaoVisual(DestL.Id);
        if (LV <> nil) and (LowerCase(Trim(LV.ZOrdem)) = 'frente') then
          ZStr := 'frente'
        else
          ZStr := 'tras';
        if ZStr <> CamadaAlvo then Continue;

        CalcularPontosRotaSeta(Caso, Orig, DestL.Id, ModoSolto, RoteamentoOrtogonal, PtsRota);
        if Length(PtsRota) < 2 then Continue;

        EhRetro := EhSetaRetroalimentacao(Caso, Orig, DestL.Id, ModoSolto);
        if EhRetro then EstiloAtual := psDash else EstiloAtual := psSolid;

        Rot := '';
        if LV <> nil then Rot := LV.Rotulo;

        if (LV <> nil) and (Trim(LV.CorHex) <> '') then
          CorAtual := HexParaCor(LV.CorHex, CorAresta)
        else if EhRetro then
          CorAtual := CorArestaRetro
        else
          CorAtual := CorAresta;

        if (LV <> nil) and (LV.Espessura > 0) then
          Esp := Max(1, Round(LV.Espessura * Zoom))
        else if EhRetro then
          Esp := Max(1, Round(2.1 * Zoom))
        else
          Esp := Max(1, Round(1.9 * Zoom));

        if (Orig.Id = ConexaoSelOrig) and (DestL.Id = ConexaoSelDest) then
        begin
          CorAtual := CorArestaSel;
          Esp := Max(2, Round(3.0 * Zoom));
        end
        else if (SelecionadaId <> '') and ((Orig.Id = SelecionadaId) or (DestL.Id = SelecionadaId)) then
        begin
          CorAtual := CorArestaDestaque;
          Esp := Max(2, Round(2.6 * Zoom));
        end
        else if DimOrig and (not LinhaCombinaFiltros(Caso, DestL, TextoFiltro, FiltroCompId, FiltroFase)) then
        begin
          CorAtual := MisturarCor(CorAtual, CorFundo, 0.70);
          Esp := Max(1, Round(1.4 * Zoom));
        end;

        DesenharSetaPolilinha(ACanvas, PtsRota, OffsetX, OffsetY, Zoom, CorAtual, Esp, Rot, TemaEscuro, EstiloAtual);
      end;
    end;
  end;

  procedure DesenharBlocoSolto(
    PosBloco: TPosicaoNo;
    const Parte, RotuloCurto, ConteudoBloco, TextoRodape: string;
    CorTopoBloco: TColor;
    MostrarFuncaoBadge, EhSaidaAlca: Boolean
  );
  var
    RB, RH, RFunc, RClipLocal: TRect;
    ChaveBloco, TitBloco, BadgeTxtLocal, RodapeLocal: string;
    BlocoSelPrimario, BadgeDesenhado, ExibirRodape: Boolean;
    AltHdrLocal, SavedDCLocal, LargIntLocal, LargTitLocal: Integer;
    AltLinhaLocal, AltRodapeLocal, YTopLocal, YMaxLocal, YRodLocal, MaxLinLocal: Integer;
    LargMaxBadge: Integer;
  begin
    RB.Left := Round(PosBloco.X * Zoom + OffsetX);
    RB.Top := Round(PosBloco.Y * Zoom + OffsetY);
    RB.Right := Round((PosBloco.X + PosBloco.Largura) * Zoom + OffsetX);
    RB.Bottom := Round((PosBloco.Y + PosBloco.Altura) * Zoom + OffsetY);

    if (RB.Right < -40) or (RB.Left > LarguraPx + 40) or
       (RB.Bottom < -40) or (RB.Top > AlturaPx + 40) then
      Exit;

    ChaveBloco := L.Id + '#' + Parte;
    BlocoSelPrimario := (ChaveSelecionada = ChaveBloco) or
                        ((ChaveSelecionada = '') and Selecionada);

    ACanvas.Brush.Style := bsSolid;
    if Dimmed then
      ACanvas.Brush.Color := MisturarCor(CorCard, CorFundo, 0.58)
    else
      ACanvas.Brush.Color := CorCard;

    ACanvas.Pen.Style := psSolid;
    if (AlvoConexaoId <> '') and (L.Id = AlvoConexaoId) then
    begin
      if Parte = 'A' then
      begin
        ACanvas.Brush.Style := bsClear;
        ACanvas.Pen.Color := CorAlvoConexao;
        ACanvas.Pen.Width := Max(2, Round(2.0 * Zoom));
        ACanvas.RoundRect(RB.Left - 4, RB.Top - 4, RB.Right + 4, RB.Bottom + 4, Raio + 3, Raio + 3);
        ACanvas.Brush.Style := bsSolid;
        if Dimmed then
          ACanvas.Brush.Color := MisturarCor(CorCard, CorFundo, 0.58)
        else
          ACanvas.Brush.Color := CorCard;
      end;
      ACanvas.Pen.Color := CorAlvoConexao;
      ACanvas.Pen.Width := Max(2, Round(3.0 * Zoom));
    end
    else if BlocoSelPrimario then
    begin
      ACanvas.Pen.Color := CorArestaDestaque;
      ACanvas.Pen.Width := Max(2, Round(2.8 * Zoom));
    end
    else if Selecionada or ConectadaSel then
    begin
      ACanvas.Pen.Color := CorAccent;
      ACanvas.Pen.Width := Max(2, Round(2.0 * Zoom));
    end
    else
    begin
      ACanvas.Pen.Color := CorBorda;
      ACanvas.Pen.Width := 1;
    end;

    ACanvas.RoundRect(RB.Left, RB.Top, RB.Right, RB.Bottom, Raio, Raio);

    AltHdrLocal := Max(16, Round(24 * Zoom));
    RH := Rect(RB.Left + 1, RB.Top + 1, RB.Right - 1, Min(RB.Bottom - 1, RB.Top + AltHdrLocal));
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := CorTopoBloco;
    ACanvas.Pen.Style := psClear;
    ACanvas.RoundRect(RH.Left, RH.Top, RH.Right, RH.Bottom, Raio, Raio);
    if RH.Bottom - RH.Top > Raio then
      ACanvas.FillRect(Rect(RH.Left, RH.Bottom - Raio div 2 - 2, RH.Right, RH.Bottom));

    CorHeaderText := CorTextoContraste(CorTopoBloco);
    {$IFDEF WINDOWS}
    ACanvas.Font.Name := 'Segoe UI';
    {$ELSE}
    ACanvas.Font.Name := 'Sans';
    {$ENDIF}
    ACanvas.Font.Size := Max(6, FontSizeBase - 1);
    ACanvas.Font.Style := [fsBold];
    ACanvas.Font.Color := CorHeaderText;
    ACanvas.Brush.Style := bsClear;

    TitBloco := Format('#%d • %s', [L.NumeroCurto, RotuloCurto]);
    BadgeDesenhado := False;

    if (RH.Right > RH.Left + 4) and (RH.Bottom > RH.Top + 4) then
    begin
      SavedDCLocal := EmpilharClipRect(ACanvas, Rect(RH.Left + 1, RH.Top + 1, RH.Right - 1, RH.Bottom - 1));
      try
        if MostrarFuncaoBadge and (FuncTxt <> '') and (Zoom >= 0.42) then
        begin
          ACanvas.Font.Size := Max(6, FontSizeBase - 2);
          LargMaxBadge := Max(0, Round((RH.Right - RH.Left) * 0.45) - PadX);
          BadgeTxtLocal := TruncarTextoComReticencias(ACanvas, FuncTxt, LargMaxBadge);
          if BadgeTxtLocal <> '' then
          begin
            RFunc.Right := RH.Right - Max(3, PadX div 2);
            RFunc.Left := RFunc.Right - LarguraTextoAC(ACanvas, BadgeTxtLocal) - PadX;
            RFunc.Top := RH.Top + Max(2, Round(3 * Zoom));
            RFunc.Bottom := RH.Bottom - Max(2, Round(3 * Zoom));
            if (RFunc.Left > RH.Left + PadX + 28) and (RFunc.Bottom > RFunc.Top + 4) then
            begin
              CorBadge := CorBadgeFuncao(FuncTxt, TemaEscuro);
              ACanvas.Brush.Style := bsSolid;
              ACanvas.Brush.Color := CorBadge;
              ACanvas.Pen.Style := psSolid;
              ACanvas.Pen.Width := 1;
              ACanvas.Pen.Color := CorHeaderText;
              ACanvas.RoundRect(RFunc.Left, RFunc.Top, RFunc.Right, RFunc.Bottom, 5, 5);
              ACanvas.Brush.Style := bsClear;
              ACanvas.Font.Color := clWhite;
              DesenharTextoAC(
                ACanvas,
                RFunc.Left + PadX div 2,
                RFunc.Top + Max(0, (RFunc.Bottom - RFunc.Top - ACanvas.TextHeight('S')) div 2),
                BadgeTxtLocal
              );
              BadgeDesenhado := True;
            end;
          end;
        end;

        ACanvas.Font.Size := Max(6, FontSizeBase - 1);
        ACanvas.Font.Style := [fsBold];
        ACanvas.Font.Color := CorHeaderText;
        ACanvas.Brush.Style := bsClear;
        if BadgeDesenhado then
          LargTitLocal := RFunc.Left - (RH.Left + PadX) - 4
        else
          LargTitLocal := (RH.Right - PadX) - (RH.Left + PadX);

        TitBloco := TruncarTextoComReticencias(ACanvas, TitBloco, LargTitLocal);
        if TitBloco <> '' then
          DesenharTextoAC(
            ACanvas,
            RH.Left + PadX,
            RH.Top + Max(1, (RH.Bottom - RH.Top - ACanvas.TextHeight('Ag')) div 2),
            TitBloco
          );
      finally
        RestaurarClipRect(ACanvas, SavedDCLocal);
      end;
    end;

    RClipLocal := Rect(RB.Left + 1, RH.Bottom + 1, RB.Right - 1, RB.Bottom - 1);
    if (Zoom >= 0.38) and (RClipLocal.Right > RClipLocal.Left + 4) and (RClipLocal.Bottom > RClipLocal.Top + 4) then
    begin
      SavedDCLocal := EmpilharClipRect(ACanvas, RClipLocal);
      try
        LargIntLocal := (RB.Right - RB.Left) - 2 * PadX;
        ACanvas.Font.Size := Max(6, Round(8.4 * EscalaFonte * Zoom));
        ACanvas.Font.Style := [];
        AltLinhaLocal := Max(AltLinhaTxt, ACanvas.TextHeight('Ag') + 1);
        YTopLocal := RH.Bottom + Max(3, Round(5 * Zoom));

        RodapeLocal := Trim(TextoRodape);
        ExibirRodape := (RodapeLocal <> '') and (Zoom >= 0.55);
        AltRodapeLocal := 0;
        YRodLocal := RB.Bottom;
        if ExibirRodape then
        begin
          ACanvas.Font.Size := Max(6, Round(7.2 * EscalaFonte * Zoom));
          AltRodapeLocal := ACanvas.TextHeight('Ag') + Max(3, Round(4 * Zoom));
          YRodLocal := RB.Bottom - AltRodapeLocal;
          YMaxLocal := YRodLocal - Max(2, Round(3 * Zoom));
          if (YMaxLocal - YTopLocal) < AltLinhaLocal then
          begin
            ExibirRodape := False;
            YMaxLocal := RB.Bottom - Max(3, Round(4 * Zoom));
          end;
        end
        else
          YMaxLocal := RB.Bottom - Max(3, Round(4 * Zoom));

        MaxLinLocal := Min(3, (YMaxLocal - YTopLocal) div AltLinhaLocal);
        if MaxLinLocal >= 1 then
        begin
          ACanvas.Font.Size := Max(6, Round(8.4 * EscalaFonte * Zoom));
          if Dimmed then CorCorpoTxt := CorTextoSec else CorCorpoTxt := CorTexto;
          DesenharTextoQuebrado(
            ACanvas, '', ConteudoBloco,
            RB.Left + PadX, YTopLocal,
            LargIntLocal, MaxLinLocal, AltLinhaLocal,
            CorTopoBloco, CorCorpoTxt
          );
        end;

        if ExibirRodape then
        begin
          ACanvas.Font.Size := Max(6, Round(7.2 * EscalaFonte * Zoom));
          ACanvas.Font.Style := [];
          ACanvas.Font.Color := CorTextoSec;
          ACanvas.Brush.Style := bsClear;
          RodapeLocal := TruncarTextoComReticencias(ACanvas, RodapeLocal, LargIntLocal);
          if RodapeLocal <> '' then
            DesenharTextoAC(ACanvas, RB.Left + PadX, YRodLocal, RodapeLocal);
        end;
      finally
        RestaurarClipRect(ACanvas, SavedDCLocal);
      end;
    end;

    if EhSaidaAlca then
      DesenharAlcaSaida(RB);
  end;

begin
  if TemaEscuro then
  begin
    CorFundo := $001E1916;
    CorGrade := $00322B25;
    CorCard := $00322A24;
    CorBorda := $004D4138;
    CorTexto := $00F7F2ED;
    CorTextoSec := $00B4A79A;
    CorDivisor := $00423830;
    CorAresta := $008C7F73;
    CorArestaRetro := $00D4A84E;
    CorArestaDestaque := $00FFA34D;
    CorArestaSel := $005555F5;
    CorAlvoConexao := $004CD322;
  end
  else
  begin
    CorFundo := $00FAF7F5;
    CorGrade := $00E6DFD8;
    CorCard := clWhite;
    CorBorda := $00E2D8CE;
    CorTexto := $002C201A;
    CorTextoSec := $0077685A;
    CorDivisor := $00EFEAE4;
    CorAresta := $00988B7E;
    CorArestaRetro := $00A87020;
    CorArestaDestaque := $00D86F1D;
    CorArestaSel := $003030E0;
    CorAlvoConexao := $00329E14;
  end;

  if PintarFundo then
  begin
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := CorFundo;
    ACanvas.FillRect(0, 0, LarguraPx, AlturaPx);

    PassoGrade := Max(12, Round(20 * Zoom));
    if PassoGrade >= 10 then
    begin
      GX := Round(OffsetX) mod PassoGrade;
      if GX < 0 then Inc(GX, PassoGrade);
      while GX < LarguraPx do
      begin
        GY := Round(OffsetY) mod PassoGrade;
        if GY < 0 then Inc(GY, PassoGrade);
        while GY < AlturaPx do
        begin
          ACanvas.Pixels[GX, GY] := CorGrade;
          Inc(GY, PassoGrade);
        end;
        Inc(GX, PassoGrade);
      end;
    end;
  end;

  if (Caso = nil) or (Caso.Linhas.Count = 0) then
  begin
    if PintarFundo then
    begin
      ACanvas.Brush.Style := bsClear;
      ACanvas.Font.Color := CorTextoSec;
      ACanvas.Font.Size := Max(10, TamanhoFonteBase);
      ACanvas.Font.Style := [];
      ACanvas.TextOut(30, 30, 'Clique em "+ Linha", dê duplo clique no fundo ou use o botão direito ("Nova linha aqui") para começar.');
    end;
    Exit;
  end;

  TemFiltro := (Trim(TextoFiltro) <> '') or (FiltroCompId <> '') or (Trim(FiltroFase) <> '');

  // 1) Arestas internas A -> R -> C (no modo Solto) e arestas "liga-se a" entre linhas
  for I := 0 to Caso.Linhas.Count - 1 do
  begin
    L := Caso.Linhas[I];
    Combina := LinhaCombinaFiltros(Caso, L, TextoFiltro, FiltroCompId, FiltroFase);
    Dimmed := TemFiltro and (not Combina);

    if LinhaEstaSoltaNoModo(Caso, L.Id, ModoSolto) then
    begin
      Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
      if Comp <> nil then
        CorSetaIntra := HexParaCor(Comp.CorHex, CorArestaDestaque)
      else
        CorSetaIntra := CorAresta;

      if L.Id = SelecionadaId then
        CorSetaIntra := CorArestaDestaque
      else if Dimmed then
        CorSetaIntra := MisturarCor(CorSetaIntra, CorFundo, 0.72)
      else
        CorSetaIntra := MisturarCor(CorSetaIntra, CorAresta, 0.35);

      PA := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'A');
      PR := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'R');
      PC := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'C');

      CalcularPontosCurva(PA, PR, SX, SY, C1X, C1Y, C2X, C2Y, EX, EY);
      DesenharSetaBezier(ACanvas, SX, SY, C1X, C1Y, C2X, C2Y, EX, EY,
        OffsetX, OffsetY, Zoom, CorSetaIntra, Max(1, Round(2.0 * Zoom)));

      CalcularPontosCurva(PR, PC, SX, SY, C1X, C1Y, C2X, C2Y, EX, EY);
      DesenharSetaBezier(ACanvas, SX, SY, C1X, C1Y, C2X, C2Y, EX, EY,
        OffsetX, OffsetY, Zoom, CorSetaIntra, Max(1, Round(2.0 * Zoom)));
    end;
  end;
  DesenharArestasCamada('tras');

  // 2) Desenhar cartões ou blocos soltos
  EscalaFonte := Max(0.9, TamanhoFonteBase / 10.0);
  FontSizeBase := Max(6, Round(9.0 * EscalaFonte * Zoom));
  AltLinhaTxt := Max(10, Round(14.0 * EscalaFonte * Zoom));
  Raio := Max(4, Round(8 * Zoom));
  AltHeader := Max(18, Round(28 * Zoom));
  PadX := Max(5, Round(10 * Zoom));

  for I := 0 to Caso.Linhas.Count - 1 do
  begin
    L := Caso.Linhas[I];
    Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
    FuncTxt := Trim(L.Funcao);

    Selecionada := (L.Id = SelecionadaId);
    ConectadaSel := (SelecionadaId <> '') and (not Selecionada) and
      (L.TemLigacaoPara(SelecionadaId) or
       ((Caso.BuscarLinhaPorId(SelecionadaId) <> nil) and
        Caso.BuscarLinhaPorId(SelecionadaId).TemLigacaoPara(L.Id)));

    Combina := LinhaCombinaFiltros(Caso, L, TextoFiltro, FiltroCompId, FiltroFase);
    Dimmed := TemFiltro and (not Combina);

    if Comp <> nil then
      CorAccent := HexParaCor(Comp.CorHex, $00D86F1D)
    else
      CorAccent := $008C7E70;

    if Dimmed then
      CorAccent := MisturarCor(CorAccent, CorFundo, 0.65);

    if LinhaEstaSoltaNoModo(Caso, L.Id, ModoSolto) then
    begin
      PA := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'A');
      PR := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'R');
      PC := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'C');

      Rodape := Trim(L.Fase);
      if Trim(L.OperacaoMotivadora) <> '' then
      begin
        if Rodape <> '' then Rodape := Rodape + ' • ';
        Rodape := Rodape + 'MO';
      end;
      DesenharBlocoSolto(PA, 'A', 'Antecedente', L.Antecedente, Rodape,
        MisturarCor(CorAccent, CorBorda, 0.25), False, False);

      if Comp <> nil then
        Rodape := CortarUTF8Seguro(Comp.Nome, 28)
      else
        Rodape := '';
      if L.Contagem > 1 then
      begin
        if Rodape <> '' then Rodape := Rodape + ' • ';
        Rodape := Rodape + IntToStr(L.Contagem) + 'x';
      end;
      DesenharBlocoSolto(PR, 'R', 'Resposta', L.Resposta, Rodape,
        CorAccent, False, False);

      DesenharBlocoSolto(PC, 'C', 'Consequência', L.Consequencia, Trim(L.Data),
        MisturarCor(CorAccent, CorBadgeFuncao(FuncTxt, TemaEscuro), 0.35), True, True);
      Continue;
    end;

    // Modo Cartão unificado
    P1 := Caso.ObterOuCriarPosicao(L.Id);
    RCard.Left := Round(P1.X * Zoom + OffsetX);
    RCard.Top := Round(P1.Y * Zoom + OffsetY);
    RCard.Right := Round((P1.X + P1.Largura) * Zoom + OffsetX);
    RCard.Bottom := Round((P1.Y + P1.Altura) * Zoom + OffsetY);

    if (RCard.Right < -40) or (RCard.Left > LarguraPx + 40) or
       (RCard.Bottom < -40) or (RCard.Top > AlturaPx + 40) then
      Continue;

    ACanvas.Brush.Style := bsSolid;
    if Dimmed then
      ACanvas.Brush.Color := MisturarCor(CorCard, CorFundo, 0.58)
    else
      ACanvas.Brush.Color := CorCard;

    ACanvas.Pen.Style := psSolid;
    if (AlvoConexaoId <> '') and (L.Id = AlvoConexaoId) then
    begin
      ACanvas.Brush.Style := bsClear;
      ACanvas.Pen.Color := CorAlvoConexao;
      ACanvas.Pen.Width := Max(2, Round(2.0 * Zoom));
      ACanvas.RoundRect(RCard.Left - 4, RCard.Top - 4, RCard.Right + 4, RCard.Bottom + 4, Raio + 3, Raio + 3);
      ACanvas.Brush.Style := bsSolid;
      if Dimmed then
        ACanvas.Brush.Color := MisturarCor(CorCard, CorFundo, 0.58)
      else
        ACanvas.Brush.Color := CorCard;
      ACanvas.Pen.Color := CorAlvoConexao;
      ACanvas.Pen.Width := Max(2, Round(3.2 * Zoom));
    end
    else if Selecionada then
    begin
      ACanvas.Pen.Color := CorArestaDestaque;
      ACanvas.Pen.Width := Max(2, Round(2.8 * Zoom));
    end
    else if ConectadaSel then
    begin
      ACanvas.Pen.Color := CorAccent;
      ACanvas.Pen.Width := Max(2, Round(2.0 * Zoom));
    end
    else
    begin
      ACanvas.Pen.Color := CorBorda;
      ACanvas.Pen.Width := 1;
    end;

    ACanvas.RoundRect(RCard.Left, RCard.Top, RCard.Right, RCard.Bottom, Raio, Raio);

    RHeader := Rect(RCard.Left + 1, RCard.Top + 1, RCard.Right - 1, Min(RCard.Bottom - 1, RCard.Top + AltHeader));
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := CorAccent;
    ACanvas.Pen.Style := psClear;
    ACanvas.RoundRect(RHeader.Left, RHeader.Top, RHeader.Right, RHeader.Bottom, Raio, Raio);
    if RHeader.Bottom - RHeader.Top > Raio then
      ACanvas.FillRect(Rect(RHeader.Left, RHeader.Bottom - Raio div 2 - 2, RHeader.Right, RHeader.Bottom));

    CorHeaderText := CorTextoContraste(CorAccent);
    {$IFDEF WINDOWS}
    ACanvas.Font.Name := 'Segoe UI';
    {$ELSE}
    ACanvas.Font.Name := 'Sans';
    {$ENDIF}
    ACanvas.Font.Size := FontSizeBase;
    ACanvas.Font.Style := [fsBold];
    ACanvas.Font.Color := CorHeaderText;
    ACanvas.Brush.Style := bsClear;

    if Comp <> nil then
      TituloNo := Format('#%d  %s', [L.NumeroCurto, Comp.Nome])
    else
      TituloNo := Format('#%d  Contingência', [L.NumeroCurto]);

    MostrarBadge := False;
    if (RHeader.Right > RHeader.Left + 4) and (RHeader.Bottom > RHeader.Top + 4) then
    begin
      SavedDC := EmpilharClipRect(ACanvas, Rect(RHeader.Left + 1, RHeader.Top + 1, RHeader.Right - 1, RHeader.Bottom - 1));
      try
        if (FuncTxt <> '') and (Zoom >= 0.42) then
        begin
          ACanvas.Font.Size := Max(6, FontSizeBase - 1);
          FuncBadgeTxt := TruncarTextoComReticencias(
            ACanvas,
            FuncTxt,
            Max(0, Round((RHeader.Right - RHeader.Left) * 0.44) - PadX)
          );
          if FuncBadgeTxt <> '' then
          begin
            RBadge.Right := RHeader.Right - Max(3, PadX div 2);
            RBadge.Left := RBadge.Right - LarguraTextoAC(ACanvas, FuncBadgeTxt) - PadX;
            RBadge.Top := RHeader.Top + Max(2, Round(4 * Zoom));
            RBadge.Bottom := RHeader.Bottom - Max(2, Round(4 * Zoom));

            if (RBadge.Left > RHeader.Left + PadX + 32) and (RBadge.Bottom > RBadge.Top + 4) then
            begin
              CorBadge := CorBadgeFuncao(FuncTxt, TemaEscuro);
              ACanvas.Brush.Style := bsSolid;
              ACanvas.Brush.Color := CorBadge;
              ACanvas.Pen.Style := psSolid;
              ACanvas.Pen.Width := 1;
              ACanvas.Pen.Color := CorHeaderText;
              ACanvas.RoundRect(RBadge.Left, RBadge.Top, RBadge.Right, RBadge.Bottom, 5, 5);
              ACanvas.Brush.Style := bsClear;
              ACanvas.Font.Color := clWhite;
              DesenharTextoAC(
                ACanvas,
                RBadge.Left + PadX div 2,
                RBadge.Top + Max(0, (RBadge.Bottom - RBadge.Top - ACanvas.TextHeight('S')) div 2),
                FuncBadgeTxt
              );
              MostrarBadge := True;
            end;
          end;
        end;

        ACanvas.Font.Size := FontSizeBase;
        ACanvas.Font.Style := [fsBold];
        ACanvas.Font.Color := CorHeaderText;
        ACanvas.Brush.Style := bsClear;
        if MostrarBadge then
          LarguraMaxTit := RBadge.Left - (RHeader.Left + PadX) - 5
        else
          LarguraMaxTit := (RHeader.Right - PadX) - (RHeader.Left + PadX);

        TituloNo := TruncarTextoComReticencias(ACanvas, TituloNo, LarguraMaxTit);
        if TituloNo <> '' then
          DesenharTextoAC(
            ACanvas,
            RHeader.Left + PadX,
            RHeader.Top + Max(1, (RHeader.Bottom - RHeader.Top - ACanvas.TextHeight('Ag')) div 2),
            TituloNo
          );
      finally
        RestaurarClipRect(ACanvas, SavedDC);
      end;
    end;

    RClip := Rect(RCard.Left + 1, RHeader.Bottom + 1, RCard.Right - 1, RCard.Bottom - 1);
    if (Zoom >= 0.38) and (RClip.Right > RClip.Left + 4) and (RClip.Bottom > RClip.Top + 4) then
    begin
      SavedDC := EmpilharClipRect(ACanvas, RClip);
      try
        LarguraInterna := (RCard.Right - RCard.Left) - 2 * PadX;
        ACanvas.Font.Size := Max(6, Round(8.4 * EscalaFonte * Zoom));
        ACanvas.Font.Style := [];
        AltLinhaReal := Max(AltLinhaTxt, ACanvas.TextHeight('Ag') + 1);
        GapSecao := Max(2, Round(4 * Zoom));
        YCorpoTop := RHeader.Bottom + Max(3, Round(5 * Zoom));

        // Monta rodapé e reserva espaço vertical garantido antes de distribuir A, R e C
        Rodape := Trim(L.Fase);
        if Trim(L.Data) <> '' then
        begin
          if Rodape <> '' then Rodape := Rodape + ' • ';
          Rodape := Rodape + Trim(L.Data);
        end;
        if L.Contagem > 1 then
          Rodape := Rodape + Format(' • %dx', [L.Contagem]);
        if Trim(L.OperacaoMotivadora) <> '' then
          Rodape := Rodape + ' • MO';

        MostrarRodape := (Rodape <> '') and (Zoom >= 0.50);
        AltRodape := 0;
        YRodape := RCard.Bottom;
        if MostrarRodape then
        begin
          ACanvas.Font.Size := Max(6, Round(7.2 * EscalaFonte * Zoom));
          AltRodape := ACanvas.TextHeight('Ag') + Max(3, Round(4 * Zoom));
          YRodape := RCard.Bottom - AltRodape;
          YCorpoMax := YRodape - Max(2, Round(3 * Zoom));
          // Só mantém o rodapé se ainda couber ao menos 1 linha de A, R e C acima dele
          if (YCorpoMax - YCorpoTop) < (3 * AltLinhaReal + 2 * GapSecao) then
          begin
            MostrarRodape := False;
            YCorpoMax := RCard.Bottom - Max(3, Round(4 * Zoom));
          end;
        end
        else
          YCorpoMax := RCard.Bottom - Max(3, Round(4 * Zoom));

        EspacoCorpo := YCorpoMax - YCorpoTop;
        if (EspacoCorpo >= AltLinhaReal) and (LarguraInterna > 8) then
        begin
          ACanvas.Font.Size := Max(6, Round(8.4 * EscalaFonte * Zoom));
          if Dimmed then
            CorCorpoTxt := CorTextoSec
          else
            CorCorpoTxt := CorTexto;

          YCursor := YCorpoTop;

          // Seção A: reserva espaço mínimo para R e C quando possível
          MaxLinhasA := Min(2, (YCorpoMax - YCursor - 2 * GapSecao - 2 * AltLinhaReal) div AltLinhaReal);
          if MaxLinhasA < 1 then
            MaxLinhasA := Min(1, (YCorpoMax - YCursor) div AltLinhaReal);
          if MaxLinhasA >= 1 then
          begin
            LinhasUsadasSec := DesenharTextoQuebrado(
              ACanvas, 'A:', L.Antecedente,
              RCard.Left + PadX, YCursor,
              LarguraInterna, MaxLinhasA, AltLinhaReal,
              CorAccent, CorCorpoTxt
            );
            Inc(YCursor, LinhasUsadasSec * AltLinhaReal + GapSecao);
          end;

          // Seção R: reserva espaço mínimo para C quando possível
          if YCursor + AltLinhaReal <= YCorpoMax then
          begin
            ACanvas.Pen.Style := psSolid;
            ACanvas.Pen.Color := CorDivisor;
            ACanvas.Pen.Width := 1;
            ACanvas.Line(RCard.Left + PadX, YCursor - (GapSecao div 2) - 1, RCard.Right - PadX, YCursor - (GapSecao div 2) - 1);

            MaxLinhasR := Min(2, (YCorpoMax - YCursor - GapSecao - AltLinhaReal) div AltLinhaReal);
            if MaxLinhasR < 1 then
              MaxLinhasR := Min(1, (YCorpoMax - YCursor) div AltLinhaReal);
            if MaxLinhasR >= 1 then
            begin
              LinhasUsadasSec := DesenharTextoQuebrado(
                ACanvas, 'R:', L.Resposta,
                RCard.Left + PadX, YCursor,
                LarguraInterna, MaxLinhasR, AltLinhaReal,
                CorAccent, CorCorpoTxt
              );
              Inc(YCursor, LinhasUsadasSec * AltLinhaReal + GapSecao);
            end;
          end;

          // Seção C: ocupa apenas o espaço restante acima de YCorpoMax (nunca colide com o rodapé)
          if YCursor + AltLinhaReal <= YCorpoMax then
          begin
            ACanvas.Pen.Style := psSolid;
            ACanvas.Pen.Color := CorDivisor;
            ACanvas.Pen.Width := 1;
            ACanvas.Line(RCard.Left + PadX, YCursor - (GapSecao div 2) - 1, RCard.Right - PadX, YCursor - (GapSecao div 2) - 1);

            MaxLinhasC := Min(2, (YCorpoMax - YCursor) div AltLinhaReal);
            if MaxLinhasC >= 1 then
            begin
              DesenharTextoQuebrado(
                ACanvas, 'C:', L.Consequencia,
                RCard.Left + PadX, YCursor,
                LarguraInterna, MaxLinhasC, AltLinhaReal,
                CorAccent, CorCorpoTxt
              );
            end;
          end;
        end;

        if MostrarRodape and (LarguraInterna > 8) then
        begin
          ACanvas.Font.Size := Max(6, Round(7.2 * EscalaFonte * Zoom));
          ACanvas.Font.Style := [];
          ACanvas.Font.Color := CorTextoSec;
          ACanvas.Brush.Style := bsClear;
          Rodape := TruncarTextoComReticencias(ACanvas, Rodape, LarguraInterna);
          if Rodape <> '' then
            DesenharTextoAC(ACanvas, RCard.Left + PadX, YRodape, Rodape);
        end;
      finally
        RestaurarClipRect(ACanvas, SavedDC);
      end;
    end;

    DesenharAlcaSaida(RCard, L.Id = NoHoverId);
  end;

  // 3) Setas trazidas para frente
  DesenharArestasCamada('frente');
end;

procedure RenderizarGrafoEmCanvas(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  PintarFundo: Boolean;
  LarguraPx, AlturaPx: Integer;
  const SelecionadaId: string;
  const ChaveSelecionada: string;
  const ConexaoSelOrig: string;
  const ConexaoSelDest: string;
  const TextoFiltro: string;
  const FiltroCompId: string;
  const FiltroFase: string;
  ModoSolto: Boolean;
  MostrarAlcas: Boolean;
  TamanhoFonteBase: Integer;
  const AlvoConexaoId: string;
  RoteamentoOrtogonal: Boolean;
  const NoHoverId: string
);
var
  Vazio: array of TRotaSetaCache;
begin
  Vazio := nil;
  RenderizarGrafoEmCanvasComCache(
    ACanvas, Caso, OffsetX, OffsetY, Zoom, TemaEscuro, PintarFundo, LarguraPx, AlturaPx,
    SelecionadaId, ChaveSelecionada, ConexaoSelOrig, ConexaoSelDest,
    TextoFiltro, FiltroCompId, FiltroFase, ModoSolto, MostrarAlcas,
    TamanhoFonteBase, AlvoConexaoId, RoteamentoOrtogonal, NoHoverId, Vazio, False
  );
end;

{ TGrafoCanvas }

constructor TGrafoCanvas.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DoubleBuffered := True;
  TabStop := True;
  FZoom := 1.0;
  FOffsetX := 30.0;
  FOffsetY := 30.0;
  FSnapGrade := True;
  FTamanhoGrade := 20;
  FMostrarMinimapa := True;
  FModoSolto := False;
  FTamanhoFonteBase := 10;
  FTemaEscuro := False;
  FRoteamentoOrtogonal := False;
  FModoOrganizacao := mogLivre;
  FArrastandoPontoIdx := -1;
  FInserindoPontoSegIdx := -1;
  FRotasSujas := True;
  FUndoStack := TStringList.Create;
  FRedoStack := TStringList.Create;
  FMinimapaRect := Rect(0, 0, 0, 0);

  FTimerAnimacao := TTimer.Create(Self);
  FTimerAnimacao.Enabled := False;
  FTimerAnimacao.Interval := 45;
  FTimerAnimacao.OnTimer := @TimerAnimacaoTick;
end;

destructor TGrafoCanvas.Destroy;
begin
  if FTimerAnimacao <> nil then
    FTimerAnimacao.Enabled := False;
  FreeAndNil(FUndoStack);
  FreeAndNil(FRedoStack);
  inherited Destroy;
end;

procedure TGrafoCanvas.ConstruirMenusContexto;
var
  Sep: TMenuItem;
begin
  if FPopNo <> nil then Exit;

  // Menu de contexto do nó
  FPopNo := TPopupMenu.Create(Self);

  FMnuNoEditar := TMenuItem.Create(FPopNo);
  FMnuNoEditar.Caption := 'Editar';
  FMnuNoEditar.OnClick := @MnuNoEditarClick;
  FPopNo.Items.Add(FMnuNoEditar);

  FMnuNoDuplicar := TMenuItem.Create(FPopNo);
  FMnuNoDuplicar.Caption := 'Duplicar';
  FMnuNoDuplicar.OnClick := @MnuNoDuplicarClick;
  FPopNo.Items.Add(FMnuNoDuplicar);

  FMnuNoExcluir := TMenuItem.Create(FPopNo);
  FMnuNoExcluir.Caption := 'Excluir';
  FMnuNoExcluir.OnClick := @MnuNoExcluirClick;
  FPopNo.Items.Add(FMnuNoExcluir);

  Sep := TMenuItem.Create(FPopNo);
  Sep.Caption := '-';
  FPopNo.Items.Add(Sep);

  FMnuNoLigarA := TMenuItem.Create(FPopNo);
  FMnuNoLigarA.Caption := 'Ligar a…';
  FMnuNoLigarA.OnClick := @MnuNoLigarAClick;
  FPopNo.Items.Add(FMnuNoLigarA);

  FMnuNoReunirSeparar := TMenuItem.Create(FPopNo);
  FMnuNoReunirSeparar.Caption := 'Separar linha';
  FMnuNoReunirSeparar.OnClick := @MnuNoReunirSepararClick;
  FPopNo.Items.Add(FMnuNoReunirSeparar);

  // Menu de contexto da seta
  FPopSeta := TPopupMenu.Create(Self);

  FMnuSetaEditar := TMenuItem.Create(FPopSeta);
  FMnuSetaEditar.Caption := 'Editar rótulo, cor e espessura…';
  FMnuSetaEditar.OnClick := @MnuSetaEditarClick;
  FPopSeta.Items.Add(FMnuSetaEditar);

  FMnuSetaAuto := TMenuItem.Create(FPopSeta);
  FMnuSetaAuto.Caption := 'Trajeto automático';
  FMnuSetaAuto.OnClick := @MnuSetaAutoClick;
  FPopSeta.Items.Add(FMnuSetaAuto);

  FMnuSetaModo := TMenuItem.Create(FPopSeta);
  FMnuSetaModo.Caption := 'Alternar curva / ortogonal';
  FMnuSetaModo.OnClick := @MnuSetaModoClick;
  FPopSeta.Items.Add(FMnuSetaModo);

  Sep := TMenuItem.Create(FPopSeta);
  Sep.Caption := '-';
  FPopSeta.Items.Add(Sep);

  FMnuSetaFrente := TMenuItem.Create(FPopSeta);
  FMnuSetaFrente.Caption := 'Trazer seta para frente';
  FMnuSetaFrente.OnClick := @MnuSetaFrenteClick;
  FPopSeta.Items.Add(FMnuSetaFrente);

  FMnuSetaTras := TMenuItem.Create(FPopSeta);
  FMnuSetaTras.Caption := 'Enviar para trás';
  FMnuSetaTras.OnClick := @MnuSetaTrasClick;
  FPopSeta.Items.Add(FMnuSetaTras);

  Sep := TMenuItem.Create(FPopSeta);
  Sep.Caption := '-';
  FPopSeta.Items.Add(Sep);

  FMnuSetaInverter := TMenuItem.Create(FPopSeta);
  FMnuSetaInverter.Caption := 'Inverter sentido';
  FMnuSetaInverter.OnClick := @MnuSetaInverterClick;
  FPopSeta.Items.Add(FMnuSetaInverter);

  FMnuSetaRemover := TMenuItem.Create(FPopSeta);
  FMnuSetaRemover.Caption := 'Remover ligação';
  FMnuSetaRemover.OnClick := @MnuSetaRemoverClick;
  FPopSeta.Items.Add(FMnuSetaRemover);

  // Menu de contexto do fundo
  FPopFundo := TPopupMenu.Create(Self);

  FMnuFundoNovaLinha := TMenuItem.Create(FPopFundo);
  FMnuFundoNovaLinha.Caption := 'Nova linha aqui';
  FMnuFundoNovaLinha.OnClick := @MnuFundoNovaLinhaClick;
  FPopFundo.Items.Add(FMnuFundoNovaLinha);
end;

procedure TGrafoCanvas.AtualizarEstadoTimerAnimacao;
begin
  if FTimerAnimacao <> nil then
    FTimerAnimacao.Enabled := (FConectando or FModoLigarClique);
end;

procedure TGrafoCanvas.CancelarModoConexao;
begin
  FConectando := False;
  FModoLigarClique := False;
  FConectandoOrigemId := '';
  FNoAlvoConexaoId := '';
  AtualizarEstadoTimerAnimacao;
  Cursor := crDefault;
  Invalidate;
end;

procedure TGrafoCanvas.TimerAnimacaoTick(Sender: TObject);
begin
  if not (FConectando or FModoLigarClique) then
  begin
    AtualizarEstadoTimerAnimacao;
    Exit;
  end;
  FAnimFase := (FAnimFase + 1) mod 32;
  Invalidate;
end;

procedure TGrafoCanvas.LimparSelecaoEInteracao;
begin
  CancelarModoConexao;
  FArrastandoNo := False;
  FPanning := False;
  FArrastandoMinimapa := False;
  FLinhaSelecionadaId := '';
  FChaveSelecionada := '';
  FConexaoOrigemId := '';
  FConexaoDestinoId := '';
  FNoArrastadoChave := '';
  FEstadoAntesArrasto := '';
  FNoHoverId := '';
  FArrastandoPontoIdx := -1;
  FInserindoPontoSegIdx := -1;
  FArrastandoPontoMoveu := False;
  InvalidarRotas;
end;

procedure TGrafoCanvas.InvalidarRotas;
begin
  FRotasSujas := True;
end;

procedure TGrafoCanvas.SetRoteamentoOrtogonal(AValue: Boolean);
begin
  if FRoteamentoOrtogonal <> AValue then
  begin
    FRoteamentoOrtogonal := AValue;
    InvalidarRotas;
    Invalidate;
  end;
end;

procedure TGrafoCanvas.AlternarRoteamentoOrtogonal;
begin
  SetRoteamentoOrtogonal(not FRoteamentoOrtogonal);
end;

procedure TGrafoCanvas.SetModoOrganizacao(AValue: TModoOrganizacaoGrafo);
begin
  FModoOrganizacao := AValue;
end;

procedure TGrafoCanvas.SetCaso(AValue: TCaso);
begin
  FCaso := AValue;
  FModoOrganizacao := mogLivre;
  LimparSelecaoEInteracao;
  LimparUndoRedo;
  GarantirPosicoes;
  Invalidate;
end;

procedure TGrafoCanvas.SetTemaEscuro(AValue: Boolean);
begin
  if FTemaEscuro <> AValue then
  begin
    FTemaEscuro := AValue;
    Invalidate;
  end;
end;

procedure TGrafoCanvas.SetSnapGrade(AValue: Boolean);
begin
  FSnapGrade := AValue;
end;

procedure TGrafoCanvas.SetMostrarMinimapa(AValue: Boolean);
begin
  if FMostrarMinimapa <> AValue then
  begin
    FMostrarMinimapa := AValue;
    Invalidate;
  end;
end;

procedure TGrafoCanvas.SetModoSolto(AValue: Boolean);
var
  I: Integer;
  AlgumaJaSolta: Boolean;
begin
  if FModoSolto = AValue then Exit;
  FModoSolto := AValue;
  InvalidarRotas;
  if FModoSolto and (FCaso <> nil) and (FCaso.Linhas.Count > 0) then
  begin
    AlgumaJaSolta := False;
    for I := 0 to FCaso.Linhas.Count - 1 do
      if FCaso.LinhaTemPosicoesSoltas(FCaso.Linhas[I].Id) then
      begin
        AlgumaJaSolta := True;
        Break;
      end;

    for I := 0 to FCaso.Linhas.Count - 1 do
      FCaso.GarantirPosicoesSoltasLinha(FCaso.Linhas[I].Id);

    if not AlgumaJaSolta then
    begin
      if FModoOrganizacao = mogLinhaReta then
        AplicarOrganizacao(mogLinhaReta)
      else
        AplicarOrganizacao(mogEmCamadas);
      GarantirRotasCache;
      Exit;
    end;
  end
  else if (not FModoSolto) and (FCaso <> nil) then
    GarantirPosicoes;

  GarantirRotasCache;
  Invalidate;
end;

procedure TGrafoCanvas.AlternarModoSolto;
var
  I: Integer;
  PrecisaOrganizar: Boolean;
  SnapAnt: string;
begin
  if FCaso = nil then Exit;

  if not FModoSolto then
  begin
    SnapAnt := CapturarSnapshot;
    PrecisaOrganizar := True;
    for I := 0 to FCaso.Linhas.Count - 1 do
      if FCaso.LinhaTemPosicoesSoltas(FCaso.Linhas[I].Id) then
        PrecisaOrganizar := False;

    for I := 0 to FCaso.Linhas.Count - 1 do
      FCaso.GarantirPosicoesSoltasLinha(FCaso.Linhas[I].Id);

    FModoSolto := True;
    InvalidarRotas;
    if PrecisaOrganizar or (FModoOrganizacao <> mogLivre) then
    begin
      if FModoOrganizacao = mogLinhaReta then
        AplicarOrganizacao(mogLinhaReta, SnapAnt)
      else
        AplicarOrganizacao(mogEmCamadas, SnapAnt);
      GarantirRotasCache;
    end
    else
    begin
      GarantirRotasCache;
      RegistrarUndoSnapshot(SnapAnt);
      AjustarTela;
      DispararAlterado;
    end;
  end
  else
  begin
    FModoSolto := False;
    FChaveSelecionada := FLinhaSelecionadaId;
    GarantirPosicoes;
    InvalidarRotas;
    GarantirRotasCache;
    AjustarTela;
    DispararAlterado;
  end;
end;

function TGrafoCanvas.LinhaSelecionadaEstaSolta: Boolean;
begin
  Result := (FCaso <> nil) and (FLinhaSelecionadaId <> '') and
            LinhaEstaSoltaNoModo(FCaso, FLinhaSelecionadaId, FModoSolto);
end;

procedure TGrafoCanvas.ReunirOuSoltarLinhaSelecionada;
var
  SnapAnt: string;
begin
  if FCaso = nil then Exit;

  if not FModoSolto then
  begin
    if FLinhaSelecionadaId <> '' then
    begin
      // Entra em modo Solto soltando apenas a linha selecionada ou todas?
      // Se nenhuma outra linha estiver solta, solta a selecionada para inspeção focal!
      SnapAnt := CapturarSnapshot;
      FCaso.GarantirPosicoesSoltasLinha(FLinhaSelecionadaId);
      FModoSolto := True;
      InvalidarRotas;
      GarantirRotasCache;
      RegistrarUndoSnapshot(SnapAnt);
      Invalidate;
      DispararAlterado;
    end;
    Exit;
  end;

  if FLinhaSelecionadaId = '' then
  begin
    // Sem linha selecionada, volta o grafo inteiro para Cartões
    FModoSolto := False;
    GarantirPosicoes;
    InvalidarRotas;
    GarantirRotasCache;
    AjustarTela;
    DispararAlterado;
    Exit;
  end;

  SnapAnt := CapturarSnapshot;
  if FCaso.LinhaTemPosicoesSoltas(FLinhaSelecionadaId) then
  begin
    FCaso.ReunirPosicoesSoltasLinha(FLinhaSelecionadaId);
    FChaveSelecionada := FLinhaSelecionadaId;
  end
  else
  begin
    FCaso.GarantirPosicoesSoltasLinha(FLinhaSelecionadaId);
    FChaveSelecionada := FLinhaSelecionadaId + '#R';
  end;
  InvalidarRotas;
  GarantirRotasCache;
  RegistrarUndoSnapshot(SnapAnt);
  Invalidate;
  DispararAlterado;
end;

procedure TGrafoCanvas.SetTamanhoFonteBase(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 9, 16);
  if FTamanhoFonteBase <> AValue then
  begin
    FTamanhoFonteBase := AValue;
    Invalidate;
  end;
end;

procedure TGrafoCanvas.SetTextoFiltro(const AValue: string);
begin
  if FTextoFiltro <> AValue then
  begin
    FTextoFiltro := AValue;
    Invalidate;
  end;
end;

procedure TGrafoCanvas.SetFiltroComportamentoId(const AValue: string);
begin
  if FFiltroComportamentoId <> AValue then
  begin
    FFiltroComportamentoId := AValue;
    Invalidate;
  end;
end;

procedure TGrafoCanvas.SetFiltroFase(const AValue: string);
begin
  if FFiltroFase <> AValue then
  begin
    FFiltroFase := AValue;
    Invalidate;
  end;
end;

function TGrafoCanvas.GetLinhaSelecionada: TLinha;
begin
  if (FCaso = nil) or (FLinhaSelecionadaId = '') then
    Result := nil
  else
    Result := FCaso.BuscarLinhaPorId(FLinhaSelecionadaId);
end;

procedure TGrafoCanvas.SetLinhaSelecionada(AValue: TLinha);
begin
  if AValue = nil then
  begin
    FLinhaSelecionadaId := '';
    FChaveSelecionada := '';
  end
  else
  begin
    FLinhaSelecionadaId := AValue.Id;
    if LinhaEstaSoltaNoModo(FCaso, AValue.Id, FModoSolto) then
      FChaveSelecionada := AValue.Id + '#R'
    else
      FChaveSelecionada := AValue.Id;
  end;
  FConexaoOrigemId := '';
  FConexaoDestinoId := '';
  Invalidate;
end;

function TGrafoCanvas.GetPodeDesfazer: Boolean;
begin
  Result := FUndoStack.Count > 0;
end;

function TGrafoCanvas.GetPodeRefazer: Boolean;
begin
  Result := FRedoStack.Count > 0;
end;

procedure TGrafoCanvas.LimparUndoRedo;
begin
  FUndoStack.Clear;
  FRedoStack.Clear;
end;

function TGrafoCanvas.CapturarSnapshot: string;
begin
  Result := '';
  if FCaso = nil then Exit;
  Result :=
    'FULL1|' + IfThen(FModoSolto, '1', '0') + '|' + FLinhaSelecionadaId + '|' +
    FChaveSelecionada + '|' + IntToStr(Ord(FModoOrganizacao)) +
    LineEnding +
    CasoParaJSONCompacto(FCaso);
end;

function TGrafoCanvas.CapturarSnapshotEstado: string;
begin
  Result := CapturarSnapshot;
end;

procedure TGrafoCanvas.RegistrarUndoExterno(const SnapAnterior: string);
begin
  RegistrarUndoSnapshot(SnapAnterior);
end;

procedure TGrafoCanvas.RestaurarSnapshot(const Snap: string);
var
  PosNL, ModoOrd: Integer;
  Cabecalho, PayloadJSON: string;
  Partes: TStringList;
begin
  if (FCaso = nil) or (Trim(Snap) = '') then Exit;

  CancelarModoConexao;
  PosNL := Pos(#10, Snap);
  if PosNL <= 0 then Exit;

  Cabecalho := Trim(Copy(Snap, 1, PosNL - 1));
  PayloadJSON := Trim(Copy(Snap, PosNL + 1, MaxInt));
  if PayloadJSON = '' then Exit;

  Partes := TStringList.Create;
  try
    Partes.Delimiter := '|';
    Partes.StrictDelimiter := True;
    Partes.DelimitedText := Cabecalho;
    if (Partes.Count >= 2) and (Partes[0] = 'FULL1') then
    begin
      FModoSolto := (Partes[1] = '1');
      if Partes.Count >= 3 then FLinhaSelecionadaId := Partes[2] else FLinhaSelecionadaId := '';
      if Partes.Count >= 4 then FChaveSelecionada := Partes[3] else FChaveSelecionada := '';
      if Partes.Count >= 5 then
      begin
        ModoOrd := StrToIntDef(Partes[4], Ord(mogLivre));
        if (ModoOrd >= Ord(Low(TModoOrganizacaoGrafo))) and (ModoOrd <= Ord(High(TModoOrganizacaoGrafo))) then
          FModoOrganizacao := TModoOrganizacaoGrafo(ModoOrd)
        else
          FModoOrganizacao := mogLivre;
      end;
    end;
  finally
    Partes.Free;
  end;

  SubstituirConteudoCasoPorJSON(FCaso, PayloadJSON);
  if (FLinhaSelecionadaId <> '') and (FCaso.BuscarLinhaPorId(FLinhaSelecionadaId) = nil) then
  begin
    FLinhaSelecionadaId := '';
    FChaveSelecionada := '';
  end;
  FConexaoOrigemId := '';
  FConexaoDestinoId := '';
  InvalidarRotas;
  GarantirPosicoes;
  Invalidate;
end;

procedure TGrafoCanvas.RegistrarUndoSnapshot(const SnapAnterior: string);
begin
  if SnapAnterior = '' then Exit;
  FUndoStack.Add(SnapAnterior);
  while FUndoStack.Count > MAX_UNDO_ITEMS do
    FUndoStack.Delete(0);
  FRedoStack.Clear;
end;

procedure TGrafoCanvas.Desfazer;
var
  SnapAtual, SnapAnt: string;
begin
  if (FCaso = nil) or (FUndoStack.Count = 0) then Exit;
  SnapAtual := CapturarSnapshot;
  SnapAnt := FUndoStack[FUndoStack.Count - 1];
  FUndoStack.Delete(FUndoStack.Count - 1);
  FRedoStack.Add(SnapAtual);
  RestaurarSnapshot(SnapAnt);
  DispararEstruturaAlterada;
  DispararAlterado;
end;

procedure TGrafoCanvas.Refazer;
var
  SnapAtual, SnapProx: string;
begin
  if (FCaso = nil) or (FRedoStack.Count = 0) then Exit;
  SnapAtual := CapturarSnapshot;
  SnapProx := FRedoStack[FRedoStack.Count - 1];
  FRedoStack.Delete(FRedoStack.Count - 1);
  FUndoStack.Add(SnapAtual);
  RestaurarSnapshot(SnapProx);
  DispararEstruturaAlterada;
  DispararAlterado;
end;

procedure TGrafoCanvas.DispararAlterado;
begin
  if Assigned(FOnAlterado) then
    FOnAlterado(Self);
end;

procedure TGrafoCanvas.DispararEstruturaAlterada;
begin
  if Assigned(FOnEstruturaAlterada) then
    FOnEstruturaAlterada(Self);
end;

procedure TGrafoCanvas.ObterCentroVisivelWorld(out WX, WY: Double);
var
  I, Tentativa: Integer;
  Pos: TPosicaoNo;
  AlvoX, AlvoY: Double;
  Colidiu: Boolean;
begin
  WX := ScreenToWorldX(Max(240, Width) div 2);
  WY := ScreenToWorldY(Max(180, Height) div 2);
  if FCaso = nil then Exit;

  for Tentativa := 0 to 8 do
  begin
    AlvoX := WX - LARGURA_NO_PADRAO * 0.5;
    AlvoY := WY - ALTURA_NO_PADRAO * 0.5;
    Colidiu := False;
    for I := 0 to FCaso.Linhas.Count - 1 do
    begin
      Pos := FCaso.ObterOuCriarPosicao(FCaso.Linhas[I].Id);
      if (Abs(Pos.X - AlvoX) < 24.0) and (Abs(Pos.Y - AlvoY) < 24.0) then
      begin
        Colidiu := True;
        Break;
      end;
    end;
    if not Colidiu then Break;
    WX := WX + 32.0;
    WY := WY + 32.0;
  end;
end;

procedure TGrafoCanvas.IniciarModoLigarPara(Origem: TLinha);
begin
  if (FCaso = nil) or (Origem = nil) then Exit;
  if FCaso.Linhas.Count < 2 then
  begin
    if Assigned(FOnAvisoGrafo) then
      FOnAvisoGrafo(Self, 'Adicione pelo menos outra contingência para criar uma ligação.', False);
    Exit;
  end;
  FConectando := False;
  FModoLigarClique := True;
  FConectandoOrigemId := Origem.Id;
  FNoAlvoConexaoId := '';
  FLinhaSelecionadaId := Origem.Id;
  FChaveSelecionada := ObterPosicaoSaidaNoGrafo(FCaso, Origem.Id, FModoSolto).LinhaId;
  FConexaoOrigemId := '';
  FConexaoDestinoId := '';
  Cursor := crCross;
  AtualizarEstadoTimerAnimacao;
  Invalidate;
end;

function TGrafoCanvas.ConectarLinhas(Origem, Destino: TLinha; RegistrarUndo: Boolean): Boolean;
var
  SnapAnt: string;
  GeraCiclo: Boolean;
begin
  Result := False;
  if (FCaso = nil) or (Origem = nil) or (Destino = nil) then Exit;
  if Origem.Id = Destino.Id then Exit;

  if Origem.TemLigacaoPara(Destino.Id) then
  begin
    if Assigned(FOnAvisoGrafo) then
      FOnAvisoGrafo(Self, Format('A ligação #%d → #%d já existe.', [Origem.NumeroCurto, Destino.NumeroCurto]), False);
    Exit(False);
  end;

  GeraCiclo := FCaso.FormariaCiclo(Origem.Id, Destino.Id);
  SnapAnt := '';
  if RegistrarUndo then
    SnapAnt := CapturarSnapshot;

  Origem.AdicionarLigacao(Destino.Id);
  Origem.RegistrarHistorico('Conectado a #' + IntToStr(Destino.NumeroCurto));
  FConexaoOrigemId := Origem.Id;
  FConexaoDestinoId := Destino.Id;
  InvalidarRotas;

  if RegistrarUndo then
    RegistrarUndoSnapshot(SnapAnt);

  Invalidate;
  DispararEstruturaAlterada;
  DispararAlterado;
  Result := True;

  if GeraCiclo and Assigned(FOnAvisoGrafo) then
    FOnAvisoGrafo(
      Self,
      Format('A ligação #%d → #%d forma um ciclo entre contingências. A ligação foi mantida.',
        [Origem.NumeroCurto, Destino.NumeroCurto]),
      True
    );
end;

function TGrafoCanvas.RemoverConexaoSelecionada: Boolean;
var
  Orig, Dest: TLinha;
  SnapAnt: string;
begin
  Result := False;
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;

  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  Dest := FCaso.BuscarLinhaPorId(FConexaoDestinoId);
  if (Orig = nil) or (not Orig.TemLigacaoPara(FConexaoDestinoId)) then Exit;

  SnapAnt := CapturarSnapshot;
  Orig.RemoverLigacao(FConexaoDestinoId);
  if Dest <> nil then
    Orig.RegistrarHistorico('Conexão removida para #' + IntToStr(Dest.NumeroCurto));

  RegistrarUndoSnapshot(SnapAnt);
  FConexaoOrigemId := '';
  FConexaoDestinoId := '';
  InvalidarRotas;
  Invalidate;
  DispararEstruturaAlterada;
  DispararAlterado;
  Result := True;
end;

function TGrafoCanvas.InverterConexaoSelecionada: Boolean;
var
  Orig, Dest: TLinha;
  SnapAnt: string;
  GeraCiclo: Boolean;
begin
  Result := False;
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;

  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  Dest := FCaso.BuscarLinhaPorId(FConexaoDestinoId);
  if (Orig = nil) or (Dest = nil) then Exit;

  if Dest.TemLigacaoPara(Orig.Id) then
  begin
    if Assigned(FOnAvisoGrafo) then
      FOnAvisoGrafo(Self,
        Format('Não foi possível inverter: a ligação #%d → #%d já existe.', [Dest.NumeroCurto, Orig.NumeroCurto]),
        False);
    Exit(False);
  end;

  SnapAnt := CapturarSnapshot;
  Orig.RemoverLigacao(Dest.Id);
  GeraCiclo := FCaso.FormariaCiclo(Dest.Id, Orig.Id);
  Dest.AdicionarLigacao(Orig.Id);
  Orig.RegistrarHistorico(Format('Ligação invertida para #%d → #%d', [Dest.NumeroCurto, Orig.NumeroCurto]));
  Dest.RegistrarHistorico(Format('Ligação invertida a partir de #%d', [Orig.NumeroCurto]));

  FConexaoOrigemId := Dest.Id;
  FConexaoDestinoId := Orig.Id;
  InvalidarRotas;
  RegistrarUndoSnapshot(SnapAnt);
  Invalidate;
  DispararEstruturaAlterada;
  DispararAlterado;
  Result := True;

  if GeraCiclo and Assigned(FOnAvisoGrafo) then
    FOnAvisoGrafo(
      Self,
      Format('A ligação invertida #%d → #%d forma um ciclo entre contingências. A ligação foi mantida.',
        [Dest.NumeroCurto, Orig.NumeroCurto]),
      True
    );
end;

function TGrafoCanvas.DuplicarLinhaSelecionada: TLinha;
var
  Orig: TLinha;
  SnapAnt: string;
begin
  Result := nil;
  Orig := LinhaSelecionada;
  if (FCaso = nil) or (Orig = nil) then Exit;

  SnapAnt := CapturarSnapshot;
  Result := FCaso.DuplicarLinha(Orig, 36.0, 36.0, FModoSolto);
  if Result <> nil then
  begin
    RegistrarUndoSnapshot(SnapAnt);
    LinhaSelecionada := Result;
    DispararEstruturaAlterada;
    DispararAlterado;
    if Assigned(FOnSelecionarNo) then
      FOnSelecionarNo(Self, Result);
  end;
end;

procedure TGrafoCanvas.MnuNoEditarClick(Sender: TObject);
var
  L: TLinha;
begin
  L := LinhaSelecionada;
  if (L <> nil) and Assigned(FOnEditarNo) then
    FOnEditarNo(Self, L);
end;

procedure TGrafoCanvas.MnuNoDuplicarClick(Sender: TObject);
var
  L: TLinha;
begin
  L := LinhaSelecionada;
  if L = nil then Exit;
  if Assigned(FOnDuplicarNo) then
    FOnDuplicarNo(Self, L)
  else
    DuplicarLinhaSelecionada;
end;

procedure TGrafoCanvas.MnuNoLigarAClick(Sender: TObject);
var
  L: TLinha;
begin
  L := LinhaSelecionada;
  if L <> nil then
    IniciarModoLigarPara(L);
end;

procedure TGrafoCanvas.MnuNoReunirSepararClick(Sender: TObject);
begin
  ReunirOuSoltarLinhaSelecionada;
end;

procedure TGrafoCanvas.MnuNoExcluirClick(Sender: TObject);
var
  L: TLinha;
begin
  L := LinhaSelecionada;
  if (L <> nil) and Assigned(FOnExcluirNo) then
    FOnExcluirNo(Self, L);
end;

procedure TGrafoCanvas.MnuSetaEditarClick(Sender: TObject);
var
  Orig: TLinha;
  LV: TLigacaoVisual;
begin
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;
  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  if Orig = nil then Exit;
  LV := Orig.BuscarLigacaoVisual(FConexaoDestinoId);
  if Assigned(FOnEditarSeta) then
    FOnEditarSeta(Self, FConexaoOrigemId, FConexaoDestinoId, LV);
end;

procedure TGrafoCanvas.MnuSetaAutoClick(Sender: TObject);
begin
  TrajetoAutomaticoSetaSelecionada;
end;

procedure TGrafoCanvas.MnuSetaModoClick(Sender: TObject);
begin
  AlternarModoSetaSelecionada;
end;

procedure TGrafoCanvas.MnuSetaFrenteClick(Sender: TObject);
begin
  DefinirZOrdemSetaSelecionada('frente');
end;

procedure TGrafoCanvas.MnuSetaTrasClick(Sender: TObject);
begin
  DefinirZOrdemSetaSelecionada('tras');
end;

procedure TGrafoCanvas.MnuSetaInverterClick(Sender: TObject);
begin
  InverterConexaoSelecionada;
end;

function TGrafoCanvas.TrajetoAutomaticoSetaSelecionada: Boolean;
var
  Orig: TLinha;
  LV: TLigacaoVisual;
  SnapAnt: string;
begin
  Result := False;
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;
  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  if Orig = nil then Exit;
  LV := Orig.BuscarLigacaoVisual(FConexaoDestinoId);
  if (LV = nil) or (Length(LV.Pontos) = 0) then Exit;

  SnapAnt := CapturarSnapshot;
  LV.LimparPontos;
  Orig.LimparLigacaoVisualSePadrao(FConexaoDestinoId);
  InvalidarRotas;
  RegistrarUndoSnapshot(SnapAnt);
  Invalidate;
  DispararAlterado;
  Result := True;
end;

function TGrafoCanvas.AlternarModoSetaSelecionada: Boolean;
var
  Orig: TLinha;
  LV: TLigacaoVisual;
  SnapAnt, ModoAtual: string;
begin
  Result := False;
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;
  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  if Orig = nil then Exit;

  SnapAnt := CapturarSnapshot;
  LV := Orig.ObterOuCriarLigacaoVisual(FConexaoDestinoId);
  ModoAtual := LowerCase(Trim(LV.Modo));
  if ModoAtual = '' then
    ModoAtual := IfThen(FRoteamentoOrtogonal, 'ortogonal', 'curva');
  if ModoAtual = 'ortogonal' then
    LV.Modo := 'curva'
  else
    LV.Modo := 'ortogonal';
  InvalidarRotas;
  RegistrarUndoSnapshot(SnapAnt);
  Invalidate;
  DispararAlterado;
  Result := True;
end;

function TGrafoCanvas.DefinirZOrdemSetaSelecionada(const ZOrdem: string): Boolean;
var
  Orig: TLinha;
  LV: TLigacaoVisual;
  SnapAnt, AlvoZ: string;
begin
  Result := False;
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;
  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  if Orig = nil then Exit;

  if LowerCase(Trim(ZOrdem)) = 'frente' then AlvoZ := 'frente' else AlvoZ := 'tras';
  SnapAnt := CapturarSnapshot;
  LV := Orig.ObterOuCriarLigacaoVisual(FConexaoDestinoId);
  LV.ZOrdem := AlvoZ;
  Orig.LimparLigacaoVisualSePadrao(FConexaoDestinoId);
  InvalidarRotas;
  RegistrarUndoSnapshot(SnapAnt);
  Invalidate;
  DispararAlterado;
  Result := True;
end;

procedure TGrafoCanvas.MnuSetaRemoverClick(Sender: TObject);
begin
  RemoverConexaoSelecionada;
end;

procedure TGrafoCanvas.MnuFundoNovaLinhaClick(Sender: TObject);
begin
  if Assigned(FOnCriarNo) then
    FOnCriarNo(Self, FPopupWorldX, FPopupWorldY);
end;

procedure TGrafoCanvas.GarantirPosicoes;
var
  I: Integer;
begin
  if FCaso = nil then Exit;
  for I := 0 to FCaso.Linhas.Count - 1 do
    FCaso.ObterOuCriarPosicao(FCaso.Linhas[I].Id);
end;

function TGrafoCanvas.ScreenToWorldX(SX: Integer): Double;
begin
  Result := (SX - FOffsetX) / FZoom;
end;

function TGrafoCanvas.ScreenToWorldY(SY: Integer): Double;
begin
  Result := (SY - FOffsetY) / FZoom;
end;

function TGrafoCanvas.WorldToScreenX(WX: Double): Integer;
begin
  Result := Round(WX * FZoom + FOffsetX);
end;

function TGrafoCanvas.WorldToScreenY(WY: Double): Integer;
begin
  Result := Round(WY * FZoom + FOffsetY);
end;

function TGrafoCanvas.HitTestAlca(SX, SY: Integer): TLinha;
var
  I, AX, AY, R: Integer;
  Pos: TPosicaoNo;
begin
  Result := nil;
  if FCaso = nil then Exit;
  R := Max(9, Round((ALCA_RAIO_WORLD + 4) * FZoom));
  for I := FCaso.Linhas.Count - 1 downto 0 do
  begin
    Pos := ObterPosicaoSaidaNoGrafo(FCaso, FCaso.Linhas[I].Id, FModoSolto);
    AX := WorldToScreenX(Pos.X + Pos.Largura);
    AY := WorldToScreenY(Pos.Y + Pos.Altura * 0.5);
    if Sqr(SX - AX) + Sqr(SY - AY) <= Sqr(R) then
      Exit(FCaso.Linhas[I]);

    if FCaso.Linhas[I].Id = FNoHoverId then
    begin
      AX := WorldToScreenX(Pos.X + Pos.Largura * 0.5);
      AY := WorldToScreenY(Pos.Y);
      if Sqr(SX - AX) + Sqr(SY - AY) <= Sqr(R) then
        Exit(FCaso.Linhas[I]);

      AY := WorldToScreenY(Pos.Y + Pos.Altura);
      if Sqr(SX - AX) + Sqr(SY - AY) <= Sqr(R) then
        Exit(FCaso.Linhas[I]);

      AX := WorldToScreenX(Pos.X);
      AY := WorldToScreenY(Pos.Y + Pos.Altura * 0.5);
      if Sqr(SX - AX) + Sqr(SY - AY) <= Sqr(R) then
        Exit(FCaso.Linhas[I]);
    end;
  end;
end;

function TGrafoCanvas.HitTestPosicao(SX, SY: Integer; out LinhaOut: TLinha; out ChaveOut: string): TPosicaoNo;
const
  PARTES: array[0..2] of string = ('C', 'R', 'A');
var
  WX, WY: Double;
  I, P: Integer;
  L: TLinha;
  Pos: TPosicaoNo;
begin
  Result := nil;
  LinhaOut := nil;
  ChaveOut := '';
  if FCaso = nil then Exit;

  WX := ScreenToWorldX(SX);
  WY := ScreenToWorldY(SY);

  for I := FCaso.Linhas.Count - 1 downto 0 do
  begin
    L := FCaso.Linhas[I];
    if LinhaEstaSoltaNoModo(FCaso, L.Id, FModoSolto) then
    begin
      for P := 0 to 2 do
      begin
        Pos := FCaso.ObterOuCriarPosicaoBlocoSolto(L.Id, PARTES[P]);
        if (WX >= Pos.X) and (WX <= Pos.X + Pos.Largura) and
           (WY >= Pos.Y) and (WY <= Pos.Y + Pos.Altura) then
        begin
          LinhaOut := L;
          ChaveOut := Pos.LinhaId;
          Exit(Pos);
        end;
      end;
    end
    else
    begin
      Pos := FCaso.ObterOuCriarPosicao(L.Id);
      if (WX >= Pos.X) and (WX <= Pos.X + Pos.Largura) and
         (WY >= Pos.Y) and (WY <= Pos.Y + Pos.Altura) then
      begin
        LinhaOut := L;
        ChaveOut := L.Id;
        Exit(Pos);
      end;
    end;
  end;
end;

function TGrafoCanvas.BuscarRotaCache(const OrigemId, DestinoId: string): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FRotasCache) do
    if (FRotasCache[I].OrigemId = OrigemId) and (FRotasCache[I].DestinoId = DestinoId) then
      Exit(I);
  Result := -1;
end;

procedure TGrafoCanvas.GarantirRotasCache;
var
  I, J, K, Total: Integer;
  L, Dest: TLinha;
  LV: TLigacaoVisual;
  ModoStr: string;
begin
  if not FRotasSujas then Exit;
  SetLength(FRotasCache, 0);
  FRotasSujas := False;
  if FCaso = nil then Exit;

  Total := 0;
  for I := 0 to FCaso.Linhas.Count - 1 do
    Inc(Total, FCaso.Linhas[I].LigaSeA.Count);
  if Total = 0 then Exit;

  SetLength(FRotasCache, Total);
  K := 0;
  for I := 0 to FCaso.Linhas.Count - 1 do
  begin
    L := FCaso.Linhas[I];
    for J := 0 to L.LigaSeA.Count - 1 do
    begin
      Dest := FCaso.BuscarLinhaPorId(L.LigaSeA[J]);
      if Dest = nil then Continue;
      FRotasCache[K].OrigemId := L.Id;
      FRotasCache[K].DestinoId := Dest.Id;
      FRotasCache[K].EhRetroalimentacao := EhSetaRetroalimentacao(FCaso, L, Dest.Id, FModoSolto);
      CalcularPontosRotaSeta(FCaso, L, Dest.Id, FModoSolto, FRoteamentoOrtogonal, FRotasCache[K].Pontos);
      FRotasCache[K].PontoMedio := PontoMedioPolilinha(FRotasCache[K].Pontos);

      LV := L.BuscarLigacaoVisual(Dest.Id);
      if LV <> nil then
      begin
        FRotasCache[K].PontosControle := Copy(LV.Pontos);
        FRotasCache[K].ZOrdem := LV.ZOrdem;
        FRotasCache[K].Rotulo := LV.Rotulo;
        FRotasCache[K].CorHex := LV.CorHex;
        FRotasCache[K].Espessura := LV.Espessura;
        FRotasCache[K].EhManual := Length(LV.Pontos) > 0;
        ModoStr := LowerCase(Trim(LV.Modo));
      end
      else
      begin
        SetLength(FRotasCache[K].PontosControle, 0);
        FRotasCache[K].ZOrdem := 'tras';
        FRotasCache[K].Rotulo := '';
        FRotasCache[K].CorHex := '';
        FRotasCache[K].Espessura := 0;
        FRotasCache[K].EhManual := False;
        ModoStr := '';
      end;

      if ModoStr = 'ortogonal' then
        FRotasCache[K].EhOrtogonal := True
      else if ModoStr = 'curva' then
        FRotasCache[K].EhOrtogonal := False
      else
        FRotasCache[K].EhOrtogonal := FRoteamentoOrtogonal;

      Inc(K);
    end;
  end;
  SetLength(FRotasCache, K);
end;

procedure TGrafoCanvas.DesenharAlcasSetaSelecionada(ACanvas: TCanvas);
var
  Idx, I, HX, HY, R: Integer;
  Orig, Dest: TLinha;
  P1, P2: TPosicaoNo;
  LV: TLigacaoVisual;
  Ancoras: array of TPontoLigacao;
  MX, MY: Double;
begin
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;
  GarantirRotasCache;
  Idx := BuscarRotaCache(FConexaoOrigemId, FConexaoDestinoId);
  if Idx < 0 then Exit;

  R := Max(5, Round(6.0 * FZoom));
  // Alças dos pontos de dobra existentes (círculos preenchidos em destaque)
  for I := 0 to High(FRotasCache[Idx].PontosControle) do
  begin
    HX := WorldToScreenX(FRotasCache[Idx].PontosControle[I].X);
    HY := WorldToScreenY(FRotasCache[Idx].PontosControle[I].Y);
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := $0022C7F7;
    ACanvas.Pen.Style := psSolid;
    ACanvas.Pen.Color := $00145B8A;
    ACanvas.Pen.Width := 2;
    ACanvas.Ellipse(HX - R, HY - R, HX + R, HY + R);
  end;

  // Alças "+" nos pontos médios dos segmentos (para adicionar novas dobras)
  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  Dest := FCaso.BuscarLinhaPorId(FConexaoDestinoId);
  if (Orig = nil) or (Dest = nil) then Exit;
  LV := Orig.BuscarLigacaoVisual(Dest.Id);
  if (LV <> nil) and (Length(LV.Pontos) > 0) then
  begin
    P1 := ObterPosicaoSaidaNoGrafo(FCaso, Orig.Id, FModoSolto);
    P2 := ObterPosicaoEntradaNoGrafo(FCaso, Dest.Id, FModoSolto);
    SetLength(Ancoras, Length(LV.Pontos) + 2);
    PontoBordaMaisProximo(P1, LV.Pontos[0].X, LV.Pontos[0].Y, Ancoras[0].X, Ancoras[0].Y);
    for I := 0 to High(LV.Pontos) do
      Ancoras[I + 1] := LV.Pontos[I];
    PontoBordaMaisProximo(P2, LV.Pontos[High(LV.Pontos)].X, LV.Pontos[High(LV.Pontos)].Y,
      Ancoras[High(Ancoras)].X, Ancoras[High(Ancoras)].Y);

    for I := 0 to High(Ancoras) - 1 do
    begin
      MX := (Ancoras[I].X + Ancoras[I + 1].X) * 0.5;
      MY := (Ancoras[I].Y + Ancoras[I + 1].Y) * 0.5;
      HX := WorldToScreenX(MX);
      HY := WorldToScreenY(MY);
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := $00FFFFFF;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Color := $0022C7F7;
      ACanvas.Pen.Width := 1;
      ACanvas.Ellipse(HX - (R - 1), HY - (R - 1), HX + (R - 1), HY + (R - 1));
    end;
  end
  else if Length(FRotasCache[Idx].Pontos) >= 2 then
  begin
    HX := WorldToScreenX(FRotasCache[Idx].PontoMedio.X);
    HY := WorldToScreenY(FRotasCache[Idx].PontoMedio.Y);
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := $00FFFFFF;
    ACanvas.Pen.Style := psSolid;
    ACanvas.Pen.Color := $0022C7F7;
    ACanvas.Pen.Width := 2;
    ACanvas.Ellipse(HX - R, HY - R, HX + R, HY + R);
  end;
end;

function TGrafoCanvas.HitTestAlcaSeta(SX, SY: Integer; out IdxPontoControle, IdxSegMeio: Integer): Boolean;
var
  Idx, I, HX, HY, R: Integer;
  Orig, Dest: TLinha;
  P1, P2: TPosicaoNo;
  LV: TLigacaoVisual;
  Ancoras: array of TPontoLigacao;
  MX, MY: Double;
begin
  Result := False;
  IdxPontoControle := -1;
  IdxSegMeio := -1;
  if (FCaso = nil) or (FConexaoOrigemId = '') or (FConexaoDestinoId = '') then Exit;
  GarantirRotasCache;
  Idx := BuscarRotaCache(FConexaoOrigemId, FConexaoDestinoId);
  if Idx < 0 then Exit;

  R := Max(8, Round(8.5 * FZoom));
  for I := 0 to High(FRotasCache[Idx].PontosControle) do
  begin
    HX := WorldToScreenX(FRotasCache[Idx].PontosControle[I].X);
    HY := WorldToScreenY(FRotasCache[Idx].PontosControle[I].Y);
    if Sqr(SX - HX) + Sqr(SY - HY) <= Sqr(R) then
    begin
      IdxPontoControle := I;
      Exit(True);
    end;
  end;

  Orig := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
  Dest := FCaso.BuscarLinhaPorId(FConexaoDestinoId);
  if (Orig = nil) or (Dest = nil) then Exit;
  LV := Orig.BuscarLigacaoVisual(Dest.Id);
  if (LV <> nil) and (Length(LV.Pontos) > 0) then
  begin
    P1 := ObterPosicaoSaidaNoGrafo(FCaso, Orig.Id, FModoSolto);
    P2 := ObterPosicaoEntradaNoGrafo(FCaso, Dest.Id, FModoSolto);
    SetLength(Ancoras, Length(LV.Pontos) + 2);
    PontoBordaMaisProximo(P1, LV.Pontos[0].X, LV.Pontos[0].Y, Ancoras[0].X, Ancoras[0].Y);
    for I := 0 to High(LV.Pontos) do
      Ancoras[I + 1] := LV.Pontos[I];
    PontoBordaMaisProximo(P2, LV.Pontos[High(LV.Pontos)].X, LV.Pontos[High(LV.Pontos)].Y,
      Ancoras[High(Ancoras)].X, Ancoras[High(Ancoras)].Y);

    for I := 0 to High(Ancoras) - 1 do
    begin
      MX := (Ancoras[I].X + Ancoras[I + 1].X) * 0.5;
      MY := (Ancoras[I].Y + Ancoras[I + 1].Y) * 0.5;
      HX := WorldToScreenX(MX);
      HY := WorldToScreenY(MY);
      if Sqr(SX - HX) + Sqr(SY - HY) <= Sqr(R) then
      begin
        IdxSegMeio := I;
        Exit(True);
      end;
    end;
  end
  else if Length(FRotasCache[Idx].Pontos) >= 2 then
  begin
    HX := WorldToScreenX(FRotasCache[Idx].PontoMedio.X);
    HY := WorldToScreenY(FRotasCache[Idx].PontoMedio.Y);
    if Sqr(SX - HX) + Sqr(SY - HY) <= Sqr(R) then
    begin
      IdxSegMeio := 0;
      Exit(True);
    end;
  end;
end;

function DistanciaPontoSegmentoSq(PX, PY, X1, Y1, X2, Y2: Double): Double;
var
  DX, DY, LenSq, T, ProjX, ProjY: Double;
begin
  DX := X2 - X1;
  DY := Y2 - Y1;
  LenSq := DX * DX + DY * DY;
  if LenSq < 1e-4 then
    Exit(Sqr(PX - X1) + Sqr(PY - Y1));
  T := EnsureRange(((PX - X1) * DX + (PY - Y1) * DY) / LenSq, 0.0, 1.0);
  ProjX := X1 + T * DX;
  ProjY := Y1 + T * DY;
  Result := Sqr(PX - ProjX) + Sqr(PY - ProjY);
end;

function TGrafoCanvas.HitTestConexao(SX, SY: Integer; out OrigemId, DestinoId: string): Boolean;
var
  I, K: Integer;
  X1, Y1, X2, Y2, DistSq, MelhorDistSq: Double;
begin
  Result := False;
  OrigemId := '';
  DestinoId := '';
  if FCaso = nil then Exit;
  GarantirRotasCache;

  MelhorDistSq := 64.0;
  for I := High(FRotasCache) downto 0 do
  begin
    for K := 0 to Length(FRotasCache[I].Pontos) - 2 do
    begin
      X1 := WorldToScreenX(FRotasCache[I].Pontos[K].X);
      Y1 := WorldToScreenY(FRotasCache[I].Pontos[K].Y);
      X2 := WorldToScreenX(FRotasCache[I].Pontos[K + 1].X);
      Y2 := WorldToScreenY(FRotasCache[I].Pontos[K + 1].Y);
      DistSq := DistanciaPontoSegmentoSq(SX, SY, X1, Y1, X2, Y2);
      if DistSq <= MelhorDistSq then
      begin
        MelhorDistSq := DistSq;
        OrigemId := FRotasCache[I].OrigemId;
        DestinoId := FRotasCache[I].DestinoId;
        Result := True;
      end;
    end;
  end;
end;

procedure TGrafoCanvas.AplicarOrganizacao(Modo: TModoOrganizacaoGrafo; const SnapExterno: string = '');
type
  TIntArray = array of Integer;
var
  N, I, J, R, F, Col, S, U, V, IdxMapa, DestIdx: Integer;
  MaxRank, QtdConectados, MaxColsPorFaixa, NumFaixas: Integer;
  CabecaFila, CaudaFila, Pass, Cnt, KeyIdx, PosIns, IsolIdx: Integer;
  AdjOut, AdjIn, DAGOut, DAGIn, CamadaNos: array of TIntArray;
  Estado: array of Byte;
  TemAresta: array of Boolean;
  Rank, InDeg, Fila, PosNaCamada, MaxSubLinhas: array of Integer;
  Baricentro, AlturaFaixa, TopoFaixa: array of Double;
  MapaIdx: TStringList;
  L: TLinha;
  SnapAnt: string;
  PassoIntra, LargSlot, AltSlot, GapX, GapSubY, GapFaixaY: Double;
  PassoX, PassoSubY, AltCol, OffsetCentrY, YProximoIsolado: Double;
  SomaBari, PesoBari, PesoAresta, KeyBari: Double;

  procedure AddIntUnique(var Arr: TIntArray; Valor: Integer);
  var
    K, Tam: Integer;
  begin
    Tam := Length(Arr);
    for K := 0 to Tam - 1 do
      if Arr[K] = Valor then Exit;
    SetLength(Arr, Tam + 1);
    Arr[Tam] := Valor;
  end;

  procedure DfsAciclico(NoAtual: Integer);
  var
    K, Viz: Integer;
  begin
    Estado[NoAtual] := 1;
    for K := 0 to High(AdjOut[NoAtual]) do
    begin
      Viz := AdjOut[NoAtual][K];
      if Estado[Viz] = 1 then
        // Aresta de retroalimentação (ciclo): removida do DAG de camadas para
        // manter a origem antes do retorno e destacar o ciclo na renderização.
        Continue;
      AddIntUnique(DAGOut[NoAtual], Viz);
      AddIntUnique(DAGIn[Viz], NoAtual);
      if Estado[Viz] = 0 then
        DfsAciclico(Viz);
    end;
    Estado[NoAtual] := 2;
  end;

  procedure PosicionarLinha(IdxLinha: Integer; BaseX, BaseY: Double);
  var
    LinhaItem: TLinha;
    PosCard, PA, PR, PC: TPosicaoNo;
  begin
    LinhaItem := FCaso.Linhas[IdxLinha];
    if FModoSolto then
    begin
      if LinhaEstaSoltaNoModo(FCaso, LinhaItem.Id, True) then
      begin
        PA := FCaso.ObterOuCriarPosicaoBlocoSolto(LinhaItem.Id, 'A');
        PR := FCaso.ObterOuCriarPosicaoBlocoSolto(LinhaItem.Id, 'R');
        PC := FCaso.ObterOuCriarPosicaoBlocoSolto(LinhaItem.Id, 'C');
        PA.X := BaseX;
        PA.Y := BaseY;
        PR.X := BaseX + PassoIntra;
        PR.Y := BaseY;
        PC.X := BaseX + 2 * PassoIntra;
        PC.Y := BaseY;
      end
      else
      begin
        PosCard := FCaso.ObterOuCriarPosicao(LinhaItem.Id);
        PosCard.X := BaseX + PassoIntra * 0.6;
        PosCard.Y := BaseY;
      end;
    end
    else
    begin
      PosCard := FCaso.ObterOuCriarPosicao(LinhaItem.Id);
      PosCard.X := BaseX;
      PosCard.Y := BaseY;
    end;
  end;

begin
  if Modo = mogLivre then
  begin
    FModoOrganizacao := mogLivre;
    Exit;
  end;

  if (FCaso = nil) or (FCaso.Linhas.Count = 0) then
  begin
    FModoOrganizacao := Modo;
    Exit;
  end;

  if SnapExterno <> '' then
    SnapAnt := SnapExterno
  else
    SnapAnt := CapturarSnapshot;

  N := FCaso.Linhas.Count;
  PassoIntra := LARGURA_BLOCO_SOLTO + GAP_BLOCO_SOLTO_X;
  if FModoSolto then
  begin
    LargSlot := 3 * LARGURA_BLOCO_SOLTO + 2 * GAP_BLOCO_SOLTO_X;
    AltSlot := ALTURA_BLOCO_SOLTO;
  end
  else
  begin
    LargSlot := LARGURA_NO_PADRAO;
    AltSlot := ALTURA_NO_PADRAO;
  end;

  if Modo = mogLinhaReta then
  begin
    GapX := 100.0;
    PassoX := LargSlot + GapX;
    for I := 0 to N - 1 do
      PosicionarLinha(I, 60.0 + I * PassoX, 60.0);

    FModoOrganizacao := mogLinhaReta;
    InvalidarRotas;
    RegistrarUndoSnapshot(SnapAnt);
    AjustarTela;
    DispararAlterado;
    Exit;
  end;

  // --- Modo mogEmCamadas: layout hierárquico em camadas (estilo Sugiyama/dagre) ---
  SetLength(AdjOut, N);
  SetLength(AdjIn, N);
  SetLength(DAGOut, N);
  SetLength(DAGIn, N);
  SetLength(Estado, N);
  SetLength(TemAresta, N);
  SetLength(Rank, N);
  SetLength(InDeg, N);
  SetLength(Fila, N);
  SetLength(PosNaCamada, N);
  SetLength(Baricentro, N);

  MapaIdx := TStringList.Create;
  try
    MapaIdx.CaseSensitive := True;
    MapaIdx.Capacity := N;
    for I := 0 to N - 1 do
      MapaIdx.AddObject(FCaso.Linhas[I].Id, TObject(PtrInt(I)));
    MapaIdx.Sorted := True;

    for I := 0 to N - 1 do
    begin
      L := FCaso.Linhas[I];
      for J := 0 to L.LigaSeA.Count - 1 do
      begin
        if MapaIdx.Find(L.LigaSeA[J], IdxMapa) then
        begin
          DestIdx := PtrInt(MapaIdx.Objects[IdxMapa]);
          if DestIdx <> I then
          begin
            AddIntUnique(AdjOut[I], DestIdx);
            AddIntUnique(AdjIn[DestIdx], I);
          end;
        end;
      end;
    end;
  finally
    MapaIdx.Free;
  end;

  // 1. Quebra de ciclos/retroalimentações via DFS partindo das fontes naturais
  QtdConectados := 0;
  for I := 0 to N - 1 do
  begin
    Estado[I] := 0;
    TemAresta[I] := (Length(AdjOut[I]) > 0) or (Length(AdjIn[I]) > 0);
    if TemAresta[I] then
      Inc(QtdConectados);
    Rank[I] := 0;
    PosNaCamada[I] := 0;
    Baricentro[I] := 0.0;
  end;

  for I := 0 to N - 1 do
    if TemAresta[I] and (Length(AdjIn[I]) = 0) and (Estado[I] = 0) then
      DfsAciclico(I);
  for I := 0 to N - 1 do
    if TemAresta[I] and (Estado[I] = 0) then
      DfsAciclico(I);

  // 2. Atribuição de camadas (ranks) no DAG acíclico via ordenação topológica
  CabecaFila := 0;
  CaudaFila := 0;
  for I := 0 to N - 1 do
  begin
    if TemAresta[I] then
    begin
      InDeg[I] := Length(DAGIn[I]);
      if InDeg[I] = 0 then
      begin
        Fila[CaudaFila] := I;
        Inc(CaudaFila);
      end;
    end
    else
      InDeg[I] := 0;
  end;

  while CabecaFila < CaudaFila do
  begin
    U := Fila[CabecaFila];
    Inc(CabecaFila);
    for J := 0 to High(DAGOut[U]) do
    begin
      V := DAGOut[U][J];
      if Rank[V] < Rank[U] + 1 then
        Rank[V] := Rank[U] + 1;
      Dec(InDeg[V]);
      if InDeg[V] = 0 then
      begin
        Fila[CaudaFila] := V;
        Inc(CaudaFila);
      end;
    end;
  end;

  MaxRank := 0;
  for I := 0 to N - 1 do
    if TemAresta[I] and (Rank[I] > MaxRank) then
      MaxRank := Rank[I];

  // Espaçamento generoso para canais de roteamento da Peça 2
  GapX := 112.0;
  if FModoSolto then
  begin
    GapSubY := 72.0;
    GapFaixaY := 110.0;
  end
  else
  begin
    GapSubY := 68.0;
    GapFaixaY := 104.0;
  end;
  PassoX := LargSlot + GapX;
  PassoSubY := AltSlot + GapSubY;

  if QtdConectados > 0 then
  begin
    // 3. Agrupamento por camada e redução de cruzamentos por baricentro (ida e volta)
    SetLength(CamadaNos, MaxRank + 1);
    for I := 0 to N - 1 do
    begin
      if TemAresta[I] then
      begin
        R := Rank[I];
        Cnt := Length(CamadaNos[R]);
        SetLength(CamadaNos[R], Cnt + 1);
        CamadaNos[R][Cnt] := I;
        PosNaCamada[I] := Cnt;
      end;
    end;

    for Pass := 0 to 3 do
    begin
      if (Pass mod 2) = 0 then
      begin
        // Varredura esquerda -> direita (baricentro dos predecessores)
        for R := 1 to MaxRank do
        begin
          Cnt := Length(CamadaNos[R]);
          if Cnt <= 1 then Continue;
          for S := 0 to Cnt - 1 do
          begin
            U := CamadaNos[R][S];
            SomaBari := 0.0;
            PesoBari := 0.0;
            for J := 0 to High(DAGIn[U]) do
            begin
              V := DAGIn[U][J];
              if Rank[V] = R - 1 then PesoAresta := 2.0 else PesoAresta := 1.0;
              SomaBari := SomaBari + PosNaCamada[V] * PesoAresta;
              PesoBari := PesoBari + PesoAresta;
            end;
            if PesoBari > 0.0 then
              Baricentro[U] := SomaBari / PesoBari
            else
              Baricentro[U] := PosNaCamada[U];
          end;
          // Insertion sort estável por (Baricentro, índice original)
          for S := 1 to Cnt - 1 do
          begin
            KeyIdx := CamadaNos[R][S];
            KeyBari := Baricentro[KeyIdx];
            PosIns := S - 1;
            while (PosIns >= 0) and
                  ((Baricentro[CamadaNos[R][PosIns]] > KeyBari + 1e-6) or
                   ((Abs(Baricentro[CamadaNos[R][PosIns]] - KeyBari) <= 1e-6) and
                    (CamadaNos[R][PosIns] > KeyIdx))) do
            begin
              CamadaNos[R][PosIns + 1] := CamadaNos[R][PosIns];
              Dec(PosIns);
            end;
            CamadaNos[R][PosIns + 1] := KeyIdx;
          end;
          for S := 0 to Cnt - 1 do
            PosNaCamada[CamadaNos[R][S]] := S;
        end;
      end
      else
      begin
        // Varredura direita -> esquerda (baricentro dos sucessores)
        for R := MaxRank - 1 downto 0 do
        begin
          Cnt := Length(CamadaNos[R]);
          if Cnt <= 1 then Continue;
          for S := 0 to Cnt - 1 do
          begin
            U := CamadaNos[R][S];
            SomaBari := 0.0;
            PesoBari := 0.0;
            for J := 0 to High(DAGOut[U]) do
            begin
              V := DAGOut[U][J];
              if Rank[V] = R + 1 then PesoAresta := 2.0 else PesoAresta := 1.0;
              SomaBari := SomaBari + PosNaCamada[V] * PesoAresta;
              PesoBari := PesoBari + PesoAresta;
            end;
            if PesoBari > 0.0 then
              Baricentro[U] := SomaBari / PesoBari
            else
              Baricentro[U] := PosNaCamada[U];
          end;
          for S := 1 to Cnt - 1 do
          begin
            KeyIdx := CamadaNos[R][S];
            KeyBari := Baricentro[KeyIdx];
            PosIns := S - 1;
            while (PosIns >= 0) and
                  ((Baricentro[CamadaNos[R][PosIns]] > KeyBari + 1e-6) or
                   ((Abs(Baricentro[CamadaNos[R][PosIns]] - KeyBari) <= 1e-6) and
                    (CamadaNos[R][PosIns] > KeyIdx))) do
            begin
              CamadaNos[R][PosIns + 1] := CamadaNos[R][PosIns];
              Dec(PosIns);
            end;
            CamadaNos[R][PosIns + 1] := KeyIdx;
          end;
          for S := 0 to Cnt - 1 do
            PosNaCamada[CamadaNos[R][S]] := S;
        end;
      end;
    end;

    // 4. Quebra controlada em múltiplas faixas/níveis (evita fileira horizontal longa)
    if FModoSolto then
      MaxColsPorFaixa := EnsureRange(Round(Sqrt(QtdConectados * 0.85)), 3, 4)
    else if QtdConectados <= 6 then
      MaxColsPorFaixa := 6
    else
      MaxColsPorFaixa := EnsureRange(Round(Sqrt(QtdConectados * 1.45)), 4, 6);

    NumFaixas := (MaxRank div MaxColsPorFaixa) + 1;
    SetLength(MaxSubLinhas, NumFaixas);
    SetLength(AlturaFaixa, NumFaixas);
    SetLength(TopoFaixa, NumFaixas);
    for F := 0 to NumFaixas - 1 do
      MaxSubLinhas[F] := 1;

    for R := 0 to MaxRank do
    begin
      F := R div MaxColsPorFaixa;
      if Length(CamadaNos[R]) > MaxSubLinhas[F] then
        MaxSubLinhas[F] := Length(CamadaNos[R]);
    end;

    for F := 0 to NumFaixas - 1 do
    begin
      AlturaFaixa[F] := MaxSubLinhas[F] * AltSlot + Max(0, MaxSubLinhas[F] - 1) * GapSubY;
      if F = 0 then
        TopoFaixa[F] := 60.0
      else
        TopoFaixa[F] := TopoFaixa[F - 1] + AlturaFaixa[F - 1] + GapFaixaY;
    end;

    // 5. Posicionamento X/Y com centralização vertical por coluna dentro da faixa
    for R := 0 to MaxRank do
    begin
      Cnt := Length(CamadaNos[R]);
      if Cnt = 0 then Continue;
      F := R div MaxColsPorFaixa;
      Col := R mod MaxColsPorFaixa;
      AltCol := Cnt * AltSlot + Max(0, Cnt - 1) * GapSubY;
      OffsetCentrY := (AlturaFaixa[F] - AltCol) * 0.5;
      for S := 0 to Cnt - 1 do
      begin
        U := CamadaNos[R][S];
        PosicionarLinha(U, 60.0 + Col * PassoX, TopoFaixa[F] + OffsetCentrY + S * PassoSubY);
      end;
    end;

    YProximoIsolado := TopoFaixa[NumFaixas - 1] + AlturaFaixa[NumFaixas - 1] + GapFaixaY;
  end
  else
  begin
    if FModoSolto then
      MaxColsPorFaixa := EnsureRange(Round(Sqrt(N * 0.85)), 2, 4)
    else
      MaxColsPorFaixa := EnsureRange(Round(Sqrt(N * 1.45)), 3, 6);
    YProximoIsolado := 60.0;
  end;

  // Nós isolados (sem setas) organizados em grade limpa abaixo das cadeias
  IsolIdx := 0;
  for I := 0 to N - 1 do
  begin
    if not TemAresta[I] then
    begin
      Col := IsolIdx mod MaxColsPorFaixa;
      F := IsolIdx div MaxColsPorFaixa;
      PosicionarLinha(I, 60.0 + Col * PassoX, YProximoIsolado + F * PassoSubY);
      Inc(IsolIdx);
    end;
  end;

  FModoOrganizacao := mogEmCamadas;
  InvalidarRotas;
  RegistrarUndoSnapshot(SnapAnt);
  AjustarTela;
  DispararAlterado;
end;

procedure TGrafoCanvas.OrganizarLinhaReta;
begin
  AplicarOrganizacao(mogLinhaReta);
end;

procedure TGrafoCanvas.OrganizarEmCamadas;
begin
  AplicarOrganizacao(mogEmCamadas);
end;

procedure TGrafoCanvas.OrganizarAutomaticamente;
begin
  if FModoOrganizacao = mogLinhaReta then
    AplicarOrganizacao(mogLinhaReta)
  else
    AplicarOrganizacao(mogEmCamadas);
end;

procedure TGrafoCanvas.AjustarTela;
var
  MinX, MinY, MaxX, MaxY, W, H, Margem: Double;
begin
  if (FCaso = nil) or (FCaso.Linhas.Count = 0) or (Width < 50) or (Height < 50) then
  begin
    FZoom := 1.0;
    FOffsetX := 30.0;
    FOffsetY := 30.0;
    Invalidate;
    Exit;
  end;

  CalcularLimitesGrafo(FCaso, MinX, MinY, MaxX, MaxY, FModoSolto);
  Margem := 42.0;
  W := Max(100.0, (MaxX - MinX) + 2 * Margem);
  H := Max(100.0, (MaxY - MinY) + 2 * Margem);

  FZoom := Min((Width - 20.0) / W, (Height - 20.0) / H);
  if FZoom > 1.15 then FZoom := 1.15;
  if FZoom < 0.20 then FZoom := 0.20;

  FOffsetX := (Width - (MaxX - MinX) * FZoom) * 0.5 - MinX * FZoom;
  FOffsetY := (Height - (MaxY - MinY) * FZoom) * 0.5 - MinY * FZoom;
  Invalidate;
end;

procedure TGrafoCanvas.CentralizarEmLinha(Linha: TLinha);
var
  Pos: TPosicaoNo;
begin
  if (FCaso = nil) or (Linha = nil) then Exit;
  if LinhaEstaSoltaNoModo(FCaso, Linha.Id, FModoSolto) then
    Pos := FCaso.ObterOuCriarPosicaoBlocoSolto(Linha.Id, 'R')
  else
    Pos := FCaso.ObterOuCriarPosicao(Linha.Id);

  FOffsetX := Width * 0.5 - (Pos.X + Pos.Largura * 0.5) * FZoom;
  FOffsetY := Height * 0.5 - (Pos.Y + Pos.Altura * 0.5) * FZoom;
  FLinhaSelecionadaId := Linha.Id;
  FChaveSelecionada := Pos.LinhaId;
  Invalidate;
end;

procedure TGrafoCanvas.ZoomIn;
var
  CX, CY, WX, WY: Double;
begin
  CX := Width * 0.5;
  CY := Height * 0.5;
  WX := (CX - FOffsetX) / FZoom;
  WY := (CY - FOffsetY) / FZoom;
  FZoom := Min(2.5, FZoom * 1.18);
  FOffsetX := CX - WX * FZoom;
  FOffsetY := CY - WY * FZoom;
  Invalidate;
end;

procedure TGrafoCanvas.ZoomOut;
var
  CX, CY, WX, WY: Double;
begin
  CX := Width * 0.5;
  CY := Height * 0.5;
  WX := (CX - FOffsetX) / FZoom;
  WY := (CY - FOffsetY) / FZoom;
  FZoom := Max(0.20, FZoom / 1.18);
  FOffsetX := CX - WX * FZoom;
  FOffsetY := CY - WY * FZoom;
  Invalidate;
end;

procedure TGrafoCanvas.ResetZoom;
begin
  FZoom := 1.0;
  FOffsetX := 30.0;
  FOffsetY := 30.0;
  Invalidate;
end;

procedure TGrafoCanvas.DesenharMinimapa(ACanvas: TCanvas);
const
  MW = 192;
  MH = 122;
  PAD = 12;
  PARTES: array[0..2] of string = ('A', 'R', 'C');
var
  MinX, MinY, MaxX, MaxY, W, H, Escala, OX, OY: Double;
  I, P: Integer;
  L: TLinha;
  Pos: TPosicaoNo;
  Comp: TComportamento;
  RNo, RView: TRect;
  CorFundoMM, CorBordaMM, CorNoMM, CorDestaque: TColor;

  procedure PintarRetMini(PosItem: TPosicaoNo);
  begin
    RNo.Left := Round(PosItem.X * Escala + OX);
    RNo.Top := Round(PosItem.Y * Escala + OY);
    RNo.Right := Max(RNo.Left + 3, Round((PosItem.X + PosItem.Largura) * Escala + OX));
    RNo.Bottom := Max(RNo.Top + 3, Round((PosItem.Y + PosItem.Altura) * Escala + OY));
    ACanvas.Brush.Color := CorNoMM;
    ACanvas.Pen.Style := psClear;
    ACanvas.FillRect(RNo);
  end;

begin
  if (not FMostrarMinimapa) or (FCaso = nil) or (FCaso.Linhas.Count = 0) or
     (Width < 360) or (Height < 240) then
  begin
    FMinimapaRect := Rect(0, 0, 0, 0);
    Exit;
  end;

  FMinimapaRect := Rect(Width - MW - PAD, Height - MH - PAD, Width - PAD, Height - PAD);
  if FTemaEscuro then
  begin
    CorFundoMM := $0028211C;
    CorBordaMM := $0055483E;
    CorDestaque := $00FFA34D;
  end
  else
  begin
    CorFundoMM := clWhite;
    CorBordaMM := $00D5C9BE;
    CorDestaque := $00D86F1D;
  end;

  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := CorFundoMM;
  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := 1;
  ACanvas.Pen.Color := CorBordaMM;
  ACanvas.RoundRect(FMinimapaRect.Left, FMinimapaRect.Top, FMinimapaRect.Right, FMinimapaRect.Bottom, 8, 8);

  CalcularLimitesGrafo(FCaso, MinX, MinY, MaxX, MaxY, FModoSolto);
  MinX := MinX - 60; MinY := MinY - 60;
  MaxX := MaxX + 60; MaxY := MaxY + 60;
  W := Max(200.0, MaxX - MinX);
  H := Max(150.0, MaxY - MinY);

  Escala := Min((MW - 16.0) / W, (MH - 16.0) / H);
  OX := FMinimapaRect.Left + (MW - W * Escala) * 0.5 - MinX * Escala;
  OY := FMinimapaRect.Top + (MH - H * Escala) * 0.5 - MinY * Escala;

  for I := 0 to FCaso.Linhas.Count - 1 do
  begin
    L := FCaso.Linhas[I];
    Comp := FCaso.BuscarComportamentoPorId(L.ComportamentoId);
    if Comp <> nil then
      CorNoMM := HexParaCor(Comp.CorHex, CorDestaque)
    else
      CorNoMM := $008C7E70;

    if LinhaEstaSoltaNoModo(FCaso, L.Id, FModoSolto) then
    begin
      for P := 0 to 2 do
        PintarRetMini(FCaso.ObterOuCriarPosicaoBlocoSolto(L.Id, PARTES[P]));
    end
    else
    begin
      Pos := FCaso.ObterOuCriarPosicao(L.Id);
      PintarRetMini(Pos);
    end;
  end;

  RView.Left := Max(FMinimapaRect.Left + 2, Round(ScreenToWorldX(0) * Escala + OX));
  RView.Top := Max(FMinimapaRect.Top + 2, Round(ScreenToWorldY(0) * Escala + OY));
  RView.Right := Min(FMinimapaRect.Right - 2, Round(ScreenToWorldX(Width) * Escala + OX));
  RView.Bottom := Min(FMinimapaRect.Bottom - 2, Round(ScreenToWorldY(Height) * Escala + OY));

  ACanvas.Brush.Style := bsClear;
  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := 2;
  ACanvas.Pen.Color := CorDestaque;
  ACanvas.Rectangle(RView);
end;

procedure TGrafoCanvas.NavegarPeloMinimapa(SX, SY: Integer);
const
  MW = 192;
  MH = 122;
var
  MinX, MinY, MaxX, MaxY, W, H, Escala, OX, OY, WorldX, WorldY: Double;
begin
  if (FCaso = nil) or (FCaso.Linhas.Count = 0) then Exit;
  CalcularLimitesGrafo(FCaso, MinX, MinY, MaxX, MaxY, FModoSolto);
  MinX := MinX - 60; MinY := MinY - 60;
  MaxX := MaxX + 60; MaxY := MaxY + 60;
  W := Max(200.0, MaxX - MinX);
  H := Max(150.0, MaxY - MinY);

  Escala := Min((MW - 16.0) / W, (MH - 16.0) / H);
  OX := FMinimapaRect.Left + (MW - W * Escala) * 0.5 - MinX * Escala;
  OY := FMinimapaRect.Top + (MH - H * Escala) * 0.5 - MinY * Escala;

  WorldX := (SX - OX) / Escala;
  WorldY := (SY - OY) / Escala;

  FOffsetX := Width * 0.5 - WorldX * FZoom;
  FOffsetY := Height * 0.5 - WorldY * FZoom;
  Invalidate;
end;

procedure TGrafoCanvas.Paint;
var
  OrigPos, AlvoPos: TPosicaoNo;
  SX, SY, C1X, C1Y, C2X, C2Y, EX, EY, DistCtrl: Double;
  InfoTxt, ModoTxt: string;
  CorPreview: TColor;
begin
  GarantirRotasCache;
  RenderizarGrafoEmCanvasComCache(
    Canvas, FCaso, FOffsetX, FOffsetY, FZoom,
    FTemaEscuro, True, Width, Height,
    FLinhaSelecionadaId, FChaveSelecionada, FConexaoOrigemId, FConexaoDestinoId,
    FTextoFiltro, FFiltroComportamentoId, FFiltroFase,
    FModoSolto, True, FTamanhoFonteBase, FNoAlvoConexaoId,
    FRoteamentoOrtogonal, FNoHoverId, FRotasCache, True
  );

  DesenharAlcasSetaSelecionada(Canvas);

  if (FConectando or FModoLigarClique) and (FCaso <> nil) then
  begin
    OrigPos := ObterPosicaoSaidaNoGrafo(FCaso, FConectandoOrigemId, FModoSolto);
    if OrigPos <> nil then
    begin
      SX := OrigPos.X + OrigPos.Largura;
      SY := OrigPos.Y + OrigPos.Altura * 0.5;
      if FNoAlvoConexaoId <> '' then
      begin
        AlvoPos := ObterPosicaoEntradaNoGrafo(FCaso, FNoAlvoConexaoId, FModoSolto);
        if AlvoPos <> nil then
        begin
          EX := AlvoPos.X;
          EY := AlvoPos.Y + AlvoPos.Altura * 0.5;
        end
        else
        begin
          EX := ScreenToWorldX(FMouseAtualX);
          EY := ScreenToWorldY(FMouseAtualY);
        end;
        if FTemaEscuro then CorPreview := $004CD322 else CorPreview := $00329E14;
      end
      else
      begin
        EX := ScreenToWorldX(FMouseAtualX);
        EY := ScreenToWorldY(FMouseAtualY);
        CorPreview := $0022C7F7;
      end;

      DistCtrl := Max(45.0, Abs(EX - SX) * 0.42);
      C1X := SX + DistCtrl;
      C1Y := SY;
      C2X := EX - DistCtrl;
      C2Y := EY;

      DesenharSetaBezierAnimada(
        Canvas, SX, SY, C1X, C1Y, C2X, C2Y, EX, EY,
        FOffsetX, FOffsetY, FZoom, CorPreview, 3, FAnimFase
      );
    end;
  end;

  DesenharMinimapa(Canvas);

  Canvas.Brush.Style := bsClear;
  {$IFDEF WINDOWS}
  Canvas.Font.Name := 'Segoe UI';
  {$ELSE}
  Canvas.Font.Name := 'Sans';
  {$ENDIF}
  Canvas.Font.Size := 8;
  Canvas.Font.Style := [];
  if FTemaEscuro then
    Canvas.Font.Color := $00A59A90
  else
    Canvas.Font.Color := $0070655B;

  if FModoLigarClique then
    InfoTxt := 'Modo Ligar: clique no nó de destino para criar a seta (Esc ou botão direito para cancelar)'
  else
  begin
    if FModoSolto then ModoTxt := 'Solto (A → R → C)' else ModoTxt := 'Cartões';
    InfoTxt := Format('Modo: %s  |  Zoom: %d%%  |  Alça: arrastar seta  |  Duplo clique / botão direito: criar ou editar  |  Del: remover  |  Ctrl+Z/Y',
      [ModoTxt, Round(FZoom * 100)]);
  end;
  Canvas.TextOut(12, Height - 22, InfoTxt);
end;

procedure TGrafoCanvas.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  L, Origem: TLinha;
  Pos: TPosicaoNo;
  ChaveHit, OrigId, DestId: string;
  PtScreen: TPoint;
  IdxCtrl, IdxSeg, IdxRota: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  SetFocus;
  FMouseAtualX := X;
  FMouseAtualY := Y;

  // Botão direito durante criação de ligação cancela a operação
  if (Button = mbRight) and (FConectando or FModoLigarClique) then
  begin
    CancelarModoConexao;
    Exit;
  end;

  // Botão direito: abre menu de contexto específico (nó, seta ou fundo)
  if Button = mbRight then
  begin
    if FMostrarMinimapa and PtInRect(FMinimapaRect, Point(X, Y)) then Exit;
    ConstruirMenusContexto;
    PtScreen := ClientToScreen(Point(X, Y));

    Pos := HitTestPosicao(X, Y, L, ChaveHit);
    if (Pos <> nil) and (L <> nil) then
    begin
      FLinhaSelecionadaId := L.Id;
      FChaveSelecionada := ChaveHit;
      FConexaoOrigemId := '';
      FConexaoDestinoId := '';
      if Assigned(FOnSelecionarNo) then
        FOnSelecionarNo(Self, L);
      if LinhaEstaSoltaNoModo(FCaso, L.Id, FModoSolto) then
        FMnuNoReunirSeparar.Caption := 'Reunir linha'
      else
        FMnuNoReunirSeparar.Caption := 'Separar linha';
      Invalidate;
      FPopNo.PopUp(PtScreen.X, PtScreen.Y);
      Exit;
    end;

    if HitTestConexao(X, Y, OrigId, DestId) then
    begin
      FConexaoOrigemId := OrigId;
      FConexaoDestinoId := DestId;
      FLinhaSelecionadaId := '';
      FChaveSelecionada := '';
      if Assigned(FOnSelecionarNo) then
        FOnSelecionarNo(Self, nil);
      IdxRota := BuscarRotaCache(OrigId, DestId);
      if IdxRota >= 0 then
      begin
        FMnuSetaAuto.Enabled := FRotasCache[IdxRota].EhManual;
        if FRotasCache[IdxRota].EhOrtogonal then
          FMnuSetaModo.Caption := 'Usar curva suave nesta seta'
        else
          FMnuSetaModo.Caption := 'Usar trajeto ortogonal nesta seta';
        if LowerCase(Trim(FRotasCache[IdxRota].ZOrdem)) = 'frente' then
        begin
          FMnuSetaFrente.Enabled := False;
          FMnuSetaTras.Enabled := True;
        end
        else
        begin
          FMnuSetaFrente.Enabled := True;
          FMnuSetaTras.Enabled := False;
        end;
      end;
      Invalidate;
      FPopSeta.PopUp(PtScreen.X, PtScreen.Y);
      Exit;
    end;

    FLinhaSelecionadaId := '';
    FChaveSelecionada := '';
    FConexaoOrigemId := '';
    FConexaoDestinoId := '';
    FPopupWorldX := ScreenToWorldX(X);
    FPopupWorldY := ScreenToWorldY(Y);
    if Assigned(FOnSelecionarNo) then
      FOnSelecionarNo(Self, nil);
    Invalidate;
    FPopFundo.PopUp(PtScreen.X, PtScreen.Y);
    Exit;
  end;

  if (Button = mbLeft) and FMostrarMinimapa and PtInRect(FMinimapaRect, Point(X, Y)) then
  begin
    FArrastandoMinimapa := True;
    NavegarPeloMinimapa(X, Y);
    Exit;
  end;

  if (Button = mbMiddle) or ((Button = mbLeft) and (ssAlt in Shift)) then
  begin
    FPanning := True;
    FPanInicioX := X;
    FPanInicioY := Y;
    FPanOffsetInicialX := FOffsetX;
    FPanOffsetInicialY := FOffsetY;
    Cursor := crSizeAll;
    Exit;
  end;

  if Button <> mbLeft then Exit;

  // Modo "Ligar a…" por clique no nó de destino
  if FModoLigarClique then
  begin
    HitTestPosicao(X, Y, L, ChaveHit);
    Origem := nil;
    if FCaso <> nil then
      Origem := FCaso.BuscarLinhaPorId(FConectandoOrigemId);
    CancelarModoConexao;
    if (Origem <> nil) and (L <> nil) and (Origem.Id <> L.Id) then
      ConectarLinhas(Origem, L, True);
    Exit;
  end;

  // 0) Verifica alça de dobra da seta selecionada
  if (FConexaoOrigemId <> '') and (FConexaoDestinoId <> '') and
     HitTestAlcaSeta(X, Y, IdxCtrl, IdxSeg) then
  begin
    FEstadoAntesArrasto := CapturarSnapshot;
    FArrastandoPontoMoveu := False;
    if IdxCtrl >= 0 then
    begin
      FArrastandoPontoIdx := IdxCtrl;
      FInserindoPontoSegIdx := -1;
    end
    else
    begin
      FArrastandoPontoIdx := -1;
      FInserindoPontoSegIdx := IdxSeg;
    end;
    Cursor := crSizeAll;
    Exit;
  end;

  // 1) Verifica alça de conexão
  L := HitTestAlca(X, Y);
  if L <> nil then
  begin
    FConectando := True;
    FConectandoOrigemId := L.Id;
    FNoAlvoConexaoId := '';
    FLinhaSelecionadaId := L.Id;
    FChaveSelecionada := ObterPosicaoSaidaNoGrafo(FCaso, L.Id, FModoSolto).LinhaId;
    FConexaoOrigemId := '';
    FConexaoDestinoId := '';
    Cursor := crCross;
    AtualizarEstadoTimerAnimacao;
    Invalidate;
    Exit;
  end;

  // 2) Verifica clique em cartão ou bloco solto (#A, #R, #C)
  Pos := HitTestPosicao(X, Y, L, ChaveHit);
  if (Pos <> nil) and (L <> nil) then
  begin
    FLinhaSelecionadaId := L.Id;
    FChaveSelecionada := ChaveHit;
    FConexaoOrigemId := '';
    FConexaoDestinoId := '';
    FArrastandoNo := True;
    FNoArrastadoChave := ChaveHit;
    FArrastoMoveu := False;
    FEstadoAntesArrasto := CapturarSnapshot;
    FArrastoOffsetWorldX := ScreenToWorldX(X) - Pos.X;
    FArrastoOffsetWorldY := ScreenToWorldY(Y) - Pos.Y;
    Cursor := crSizeAll;
    if Assigned(FOnSelecionarNo) then
      FOnSelecionarNo(Self, L);
    Invalidate;
    Exit;
  end;

  // 3) Verifica clique em seta de conexão entre linhas
  if HitTestConexao(X, Y, OrigId, DestId) then
  begin
    FConexaoOrigemId := OrigId;
    FConexaoDestinoId := DestId;
    FLinhaSelecionadaId := '';
    FChaveSelecionada := '';
    if Assigned(FOnSelecionarNo) then
      FOnSelecionarNo(Self, nil);
    Invalidate;
    Exit;
  end;

  // 4) Fundo vazio: inicia pan
  FLinhaSelecionadaId := '';
  FChaveSelecionada := '';
  FConexaoOrigemId := '';
  FConexaoDestinoId := '';
  FPanning := True;
  FPanInicioX := X;
  FPanInicioY := Y;
  FPanOffsetInicialX := FOffsetX;
  FPanOffsetInicialY := FOffsetY;
  Cursor := crSizeAll;
  if Assigned(FOnSelecionarNo) then
    FOnSelecionarNo(Self, nil);
  Invalidate;
end;

procedure TGrafoCanvas.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Pos: TPosicaoNo;
  LHit, OrigL: TLinha;
  LV: TLigacaoVisual;
  ChaveHit, OrigHit, DestHit, NovoHoverId: string;
  NovoX, NovoY: Double;
  IdxCtrl, IdxSeg, K: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  FMouseAtualX := X;
  FMouseAtualY := Y;

  if FArrastandoMinimapa then
  begin
    NavegarPeloMinimapa(X, Y);
    Exit;
  end;

  if FConectando or FModoLigarClique then
  begin
    LHit := nil;
    HitTestPosicao(X, Y, LHit, ChaveHit);
    if (LHit <> nil) and (LHit.Id <> FConectandoOrigemId) then
      FNoAlvoConexaoId := LHit.Id
    else
      FNoAlvoConexaoId := '';
    Invalidate;
    Exit;
  end;

  if (FArrastandoPontoIdx >= 0) or (FInserindoPontoSegIdx >= 0) then
  begin
    if (FCaso <> nil) and (FConexaoOrigemId <> '') and (FConexaoDestinoId <> '') then
    begin
      OrigL := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
      if OrigL <> nil then
      begin
        NovoX := ScreenToWorldX(X);
        NovoY := ScreenToWorldY(Y);
        if FSnapGrade and (FTamanhoGrade > 1) then
        begin
          NovoX := Round(NovoX / (FTamanhoGrade * 0.5)) * (FTamanhoGrade * 0.5);
          NovoY := Round(NovoY / (FTamanhoGrade * 0.5)) * (FTamanhoGrade * 0.5);
        end;
        LV := OrigL.ObterOuCriarLigacaoVisual(FConexaoDestinoId);
        if FInserindoPontoSegIdx >= 0 then
        begin
          SetLength(LV.Pontos, Length(LV.Pontos) + 1);
          for K := High(LV.Pontos) downto FInserindoPontoSegIdx + 1 do
            LV.Pontos[K] := LV.Pontos[K - 1];
          FArrastandoPontoIdx := EnsureRange(FInserindoPontoSegIdx, 0, High(LV.Pontos));
          FInserindoPontoSegIdx := -1;
        end;
        if (FArrastandoPontoIdx >= 0) and (FArrastandoPontoIdx < Length(LV.Pontos)) then
        begin
          LV.Pontos[FArrastandoPontoIdx].X := NovoX;
          LV.Pontos[FArrastandoPontoIdx].Y := NovoY;
          FArrastandoPontoMoveu := True;
          InvalidarRotas;
          Invalidate;
        end;
      end;
    end;
    Exit;
  end;

  if FArrastandoNo and (FCaso <> nil) then
  begin
    Pos := FCaso.BuscarPosicaoPorLinhaId(FNoArrastadoChave);
    if Pos <> nil then
    begin
      NovoX := ScreenToWorldX(X) - FArrastoOffsetWorldX;
      NovoY := ScreenToWorldY(Y) - FArrastoOffsetWorldY;
      if FSnapGrade and (FTamanhoGrade > 1) then
      begin
        NovoX := Round(NovoX / FTamanhoGrade) * FTamanhoGrade;
        NovoY := Round(NovoY / FTamanhoGrade) * FTamanhoGrade;
      end;
      if (Abs(NovoX - Pos.X) > 0.5) or (Abs(NovoY - Pos.Y) > 0.5) then
      begin
        Pos.X := NovoX;
        Pos.Y := NovoY;
        FArrastoMoveu := True;
        InvalidarRotas;
        Invalidate;
      end;
    end;
    Exit;
  end;

  if FPanning then
  begin
    FOffsetX := FPanOffsetInicialX + (X - FPanInicioX);
    FOffsetY := FPanOffsetInicialY + (Y - FPanInicioY);
    Invalidate;
    Exit;
  end;

  if HitTestAlca(X, Y) <> nil then
    Cursor := crCross
  else if (FConexaoOrigemId <> '') and (FConexaoDestinoId <> '') and
          HitTestAlcaSeta(X, Y, IdxCtrl, IdxSeg) then
    Cursor := crSizeAll
  else if HitTestPosicao(X, Y, LHit, ChaveHit) <> nil then
  begin
    Cursor := crHandPoint;
    if LHit <> nil then NovoHoverId := LHit.Id else NovoHoverId := '';
    if NovoHoverId <> FNoHoverId then
    begin
      FNoHoverId := NovoHoverId;
      Invalidate;
    end;
    Exit;
  end
  else if HitTestConexao(X, Y, OrigHit, DestHit) then
    Cursor := crHandPoint
  else
    Cursor := crDefault;

  if FNoHoverId <> '' then
  begin
    FNoHoverId := '';
    Invalidate;
  end;
end;

procedure TGrafoCanvas.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Alvo, Origem: TLinha;
  ChaveHit, OrigemIdSalvo: string;
begin
  inherited MouseUp(Button, Shift, X, Y);

  if FArrastandoMinimapa then
  begin
    FArrastandoMinimapa := False;
    Exit;
  end;

  if FConectando then
  begin
    OrigemIdSalvo := FConectandoOrigemId;
    CancelarModoConexao;
    if FCaso <> nil then
    begin
      Alvo := nil;
      HitTestPosicao(X, Y, Alvo, ChaveHit);
      Origem := FCaso.BuscarLinhaPorId(OrigemIdSalvo);
      if (Origem <> nil) and (Alvo <> nil) and (Origem.Id <> Alvo.Id) then
        ConectarLinhas(Origem, Alvo, True);
    end;
    Invalidate;
    Exit;
  end;

  if (FArrastandoPontoIdx >= 0) or (FInserindoPontoSegIdx >= 0) then
  begin
    FArrastandoPontoIdx := -1;
    FInserindoPontoSegIdx := -1;
    Cursor := crDefault;
    if FArrastandoPontoMoveu then
    begin
      RegistrarUndoSnapshot(FEstadoAntesArrasto);
      DispararAlterado;
    end;
    FArrastandoPontoMoveu := False;
    FEstadoAntesArrasto := '';
    Exit;
  end;

  if FArrastandoNo then
  begin
    FArrastandoNo := False;
    Cursor := crDefault;
    if FArrastoMoveu then
    begin
      FModoOrganizacao := mogLivre;
      RegistrarUndoSnapshot(FEstadoAntesArrasto);
      DispararAlterado;
    end;
    FNoArrastadoChave := '';
    FEstadoAntesArrasto := '';
    Exit;
  end;

  if FPanning then
  begin
    FPanning := False;
    Cursor := crDefault;
  end;
end;

procedure TGrafoCanvas.DblClick;
var
  L, OrigL: TLinha;
  LV: TLigacaoVisual;
  ChaveHit, OrigId, DestId, SnapAnt: string;
  IdxCtrl, IdxSeg, K: Integer;
begin
  inherited DblClick;
  FPanning := False;
  FArrastandoNo := False;
  FArrastandoPontoIdx := -1;
  FInserindoPontoSegIdx := -1;
  Cursor := crDefault;
  if FCaso = nil then Exit;
  if FConectando or FModoLigarClique then Exit;

  if FMostrarMinimapa and PtInRect(FMinimapaRect, Point(FMouseAtualX, FMouseAtualY)) then
    Exit;

  if (FConexaoOrigemId <> '') and (FConexaoDestinoId <> '') and
     HitTestAlcaSeta(FMouseAtualX, FMouseAtualY, IdxCtrl, IdxSeg) and
     (IdxCtrl >= 0) then
  begin
    OrigL := FCaso.BuscarLinhaPorId(FConexaoOrigemId);
    if OrigL <> nil then
    begin
      LV := OrigL.BuscarLigacaoVisual(FConexaoDestinoId);
      if (LV <> nil) and (IdxCtrl < Length(LV.Pontos)) then
      begin
        SnapAnt := CapturarSnapshot;
        for K := IdxCtrl to High(LV.Pontos) - 1 do
          LV.Pontos[K] := LV.Pontos[K + 1];
        SetLength(LV.Pontos, Length(LV.Pontos) - 1);
        OrigL.LimparLigacaoVisualSePadrao(FConexaoDestinoId);
        InvalidarRotas;
        RegistrarUndoSnapshot(SnapAnt);
        Invalidate;
        DispararAlterado;
        Exit;
      end;
    end;
  end;

  if HitTestPosicao(FMouseAtualX, FMouseAtualY, L, ChaveHit) <> nil then
  begin
    FLinhaSelecionadaId := L.Id;
    FChaveSelecionada := ChaveHit;
    if Assigned(FOnEditarNo) then
      FOnEditarNo(Self, L);
  end
  else if HitTestConexao(FMouseAtualX, FMouseAtualY, OrigId, DestId) then
  begin
    FConexaoOrigemId := OrigId;
    FConexaoDestinoId := DestId;
    if not TrajetoAutomaticoSetaSelecionada then
      Invalidate;
  end
  else
  begin
    if Assigned(FOnCriarNo) then
      FOnCriarNo(Self, ScreenToWorldX(FMouseAtualX), ScreenToWorldY(FMouseAtualY));
  end;
end;

function TGrafoCanvas.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
var
  WX, WY, Fator: Double;
begin
  Result := True;
  WX := ScreenToWorldX(MousePos.X);
  WY := ScreenToWorldY(MousePos.Y);

  if WheelDelta > 0 then
    Fator := 1.12
  else
    Fator := 1.0 / 1.12;

  FZoom := EnsureRange(FZoom * Fator, 0.20, 2.50);
  FOffsetX := MousePos.X - WX * FZoom;
  FOffsetY := MousePos.Y - WY * FZoom;
  Invalidate;
end;

procedure TGrafoCanvas.KeyDown(var Key: Word; Shift: TShiftState);
var
  Orig: TLinha;
  SnapAnt: string;
begin
  inherited KeyDown(Key, Shift);

  if (Key = VK_ESCAPE) and (FConectando or FModoLigarClique) then
  begin
    CancelarModoConexao;
    Key := 0;
    Exit;
  end;

  if (Key = VK_Z) and (ssCtrl in Shift) and (not (ssShift in Shift)) then
  begin
    Desfazer;
    Key := 0;
    Exit;
  end;

  if ((Key = VK_Y) and (ssCtrl in Shift)) or ((Key = VK_Z) and (ssCtrl in Shift) and (ssShift in Shift)) then
  begin
    Refazer;
    Key := 0;
    Exit;
  end;

  if Key = VK_DELETE then
  begin
    if (FCaso <> nil) and (FConexaoOrigemId <> '') and (FConexaoDestinoId <> '') then
    begin
      RemoverConexaoSelecionada;
      Key := 0;
      Exit;
    end;

    if (FCaso <> nil) and (FLinhaSelecionadaId <> '') then
    begin
      Orig := FCaso.BuscarLinhaPorId(FLinhaSelecionadaId);
      if Orig <> nil then
      begin
        if Assigned(FOnExcluirNo) then
          FOnExcluirNo(Self, Orig)
        else
        begin
          SnapAnt := CapturarSnapshot;
          FCaso.RemoverLinhaPorId(Orig.Id);
          RegistrarUndoSnapshot(SnapAnt);
          FLinhaSelecionadaId := '';
          FChaveSelecionada := '';
          Invalidate;
          DispararEstruturaAlterada;
          DispararAlterado;
        end;
      end;
      Key := 0;
    end;
  end;
end;

{ ============================================================================ }
{  ORGANOGRAMA FUNCIONAL (OBM) — Peça 6                                        }
{ ============================================================================ }

function CorTipoNoOrganograma(ATipo: TTipoNoOrganograma; TemaEscuro: Boolean): TColor;
begin
  case ATipo of
    tnoSetor:
      if TemaEscuro then Result := $00D49B54 else Result := $009E6520; // Azul-petróleo institucional
    tnoFuncao:
      if TemaEscuro then Result := $007BBF6A else Result := $003C8233; // Verde-oliva/esmeralda
    tnoAtorExterno:
      if TemaEscuro then Result := $005BA2E6 else Result := $00286EBA; // Âmbar/terracota quente
  else
    if TemaEscuro then Result := $009098A4 else Result := $00606875;
  end;
end;

function CorTipoSetaOrganograma(ATipo: TTipoSetaOrganograma; TemaEscuro: Boolean): TColor;
begin
  case ATipo of
    tsoTrabalho:
      if TemaEscuro then Result := $00E6AE72 else Result := $009C5C1D; // Azul/ardósia forte (sólida)
    tsoInformacao:
      if TemaEscuro then Result := $0068C2B0 else Result := $00737C17; // Verde-petróleo/teal (tracejada)
    tsoSupervisao:
      if TemaEscuro then Result := $00CE84BE else Result := $008C3478; // Roxo/ameixa hierárquico (pontilhada)
  else
    if TemaEscuro then Result := $00C8BFA8 else Result := $005E5448;
  end;
end;

function CorSeloOrganograma(ASelo: TSeloOrganograma; TemaEscuro: Boolean): TColor;
begin
  case ASelo of
    soGargalo:
      if TemaEscuro then Result := $005B5EE8 else Result := $003335CC; // Carmim alerta
    soDuplicacao:
      if TemaEscuro then Result := $003296F2 else Result := $001272D4; // Âmbar/laranja
    soConflito:
      if TemaEscuro then Result := $00C858AB else Result := $009C287A; // Magenta/roxo
  else
    Result := clNone;
  end;
end;

function RotuloSeloOrganogramaCurto(ASelo: TSeloOrganograma): string;
begin
  case ASelo of
    soGargalo: Result := '! Gargalo';
    soDuplicacao: Result := '⇄ Duplicação';
    soConflito: Result := '⚡ Conflito';
  else
    Result := '';
  end;
end;

function EstiloSetaOrganograma(ATipo: TTipoSetaOrganograma): TPenStyle;
begin
  case ATipo of
    tsoTrabalho: Result := psSolid;
    tsoInformacao: Result := psDash;
    tsoSupervisao: Result := psDot;
  else
    Result := psSolid;
  end;
end;

procedure DesenharRetanguloTracejado(
  ACanvas: TCanvas;
  const R: TRect;
  Cor: TColor;
  Espessura: Integer;
  DashLen, GapLen: Double
);
var
  Cantos: array[0..4] of TPoint;
  I: Integer;
  X0, Y0, X1, Y1, SegLen, PosSeg, Passo, Restante, UX, UY: Double;
  EmTraco: Boolean;
begin
  Cantos[0] := Point(R.Left, R.Top);
  Cantos[1] := Point(R.Right, R.Top);
  Cantos[2] := Point(R.Right, R.Bottom);
  Cantos[3] := Point(R.Left, R.Bottom);
  Cantos[4] := Point(R.Left, R.Top);

  ACanvas.Pen.Color := Cor;
  ACanvas.Pen.Width := Max(1, Espessura);
  ACanvas.Pen.Style := psSolid;

  EmTraco := True;
  Restante := DashLen;
  for I := 0 to 3 do
  begin
    X0 := Cantos[I].X;
    Y0 := Cantos[I].Y;
    X1 := Cantos[I + 1].X;
    Y1 := Cantos[I + 1].Y;
    SegLen := Sqrt(Sqr(X1 - X0) + Sqr(Y1 - Y0));
    if SegLen < 0.5 then Continue;
    UX := (X1 - X0) / SegLen;
    UY := (Y1 - Y0) / SegLen;
    PosSeg := 0.0;
    while PosSeg < SegLen do
    begin
      Passo := Min(Restante, SegLen - PosSeg);
      if EmTraco then
        ACanvas.Line(
          Round(X0 + UX * PosSeg),
          Round(Y0 + UY * PosSeg),
          Round(X0 + UX * (PosSeg + Passo)),
          Round(Y0 + UY * (PosSeg + Passo))
        );
      PosSeg := PosSeg + Passo;
      Restante := Restante - Passo;
      if Restante <= 0.01 then
      begin
        EmTraco := not EmTraco;
        if EmTraco then Restante := DashLen else Restante := GapLen;
      end;
    end;
  end;
end;

type
  TOrgRectD = record
    X1, Y1, X2, Y2: Double;
  end;

function OrgSegmentoCruzaRect(const A, B: TPontoLigacao; const R: TOrgRectD): Boolean;
var
  MinX, MaxX, MinY, MaxY: Double;
  T0, T1, DX, DY, P, Q, Ratio: Double;

  function Clip(AP, AQ: Double; var AT0, AT1: Double): Boolean;
  begin
    if Abs(AP) < 1e-9 then
      Exit(AQ >= 0.0);
    Ratio := AQ / AP;
    if AP < 0.0 then
    begin
      if Ratio > AT1 then Exit(False);
      if Ratio > AT0 then AT0 := Ratio;
    end
    else
    begin
      if Ratio < AT0 then Exit(False);
      if Ratio < AT1 then AT1 := Ratio;
    end;
    Result := True;
  end;

begin
  MinX := Min(A.X, B.X);
  MaxX := Max(A.X, B.X);
  MinY := Min(A.Y, B.Y);
  MaxY := Max(A.Y, B.Y);
  if (MaxX < R.X1) or (MinX > R.X2) or (MaxY < R.Y1) or (MinY > R.Y2) then
    Exit(False);

  DX := B.X - A.X;
  DY := B.Y - A.Y;
  T0 := 0.0;
  T1 := 1.0;
  P := -DX; Q := A.X - R.X1; if not Clip(P, Q, T0, T1) then Exit(False);
  P := DX;  Q := R.X2 - A.X; if not Clip(P, Q, T0, T1) then Exit(False);
  P := -DY; Q := A.Y - R.Y1; if not Clip(P, Q, T0, T1) then Exit(False);
  P := DY;  Q := R.Y2 - A.Y; if not Clip(P, Q, T0, T1) then Exit(False);
  Result := T0 <= T1;
end;

function OrgPolilinhaColide(const Pts: TPontosWorld; const Obs: array of TOrgRectD): Boolean;
var
  I, J: Integer;
begin
  Result := False;
  if Length(Pts) < 2 then Exit;
  for I := 0 to Length(Pts) - 2 do
    for J := 0 to High(Obs) do
      if OrgSegmentoCruzaRect(Pts[I], Pts[I + 1], Obs[J]) then
        Exit(True);
end;

function OrgComprimentoPolilinha(const Pts: TPontosWorld): Double;
var
  I: Integer;
begin
  Result := 0.0;
  for I := 0 to Length(Pts) - 2 do
    Result := Result + Sqrt(Sqr(Pts[I + 1].X - Pts[I].X) + Sqr(Pts[I + 1].Y - Pts[I].Y));
end;

procedure CalcularPontosRotaOrganograma(
  Caso: TCaso;
  Aresta: TArestaOrganograma;
  out Pontos: TPontosWorld
);
const
  MARGEM_OBS = 14.0;
var
  Orig, Dest, NoItem: TNoOrganograma;
  Obs: array of TOrgRectD;
  ObsCnt, I, IdxPar, TotalPar: Integer;
  LaneOff, SX, SY, EX, EY, CX1, CY1, CX2, CY2: Double;
  MinGlobX, MaxGlobX, MinGlobY, MaxGlobY: Double;
  Way: array of TPontoLigacao;
  Cand, Melhor: TPontosWorld;
  MelhorLen, CandLen: Double;
  AchouLivre, FluxoVertical: Boolean;
  MidX, MidY, CanalX, CanalY, TentRaio: Double;

  procedure TestarWaypoints(const W: array of TPontoLigacao);
  var
    K: Integer;
    Raw, Suave: TPontosWorld;
    Len: Double;
  begin
    SetLength(Raw, Length(W));
    for K := 0 to High(W) do
      Raw[K] := W[K];
    if OrgPolilinhaColide(Raw, Obs) then Exit;

    TentRaio := 14.0;
    Suave := SuavizarPolilinhaOrtogonal(Raw, TentRaio, 4);
    if OrgPolilinhaColide(Suave, Obs) then
    begin
      Suave := SuavizarPolilinhaOrtogonal(Raw, 6.0, 3);
      if OrgPolilinhaColide(Suave, Obs) then
        Suave := Raw;
    end;

    Len := OrgComprimentoPolilinha(Suave);
    if (not AchouLivre) or (Len < MelhorLen) then
    begin
      AchouLivre := True;
      MelhorLen := Len;
      Melhor := Suave;
    end;
  end;

begin
  SetLength(Pontos, 0);
  if (Caso = nil) or (Aresta = nil) then Exit;
  Orig := Caso.Organograma.BuscarNoPorId(Aresta.OrigemId);
  Dest := Caso.Organograma.BuscarNoPorId(Aresta.DestinoId);
  if (Orig = nil) or (Dest = nil) then Exit;

  // Offset determinístico quando existem múltiplas arestas entre o mesmo par de nós
  IdxPar := 0;
  TotalPar := 0;
  for I := 0 to Caso.Organograma.Arestas.Count - 1 do
  begin
    if ((Caso.Organograma.Arestas[I].OrigemId = Aresta.OrigemId) and
        (Caso.Organograma.Arestas[I].DestinoId = Aresta.DestinoId)) or
       ((Caso.Organograma.Arestas[I].OrigemId = Aresta.DestinoId) and
        (Caso.Organograma.Arestas[I].DestinoId = Aresta.OrigemId)) then
    begin
      if Caso.Organograma.Arestas[I].Id = Aresta.Id then
        IdxPar := TotalPar;
      Inc(TotalPar);
    end;
  end;
  if TotalPar > 1 then
    LaneOff := (IdxPar - (TotalPar - 1) * 0.5) * 20.0
  else
    LaneOff := 0.0;

  // Coleta obstáculos (todos os nós exceto origem e destino) e limites globais
  SetLength(Obs, Caso.Organograma.Nos.Count);
  ObsCnt := 0;
  MinGlobX := Min(Orig.X, Dest.X);
  MaxGlobX := Max(Orig.X + Orig.Largura, Dest.X + Dest.Largura);
  MinGlobY := Min(Orig.Y, Dest.Y);
  MaxGlobY := Max(Orig.Y + Orig.Altura, Dest.Y + Dest.Altura);

  for I := 0 to Caso.Organograma.Nos.Count - 1 do
  begin
    NoItem := Caso.Organograma.Nos[I];
    MinGlobX := Min(MinGlobX, NoItem.X);
    MaxGlobX := Max(MaxGlobX, NoItem.X + NoItem.Largura);
    MinGlobY := Min(MinGlobY, NoItem.Y);
    MaxGlobY := Max(MaxGlobY, NoItem.Y + NoItem.Altura);
    if (NoItem.Id = Orig.Id) or (NoItem.Id = Dest.Id) then Continue;
    Obs[ObsCnt].X1 := NoItem.X - MARGEM_OBS;
    Obs[ObsCnt].Y1 := NoItem.Y - MARGEM_OBS;
    Obs[ObsCnt].X2 := NoItem.X + NoItem.Largura + MARGEM_OBS;
    Obs[ObsCnt].Y2 := NoItem.Y + NoItem.Altura + MARGEM_OBS;
    Inc(ObsCnt);
  end;
  SetLength(Obs, ObsCnt);

  // Auto-laço (mesmo nó): alça compacta no canto superior direito
  if Orig.Id = Dest.Id then
  begin
    SetLength(Way, 5);
    Way[0].X := Orig.X + Orig.Largura;
    Way[0].Y := Orig.Y + Orig.Altura * 0.35;
    Way[1].X := Orig.X + Orig.Largura + 34.0;
    Way[1].Y := Way[0].Y;
    Way[2].X := Way[1].X;
    Way[2].Y := Orig.Y - 26.0;
    Way[3].X := Orig.X + Orig.Largura * 0.72;
    Way[3].Y := Way[2].Y;
    Way[4].X := Way[3].X;
    Way[4].Y := Orig.Y;
    Pontos := SuavizarPolilinhaOrtogonal(Way, 10.0, 4);
    Exit;
  end;

  CX1 := Orig.X + Orig.Largura * 0.5;
  CY1 := Orig.Y + Orig.Altura * 0.5;
  CX2 := Dest.X + Dest.Largura * 0.5;
  CY2 := Dest.Y + Dest.Altura * 0.5;

  // Decide orientação principal: hierárquica (Top->Bottom) ou fluxo horizontal (Left<->Right)
  FluxoVertical := (Dest.Y >= Orig.Y + Orig.Altura + 18.0) or
                   ((Aresta.TipoSeta = tsoSupervisao) and (Dest.Y > Orig.Y + Orig.Altura * 0.45));

  AchouLivre := False;
  MelhorLen := 1e18;
  SetLength(Melhor, 0);

  if FluxoVertical then
  begin
    SX := EnsureRange(CX1 + LaneOff, Orig.X + 18.0, Orig.X + Orig.Largura - 18.0);
    SY := Orig.Y + Orig.Altura;
    EX := EnsureRange(CX2 + LaneOff, Dest.X + 18.0, Dest.X + Dest.Largura - 18.0);
    EY := Dest.Y;

    // 1. Caminho ortogonal padrão Top->Bottom
    MidY := (SY + EY) * 0.5 + LaneOff * 0.4;
    SetLength(Way, 4);
    Way[0].X := SX; Way[0].Y := SY;
    Way[1].X := SX; Way[1].Y := MidY;
    Way[2].X := EX; Way[2].Y := MidY;
    Way[3].X := EX; Way[3].Y := EY;
    TestarWaypoints(Way);

    // 2. Canais alternativos horizontais próximos à origem ou destino
    if not AchouLivre then
    begin
      MidY := SY + 24.0 + Abs(LaneOff) * 0.5;
      Way[1].Y := MidY;
      Way[2].Y := MidY;
      TestarWaypoints(Way);

      MidY := EY - 24.0 - Abs(LaneOff) * 0.5;
      Way[1].Y := MidY;
      Way[2].Y := MidY;
      TestarWaypoints(Way);
    end;

    // 3. Desvio por canais laterais livres (direita e esquerda globais + intermediários)
    if not AchouLivre then
    begin
      SetLength(Way, 6);
      Way[0].X := SX; Way[0].Y := SY;
      Way[1].X := SX; Way[1].Y := SY + 22.0;
      Way[4].X := EX; Way[4].Y := EY - 22.0;
      Way[5].X := EX; Way[5].Y := EY;

      // Canal à direita global
      CanalX := MaxGlobX + 34.0 + Abs(LaneOff);
      Way[2].X := CanalX; Way[2].Y := Way[1].Y;
      Way[3].X := CanalX; Way[3].Y := Way[4].Y;
      TestarWaypoints(Way);

      // Canal à esquerda global
      CanalX := MinGlobX - 34.0 - Abs(LaneOff);
      Way[2].X := CanalX; Way[2].Y := Way[1].Y;
      Way[3].X := CanalX; Way[3].Y := Way[4].Y;
      TestarWaypoints(Way);

      // Canais intermediários ao lado de cada obstáculo
      for I := 0 to High(Obs) do
      begin
        CanalX := Obs[I].X2 + 12.0;
        Way[2].X := CanalX; Way[2].Y := Way[1].Y;
        Way[3].X := CanalX; Way[3].Y := Way[4].Y;
        TestarWaypoints(Way);

        CanalX := Obs[I].X1 - 12.0;
        Way[2].X := CanalX; Way[2].Y := Way[1].Y;
        Way[3].X := CanalX; Way[3].Y := Way[4].Y;
        TestarWaypoints(Way);
      end;
    end;
  end
  else
  begin
    // Fluxo horizontal ou retorno para cima
    if CX2 >= CX1 then
    begin
      SX := Orig.X + Orig.Largura;
      SY := EnsureRange(CY1 + LaneOff, Orig.Y + 18.0, Orig.Y + Orig.Altura - 18.0);
      EX := Dest.X;
      EY := EnsureRange(CY2 + LaneOff, Dest.Y + 18.0, Dest.Y + Dest.Altura - 18.0);
    end
    else
    begin
      SX := Orig.X;
      SY := EnsureRange(CY1 + LaneOff, Orig.Y + 18.0, Orig.Y + Orig.Altura - 18.0);
      EX := Dest.X + Dest.Largura;
      EY := EnsureRange(CY2 + LaneOff, Dest.Y + 18.0, Dest.Y + Dest.Altura - 18.0);
    end;

    // 1. Caminho Z horizontal se houver espaço horizontal livre
    if ((CX2 >= CX1) and (EX >= SX + 14.0)) or ((CX2 < CX1) and (SX >= EX + 14.0)) then
    begin
      MidX := (SX + EX) * 0.5 + LaneOff * 0.35;
      SetLength(Way, 4);
      Way[0].X := SX;   Way[0].Y := SY;
      Way[1].X := MidX; Way[1].Y := SY;
      Way[2].X := MidX; Way[2].Y := EY;
      Way[3].X := EX;   Way[3].Y := EY;
      TestarWaypoints(Way);
    end;

    // 2. Desvio por canais horizontais (acima/abaixo dos nós ou entre faixas)
    if not AchouLivre then
    begin
      SetLength(Way, 6);
      Way[0].X := SX; Way[0].Y := SY;
      if CX2 >= CX1 then
      begin
        Way[1].X := SX + 26.0;
        Way[4].X := EX - 26.0;
      end
      else
      begin
        Way[1].X := SX - 26.0;
        Way[4].X := EX + 26.0;
      end;
      Way[1].Y := SY;
      Way[4].Y := EY;
      Way[5].X := EX; Way[5].Y := EY;

      // Acima global
      CanalY := MinGlobY - 34.0 - Abs(LaneOff);
      Way[2].X := Way[1].X; Way[2].Y := CanalY;
      Way[3].X := Way[4].X; Way[3].Y := CanalY;
      TestarWaypoints(Way);

      // Abaixo global
      CanalY := MaxGlobY + 34.0 + Abs(LaneOff);
      Way[2].X := Way[1].X; Way[2].Y := CanalY;
      Way[3].X := Way[4].X; Way[3].Y := CanalY;
      TestarWaypoints(Way);

      // Canais intermediários acima/abaixo de obstáculos
      for I := 0 to High(Obs) do
      begin
        CanalY := Obs[I].Y1 - 12.0;
        Way[2].X := Way[1].X; Way[2].Y := CanalY;
        Way[3].X := Way[4].X; Way[3].Y := CanalY;
        TestarWaypoints(Way);

        CanalY := Obs[I].Y2 + 12.0;
        Way[2].X := Way[1].X; Way[2].Y := CanalY;
        Way[3].X := Way[4].X; Way[3].Y := CanalY;
        TestarWaypoints(Way);
      end;
    end;
  end;

  if AchouLivre then
    Pontos := Melhor
  else
  begin
    // Fallback garantido: canal externo livre acima do diagrama
    SetLength(Cand, 6);
    Cand[0].X := SX; Cand[0].Y := SY;
    if FluxoVertical then
    begin
      Cand[1].X := SX; Cand[1].Y := SY + 22.0;
      Cand[2].X := MaxGlobX + 42.0 + Abs(LaneOff); Cand[2].Y := SY + 22.0;
      Cand[3].X := Cand[2].X; Cand[3].Y := EY - 22.0;
      Cand[4].X := EX; Cand[4].Y := EY - 22.0;
    end
    else
    begin
      Cand[1].X := SX + IfThen(CX2 >= CX1, 26.0, -26.0); Cand[1].Y := SY;
      Cand[2].X := Cand[1].X; Cand[2].Y := MinGlobY - 40.0 - Abs(LaneOff);
      Cand[3].X := EX + IfThen(CX2 >= CX1, -26.0, 26.0); Cand[3].Y := Cand[2].Y;
      Cand[4].X := Cand[3].X; Cand[4].Y := EY;
    end;
    Cand[5].X := EX; Cand[5].Y := EY;
    CandLen := OrgComprimentoPolilinha(Cand);
    if CandLen > 1.0 then
      Pontos := SuavizarPolilinhaOrtogonal(Cand, 12.0, 4)
    else
      Pontos := Cand;
  end;
end;

function OrganizarOrganogramaEmCamadas(Caso: TCaso): Boolean;
type
  TIntArr = array of Integer;
var
  N, I, J, R, U, V, IdxOrig, IdxDest, MaxRank, Pass, K, PosIns, KeyIdx: Integer;
  CabecaFila, CaudaFila, QtdConectados, QtdIsolados, ColsIsol, ColIdx, RowIdx: Integer;
  AdjOut, AdjIn, DAGOut, DAGIn, CamadaNos: array of TIntArr;
  Estado: array of Byte;
  TemAresta: array of Boolean;
  Rank, InDeg, Fila, PosNaCamada: array of Integer;
  Baricentro: array of Double;
  MapaIdx: TStringList;
  NoItem: TNoOrganograma;
  ArestaItem: TArestaOrganograma;
  GapX, GapY, LargCamada, AltMaxCamada, CursorX, CursorY, MaxLargTotal, SomaBari, KeyBari: Double;

  procedure AddIntUnico(var Arr: TIntArr; Val: Integer);
  var
    M, Tam: Integer;
  begin
    Tam := Length(Arr);
    for M := 0 to Tam - 1 do
      if Arr[M] = Val then Exit;
    SetLength(Arr, Tam + 1);
    Arr[Tam] := Val;
  end;

  procedure DfsQuebraCiclo(NoIdx: Integer);
  var
    M, Viz: Integer;
  begin
    Estado[NoIdx] := 1;
    for M := 0 to High(AdjOut[NoIdx]) do
    begin
      Viz := AdjOut[NoIdx][M];
      if Estado[Viz] = 1 then
        Continue; // ciclo/retorno ignorado no DAG de camadas
      AddIntUnico(DAGOut[NoIdx], Viz);
      AddIntUnico(DAGIn[Viz], NoIdx);
      if Estado[Viz] = 0 then
        DfsQuebraCiclo(Viz);
    end;
    Estado[NoIdx] := 2;
  end;

begin
  Result := False;
  if (Caso = nil) or (Caso.Organograma = nil) or (Caso.Organograma.Nos.Count = 0) then
    Exit;

  N := Caso.Organograma.Nos.Count;
  SetLength(AdjOut, N);
  SetLength(AdjIn, N);
  SetLength(DAGOut, N);
  SetLength(DAGIn, N);
  SetLength(Estado, N);
  SetLength(TemAresta, N);
  SetLength(Rank, N);
  SetLength(InDeg, N);
  SetLength(Fila, N);
  SetLength(PosNaCamada, N);
  SetLength(Baricentro, N);

  MapaIdx := TStringList.Create;
  try
    MapaIdx.CaseSensitive := True;
    MapaIdx.Capacity := N;
    for I := 0 to N - 1 do
    begin
      NoItem := Caso.Organograma.Nos[I];
      if NoItem.Largura < 120 then NoItem.Largura := LARGURA_NO_ORGANOGRAMA;
      if NoItem.Altura < 64 then NoItem.Altura := ALTURA_NO_ORGANOGRAMA;
      MapaIdx.AddObject(NoItem.Id, TObject(PtrInt(I)));
    end;
    MapaIdx.Sorted := True;

    // 1. Constrói adjacência (supervisão primeiro para manter hierarquia natural no topo)
    for Pass := 0 to 1 do
      for I := 0 to Caso.Organograma.Arestas.Count - 1 do
      begin
        ArestaItem := Caso.Organograma.Arestas[I];
        if (Pass = 0) and (ArestaItem.TipoSeta <> tsoSupervisao) then Continue;
        if (Pass = 1) and (ArestaItem.TipoSeta = tsoSupervisao) then Continue;
        IdxOrig := MapaIdx.IndexOf(ArestaItem.OrigemId);
        IdxDest := MapaIdx.IndexOf(ArestaItem.DestinoId);
        if (IdxOrig < 0) or (IdxDest < 0) then Continue;
        U := PtrInt(MapaIdx.Objects[IdxOrig]);
        V := PtrInt(MapaIdx.Objects[IdxDest]);
        if U = V then Continue;
        AddIntUnico(AdjOut[U], V);
        AddIntUnico(AdjIn[V], U);
        TemAresta[U] := True;
        TemAresta[V] := True;
      end;
  finally
    MapaIdx.Free;
  end;

  // 2. Quebra ciclos via DFS (priorizando fontes naturais e setores no topo)
  QtdConectados := 0;
  for I := 0 to N - 1 do
    if TemAresta[I] then Inc(QtdConectados);

  for Pass := 0 to 2 do
    for I := 0 to N - 1 do
    begin
      if (not TemAresta[I]) or (Estado[I] <> 0) then Continue;
      if (Pass = 0) and ((Length(AdjIn[I]) <> 0) or (Caso.Organograma.Nos[I].TipoNo <> tnoSetor)) then Continue;
      if (Pass = 1) and (Length(AdjIn[I]) <> 0) then Continue;
      DfsQuebraCiclo(I);
    end;

  // 3. Atribui camadas (ranks) via ordenação topológica no DAG
  CabecaFila := 0;
  CaudaFila := 0;
  for I := 0 to N - 1 do
  begin
    Rank[I] := 0;
    InDeg[I] := Length(DAGIn[I]);
    if TemAresta[I] and (InDeg[I] = 0) then
    begin
      Fila[CaudaFila] := I;
      Inc(CaudaFila);
    end;
  end;

  while CabecaFila < CaudaFila do
  begin
    U := Fila[CabecaFila];
    Inc(CabecaFila);
    for K := 0 to High(DAGOut[U]) do
    begin
      V := DAGOut[U][K];
      if Rank[V] < Rank[U] + 1 then
        Rank[V] := Rank[U] + 1;
      Dec(InDeg[V]);
      if InDeg[V] = 0 then
      begin
        Fila[CaudaFila] := V;
        Inc(CaudaFila);
      end;
    end;
  end;

  MaxRank := -1;
  for I := 0 to N - 1 do
    if TemAresta[I] and (Rank[I] > MaxRank) then
      MaxRank := Rank[I];

  // 4. Agrupa por camada e reduz cruzamentos por baricentro (4 passadas ida/volta)
  GapX := 72.0;
  GapY := 86.0;
  CursorY := 60.0;
  MaxLargTotal := 0.0;

  if MaxRank >= 0 then
  begin
    SetLength(CamadaNos, MaxRank + 1);
    for I := 0 to N - 1 do
      if TemAresta[I] then
        AddIntUnico(CamadaNos[Rank[I]], I);

    for R := 0 to MaxRank do
      for J := 0 to High(CamadaNos[R]) do
        PosNaCamada[CamadaNos[R][J]] := J;

    for Pass := 0 to 3 do
    begin
      if (Pass mod 2) = 0 then
      begin
        for R := 1 to MaxRank do
        begin
          for J := 0 to High(CamadaNos[R]) do
          begin
            U := CamadaNos[R][J];
            if Length(DAGIn[U]) > 0 then
            begin
              SomaBari := 0.0;
              for K := 0 to High(DAGIn[U]) do
                SomaBari := SomaBari + PosNaCamada[DAGIn[U][K]];
              Baricentro[U] := SomaBari / Length(DAGIn[U]);
            end
            else
              Baricentro[U] := J;
          end;
          for J := 1 to High(CamadaNos[R]) do
          begin
            KeyIdx := CamadaNos[R][J];
            KeyBari := Baricentro[KeyIdx];
            PosIns := J - 1;
            while (PosIns >= 0) and (Baricentro[CamadaNos[R][PosIns]] > KeyBari) do
            begin
              CamadaNos[R][PosIns + 1] := CamadaNos[R][PosIns];
              Dec(PosIns);
            end;
            CamadaNos[R][PosIns + 1] := KeyIdx;
          end;
          for J := 0 to High(CamadaNos[R]) do
            PosNaCamada[CamadaNos[R][J]] := J;
        end;
      end
      else
      begin
        for R := MaxRank - 1 downto 0 do
        begin
          for J := 0 to High(CamadaNos[R]) do
          begin
            U := CamadaNos[R][J];
            if Length(DAGOut[U]) > 0 then
            begin
              SomaBari := 0.0;
              for K := 0 to High(DAGOut[U]) do
                SomaBari := SomaBari + PosNaCamada[DAGOut[U][K]];
              Baricentro[U] := SomaBari / Length(DAGOut[U]);
            end
            else
              Baricentro[U] := J;
          end;
          for J := 1 to High(CamadaNos[R]) do
          begin
            KeyIdx := CamadaNos[R][J];
            KeyBari := Baricentro[KeyIdx];
            PosIns := J - 1;
            while (PosIns >= 0) and (Baricentro[CamadaNos[R][PosIns]] > KeyBari) do
            begin
              CamadaNos[R][PosIns + 1] := CamadaNos[R][PosIns];
              Dec(PosIns);
            end;
            CamadaNos[R][PosIns + 1] := KeyIdx;
          end;
          for J := 0 to High(CamadaNos[R]) do
            PosNaCamada[CamadaNos[R][J]] := J;
        end;
      end;
    end;

    // Calcula largura máxima entre todas as camadas para centralização simétrica
    for R := 0 to MaxRank do
    begin
      LargCamada := 0.0;
      for J := 0 to High(CamadaNos[R]) do
      begin
        LargCamada := LargCamada + Caso.Organograma.Nos[CamadaNos[R][J]].Largura;
        if J > 0 then LargCamada := LargCamada + GapX;
      end;
      if LargCamada > MaxLargTotal then
        MaxLargTotal := LargCamada;
    end;

    // 5. Posiciona camadas de cima para baixo (hierarquia + fluxo)
    for R := 0 to MaxRank do
    begin
      LargCamada := 0.0;
      AltMaxCamada := ALTURA_NO_ORGANOGRAMA;
      for J := 0 to High(CamadaNos[R]) do
      begin
        NoItem := Caso.Organograma.Nos[CamadaNos[R][J]];
        LargCamada := LargCamada + NoItem.Largura;
        if J > 0 then LargCamada := LargCamada + GapX;
        if NoItem.Altura > AltMaxCamada then AltMaxCamada := NoItem.Altura;
      end;

      CursorX := 60.0 + (MaxLargTotal - LargCamada) * 0.5;
      for J := 0 to High(CamadaNos[R]) do
      begin
        NoItem := Caso.Organograma.Nos[CamadaNos[R][J]];
        NoItem.X := CursorX;
        NoItem.Y := CursorY + (AltMaxCamada - NoItem.Altura) * 0.5;
        CursorX := CursorX + NoItem.Largura + GapX;
      end;
      CursorY := CursorY + AltMaxCamada + GapY;
    end;
  end;

  // Nós isolados (sem arestas) organizados em grade limpa abaixo das camadas conectadas
  QtdIsolados := N - QtdConectados;
  if QtdIsolados > 0 then
  begin
    if QtdConectados > 0 then
      CursorY := CursorY + 20.0;
    ColsIsol := EnsureRange(Ceil(Sqrt(QtdIsolados)), 1, 4);
    ColIdx := 0;
    RowIdx := 0;
    AltMaxCamada := ALTURA_NO_ORGANOGRAMA;
    CursorX := 60.0;
    for I := 0 to N - 1 do
    begin
      if TemAresta[I] then Continue;
      NoItem := Caso.Organograma.Nos[I];
      if (ColIdx > 0) and (ColIdx >= ColsIsol) then
      begin
        ColIdx := 0;
        Inc(RowIdx);
        CursorX := 60.0;
        CursorY := CursorY + AltMaxCamada + GapY * 0.75;
        AltMaxCamada := ALTURA_NO_ORGANOGRAMA;
      end;
      NoItem.X := CursorX;
      NoItem.Y := CursorY;
      CursorX := CursorX + NoItem.Largura + GapX;
      if NoItem.Altura > AltMaxCamada then AltMaxCamada := NoItem.Altura;
      Inc(ColIdx);
    end;
  end;

  Result := True;
end;

procedure RenderizarOrganogramaEmCanvas(
  ACanvas: TCanvas;
  Caso: TCaso;
  OffsetX, OffsetY, Zoom: Double;
  TemaEscuro: Boolean;
  MostrarGrade: Boolean;
  TamanhoGrade: Integer;
  LarguraPx, AlturaPx: Integer;
  const NoSelId, ArestaSelId, NoHoverId, NoAlvoConexaoId: string;
  TamanhoFonteBase: Integer;
  const CacheRotas: array of TRotaOrganogramaCache;
  UsarCache: Boolean
);
var
  CorFundo, CorGrade, CorCardBg, CorCardBorda, CorTexto, CorTextoSec: TColor;
  CorAcento, CorSeta, CorSelo, CorSelecao: TColor;
  I, SavedDC, X1, Y1, X2, Y2, Raio, AltHeader, Margem, AltLinha, MaxLinhasDesc: Integer;
  GX, GY, PassoGrade: Double;
  No: TNoOrganograma;
  Aresta: TArestaOrganograma;
  Pts: TPontosWorld;
  RCard, RHeader, RCorpo, RSelo: TRect;
  TagTipo, TitLimpo, SeloTxt: string;
  SeloW, SeloH, RaioAlca, AlcaX, AlcaY, Esp: Integer;
  EhSel, EhHover, EhAlvo: Boolean;
  EstiloTraco: TPenStyle;
begin
  if TemaEscuro then
  begin
    CorFundo := $00221C18;
    CorGrade := $00322A24;
    CorCardBg := $002F2721;
    CorCardBorda := $005A4D43;
    CorTexto := $00F5EFE9;
    CorTextoSec := $00BEB3A8;
    CorSelecao := $00F0B866;
  end
  else
  begin
    CorFundo := $00FAF7F4;
    CorGrade := $00EAE3DC;
    CorCardBg := $00FFFFFF;
    CorCardBorda := $00CFC6BC;
    CorTexto := $002A2018;
    CorTextoSec := $006A5E54;
    CorSelecao := $00D86F1D;
  end;

  // Fundo
  ACanvas.Brush.Color := CorFundo;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.FillRect(Rect(0, 0, LarguraPx, AlturaPx));

  // Grade opcional
  if MostrarGrade and (TamanhoGrade >= 8) then
  begin
    PassoGrade := TamanhoGrade * Zoom;
    if PassoGrade >= 8.0 then
    begin
      ACanvas.Pen.Color := CorGrade;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Width := 1;
      GX := OffsetX - Floor(OffsetX / PassoGrade) * PassoGrade;
      while GX < LarguraPx do
      begin
        ACanvas.Line(Round(GX), 0, Round(GX), AlturaPx);
        GX := GX + PassoGrade;
      end;
      GY := OffsetY - Floor(OffsetY / PassoGrade) * PassoGrade;
      while GY < AlturaPx do
      begin
        ACanvas.Line(0, Round(GY), LarguraPx, Round(GY));
        GY := GY + PassoGrade;
      end;
    end;
  end;

  if (Caso = nil) or (Caso.Organograma = nil) then Exit;

  if Caso.Organograma.Nos.Count = 0 then
  begin
    ACanvas.Font.Size := Max(10, TamanhoFonteBase + 1);
    ACanvas.Font.Style := [];
    ACanvas.Font.Color := CorTextoSec;
    ACanvas.Brush.Style := bsClear;
    TitLimpo := 'Organograma vazio — clique em "+ Nó" ou dê duplo clique no fundo para adicionar Setores, Funções ou Atores externos.';
    X1 := Max(20, (LarguraPx - LarguraTextoAC(ACanvas, TitLimpo)) div 2);
    Y1 := Max(30, AlturaPx div 2 - 12);
    ACanvas.TextOut(X1, Y1, TitLimpo);
    Exit;
  end;

  // 1. Arestas (abaixo dos nós)
  for I := 0 to Caso.Organograma.Arestas.Count - 1 do
  begin
    Aresta := Caso.Organograma.Arestas[I];
    if UsarCache and (I <= High(CacheRotas)) and (CacheRotas[I].ArestaId = Aresta.Id) then
      Pts := CacheRotas[I].Pontos
    else
      CalcularPontosRotaOrganograma(Caso, Aresta, Pts);

    if Length(Pts) < 2 then Continue;

    EhSel := (Aresta.Id = ArestaSelId);
    CorSeta := CorTipoSetaOrganograma(Aresta.TipoSeta, TemaEscuro);
    EstiloTraco := EstiloSetaOrganograma(Aresta.TipoSeta);
    if EhSel then
    begin
      CorSeta := CorSelecao;
      Esp := Max(2, Round(3.2 * Zoom));
    end
    else
      Esp := Max(1, Round(2.1 * Zoom));

    DesenharSetaPolilinha(
      ACanvas, Pts, OffsetX, OffsetY, Zoom,
      CorSeta, Esp, Aresta.Rotulo, TemaEscuro, EstiloTraco
    );
  end;

  // 2. Nós (Setor, Função, Ator externo)
  for I := 0 to Caso.Organograma.Nos.Count - 1 do
  begin
    No := Caso.Organograma.Nos[I];
    X1 := Round(No.X * Zoom + OffsetX);
    Y1 := Round(No.Y * Zoom + OffsetY);
    X2 := Round((No.X + No.Largura) * Zoom + OffsetX);
    Y2 := Round((No.Y + No.Altura) * Zoom + OffsetY);
    RCard := Rect(X1, Y1, X2, Y2);

    if (RCard.Right < -40) or (RCard.Left > LarguraPx + 40) or
       (RCard.Bottom < -40) or (RCard.Top > AlturaPx + 40) then
      Continue;

    EhSel := (No.Id = NoSelId);
    EhHover := (No.Id = NoHoverId);
    EhAlvo := (No.Id = NoAlvoConexaoId);

    if Trim(No.CorHex) <> '' then
      CorAcento := HexParaCor(No.CorHex, CorTipoNoOrganograma(No.TipoNo, TemaEscuro))
    else
      CorAcento := CorTipoNoOrganograma(No.TipoNo, TemaEscuro);

    // Sombra suave
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Pen.Style := psClear;
    if TemaEscuro then
      ACanvas.Brush.Color := $0016120F
    else
      ACanvas.Brush.Color := $00E6DFD8;

    case No.TipoNo of
      tnoFuncao: Raio := Max(10, Round(16 * Zoom));
      tnoAtorExterno: Raio := Max(4, Round(8 * Zoom));
    else
      Raio := Max(4, Round(7 * Zoom));
    end;
    ACanvas.RoundRect(RCard.Left + 3, RCard.Top + 4, RCard.Right + 3, RCard.Bottom + 4, Raio, Raio);

    // Corpo do nó diferenciado por TipoNo
    ACanvas.Pen.Style := psSolid;
    if EhAlvo then
    begin
      ACanvas.Pen.Color := $003CA84B;
      ACanvas.Pen.Width := 3;
    end
    else if EhSel then
    begin
      ACanvas.Pen.Color := CorSelecao;
      ACanvas.Pen.Width := 2;
    end
    else if EhHover then
    begin
      ACanvas.Pen.Color := CorAcento;
      ACanvas.Pen.Width := 2;
    end
    else
    begin
      ACanvas.Pen.Color := CorCardBorda;
      ACanvas.Pen.Width := 1;
    end;

    case No.TipoNo of
      tnoSetor:
        begin
          // Retângulo estrutural com cabeçalho sólido institucional
          ACanvas.Brush.Color := CorCardBg;
          ACanvas.RoundRect(RCard.Left, RCard.Top, RCard.Right, RCard.Bottom, Raio, Raio);

          AltHeader := Max(20, Round(28 * Zoom));
          RHeader := Rect(RCard.Left + 1, RCard.Top + 1, RCard.Right - 1, Min(RCard.Bottom - 2, RCard.Top + AltHeader));
          SavedDC := EmpilharClipRect(ACanvas, RHeader);
          try
            ACanvas.Brush.Color := CorAcento;
            ACanvas.Pen.Style := psClear;
            ACanvas.FillRect(RHeader);

            ACanvas.Brush.Style := bsClear;
            ACanvas.Font.Color := clWhite;
            ACanvas.Font.Style := [fsBold];
            ACanvas.Font.Size := Max(7, Round((TamanhoFonteBase - 0.5) * Zoom));
            Margem := Max(5, Round(8 * Zoom));
            TagTipo := Trim(No.Titulo);
            if TagTipo = '' then TagTipo := '(Setor sem título)';
            TitLimpo := TruncarTextoComReticencias(ACanvas, TagTipo, (RHeader.Right - RHeader.Left) - Margem * 2);
            ACanvas.TextOut(RHeader.Left + Margem, RHeader.Top + Max(2, (AltHeader - ACanvas.TextHeight('Ag')) div 2), TitLimpo);
          finally
            RestaurarClipRect(ACanvas, SavedDC);
          end;

          RCorpo := Rect(RCard.Left + 1, RHeader.Bottom + 2, RCard.Right - 1, RCard.Bottom - 2);
          SavedDC := EmpilharClipRect(ACanvas, RCorpo);
          try
            Margem := Max(5, Round(8 * Zoom));
            ACanvas.Brush.Style := bsClear;
            ACanvas.Font.Size := Max(6, Round((TamanhoFonteBase - 2.0) * Zoom));
            ACanvas.Font.Style := [fsBold];
            ACanvas.Font.Color := CorAcento;
            ACanvas.TextOut(RCorpo.Left + Margem, RCorpo.Top + 2, 'SETOR');

            if (Trim(No.Descricao) <> '') and (Zoom >= 0.42) then
            begin
              ACanvas.Font.Size := Max(7, Round((TamanhoFonteBase - 1.2) * Zoom));
              ACanvas.Font.Style := [];
              AltLinha := Max(11, ACanvas.TextHeight('Ag') + 2);
              MaxLinhasDesc := Max(1, (RCorpo.Bottom - (RCorpo.Top + AltLinha + 3)) div AltLinha);
              DesenharTextoQuebrado(
                ACanvas, '', Trim(No.Descricao),
                RCorpo.Left + Margem, RCorpo.Top + AltLinha + 3,
                (RCorpo.Right - RCorpo.Left) - Margem * 2,
                MaxLinhasDesc, AltLinha, CorTextoSec, CorTexto
              );
            end;
          finally
            RestaurarClipRect(ACanvas, SavedDC);
          end;
        end;

      tnoFuncao:
        begin
          // Cartão arredondado (pílula suave) com barra lateral esquerda de acento
          ACanvas.Brush.Color := CorCardBg;
          ACanvas.RoundRect(RCard.Left, RCard.Top, RCard.Right, RCard.Bottom, Raio, Raio);

          SavedDC := EmpilharClipRect(ACanvas, Rect(RCard.Left + 2, RCard.Top + 2, RCard.Right - 2, RCard.Bottom - 2));
          try
            ACanvas.Brush.Color := CorAcento;
            ACanvas.Pen.Style := psClear;
            ACanvas.FillRect(Rect(RCard.Left + 2, RCard.Top + 2, RCard.Left + Max(6, Round(8 * Zoom)), RCard.Bottom - 2));

            Margem := Max(10, Round(14 * Zoom));
            ACanvas.Brush.Style := bsClear;
            ACanvas.Font.Size := Max(6, Round((TamanhoFonteBase - 2.0) * Zoom));
            ACanvas.Font.Style := [fsBold];
            ACanvas.Font.Color := CorAcento;
            ACanvas.TextOut(RCard.Left + Margem, RCard.Top + Max(4, Round(6 * Zoom)), 'FUNÇÃO');

            AltLinha := Max(12, ACanvas.TextHeight('Ag') + 2);
            ACanvas.Font.Size := Max(7, Round((TamanhoFonteBase - 0.3) * Zoom));
            ACanvas.Font.Style := [fsBold];
            ACanvas.Font.Color := CorTexto;
            TagTipo := Trim(No.Titulo);
            if TagTipo = '' then TagTipo := '(Função sem título)';
            TitLimpo := TruncarTextoComReticencias(ACanvas, TagTipo, (RCard.Right - RCard.Left) - Margem - Max(6, Round(8 * Zoom)));
            ACanvas.TextOut(RCard.Left + Margem, RCard.Top + Max(4, Round(6 * Zoom)) + AltLinha, TitLimpo);

            if (Trim(No.Descricao) <> '') and (Zoom >= 0.42) then
            begin
              ACanvas.Font.Size := Max(7, Round((TamanhoFonteBase - 1.2) * Zoom));
              ACanvas.Font.Style := [];
              Y1 := RCard.Top + Max(4, Round(6 * Zoom)) + AltLinha + Max(13, ACanvas.TextHeight('Ag') + 3);
              AltLinha := Max(11, ACanvas.TextHeight('Ag') + 2);
              MaxLinhasDesc := Max(1, (RCard.Bottom - 4 - Y1) div AltLinha);
              DesenharTextoQuebrado(
                ACanvas, '', Trim(No.Descricao),
                RCard.Left + Margem, Y1,
                (RCard.Right - RCard.Left) - Margem - Max(6, Round(8 * Zoom)),
                MaxLinhasDesc, AltLinha, CorTextoSec, CorTextoSec
              );
            end;
          finally
            RestaurarClipRect(ACanvas, SavedDC);
          end;
        end;

      tnoAtorExterno:
        begin
          // Fundo sutilmente tintado + borda tracejada manual (entidade fora da organização)
          if TemaEscuro then
            ACanvas.Brush.Color := MisturarCor(CorCardBg, CorAcento, 0.14)
          else
            ACanvas.Brush.Color := MisturarCor(CorCardBg, CorAcento, 0.08);
          ACanvas.Pen.Style := psClear;
          ACanvas.FillRect(RCard);

          if EhAlvo then
            DesenharRetanguloTracejado(ACanvas, RCard, $003CA84B, 3, Max(5.0, 8.0 * Zoom), Max(3.0, 4.5 * Zoom))
          else if EhSel then
            DesenharRetanguloTracejado(ACanvas, RCard, CorSelecao, 2, Max(5.0, 8.0 * Zoom), Max(3.0, 4.5 * Zoom))
          else
            DesenharRetanguloTracejado(ACanvas, RCard, CorAcento, 2, Max(5.0, 8.0 * Zoom), Max(3.0, 4.5 * Zoom));

          SavedDC := EmpilharClipRect(ACanvas, Rect(RCard.Left + 3, RCard.Top + 3, RCard.Right - 3, RCard.Bottom - 3));
          try
            Margem := Max(6, Round(9 * Zoom));
            ACanvas.Brush.Style := bsClear;
            ACanvas.Font.Size := Max(6, Round((TamanhoFonteBase - 2.0) * Zoom));
            ACanvas.Font.Style := [fsBold];
            ACanvas.Font.Color := CorAcento;
            ACanvas.TextOut(RCard.Left + Margem, RCard.Top + Max(4, Round(6 * Zoom)), 'ATOR EXTERNO');

            AltLinha := Max(12, ACanvas.TextHeight('Ag') + 2);
            ACanvas.Font.Size := Max(7, Round((TamanhoFonteBase - 0.3) * Zoom));
            ACanvas.Font.Style := [fsBold];
            ACanvas.Font.Color := CorTexto;
            TagTipo := Trim(No.Titulo);
            if TagTipo = '' then TagTipo := '(Ator externo)';
            TitLimpo := TruncarTextoComReticencias(ACanvas, TagTipo, (RCard.Right - RCard.Left) - Margem * 2);
            ACanvas.TextOut(RCard.Left + Margem, RCard.Top + Max(4, Round(6 * Zoom)) + AltLinha, TitLimpo);

            if (Trim(No.Descricao) <> '') and (Zoom >= 0.42) then
            begin
              ACanvas.Font.Size := Max(7, Round((TamanhoFonteBase - 1.2) * Zoom));
              ACanvas.Font.Style := [];
              Y1 := RCard.Top + Max(4, Round(6 * Zoom)) + AltLinha + Max(13, ACanvas.TextHeight('Ag') + 3);
              AltLinha := Max(11, ACanvas.TextHeight('Ag') + 2);
              MaxLinhasDesc := Max(1, (RCard.Bottom - 4 - Y1) div AltLinha);
              DesenharTextoQuebrado(
                ACanvas, '', Trim(No.Descricao),
                RCard.Left + Margem, Y1,
                (RCard.Right - RCard.Left) - Margem * 2,
                MaxLinhasDesc, AltLinha, CorTextoSec, CorTextoSec
              );
            end;
          finally
            RestaurarClipRect(ACanvas, SavedDC);
          end;
        end;
    end;

    // Selo visual (badge no canto superior direito, fora do clip)
    if (No.Selo <> soNenhum) and (Zoom >= 0.38) then
    begin
      SeloTxt := RotuloSeloOrganogramaCurto(No.Selo);
      CorSelo := CorSeloOrganograma(No.Selo, TemaEscuro);
      ACanvas.Font.Size := Max(7, Round((TamanhoFonteBase - 1.8) * Zoom));
      ACanvas.Font.Style := [fsBold];
      SeloW := LarguraTextoAC(ACanvas, SeloTxt) + Max(10, Round(12 * Zoom));
      SeloH := ACanvas.TextHeight('Ag') + Max(4, Round(5 * Zoom));
      RSelo := Rect(
        RCard.Right - SeloW + Max(4, Round(6 * Zoom)),
        RCard.Top - SeloH div 2,
        RCard.Right + Max(4, Round(6 * Zoom)),
        RCard.Top + SeloH - SeloH div 2
      );
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := CorSelo;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Color := CorFundo;
      ACanvas.Pen.Width := 1;
      ACanvas.RoundRect(RSelo.Left, RSelo.Top, RSelo.Right, RSelo.Bottom, SeloH, SeloH);

      ACanvas.Brush.Style := bsClear;
      ACanvas.Font.Color := clWhite;
      ACanvas.TextOut(
        RSelo.Left + (SeloW - LarguraTextoAC(ACanvas, SeloTxt)) div 2,
        RSelo.Top + (SeloH - ACanvas.TextHeight('Ag')) div 2,
        SeloTxt
      );
    end;

    // Alça de conexão "+" na borda direita quando selecionado ou em hover
    if (EhSel or EhHover) and (Zoom >= 0.45) then
    begin
      RaioAlca := Max(6, Round(ALCA_RAIO_WORLD * Zoom));
      AlcaX := RCard.Right;
      AlcaY := (RCard.Top + RCard.Bottom) div 2;
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := CorSelecao;
      ACanvas.Pen.Style := psSolid;
      ACanvas.Pen.Color := clWhite;
      ACanvas.Pen.Width := 2;
      ACanvas.Ellipse(AlcaX - RaioAlca, AlcaY - RaioAlca, AlcaX + RaioAlca, AlcaY + RaioAlca);

      ACanvas.Pen.Color := clWhite;
      ACanvas.Pen.Width := 2;
      ACanvas.Line(AlcaX - RaioAlca div 2, AlcaY, AlcaX + RaioAlca div 2 + 1, AlcaY);
      ACanvas.Line(AlcaX, AlcaY - RaioAlca div 2, AlcaX, AlcaY + RaioAlca div 2 + 1);
    end;
  end;
end;

{ TOrganogramaCanvas }

constructor TOrganogramaCanvas.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  DoubleBuffered := True;
  TabStop := True;
  FTemaEscuro := False;
  FMostrarGrade := True;
  FSnapGrade := True;
  FTamanhoGrade := 24;
  FTamanhoFonteBase := 10;
  FZoom := 1.0;
  FOffsetX := 24.0;
  FOffsetY := 24.0;
  FRotasSujas := True;
  ConstruirMenusContexto;
end;

destructor TOrganogramaCanvas.Destroy;
begin
  inherited Destroy;
end;

procedure TOrganogramaCanvas.ConstruirMenusContexto;
begin
  FPopNo := TPopupMenu.Create(Self);
  FMnuNoEditar := TMenuItem.Create(FPopNo);
  FMnuNoEditar.Caption := 'Editar nó...';
  FMnuNoEditar.OnClick := @MnuNoEditarClick;
  FPopNo.Items.Add(FMnuNoEditar);

  FMnuNoConectar := TMenuItem.Create(FPopNo);
  FMnuNoConectar.Caption := 'Conectar a outro nó...';
  FMnuNoConectar.OnClick := @MnuNoConectarClick;
  FPopNo.Items.Add(FMnuNoConectar);

  FMnuNoExcluir := TMenuItem.Create(FPopNo);
  FMnuNoExcluir.Caption := 'Remover nó';
  FMnuNoExcluir.OnClick := @MnuNoExcluirClick;
  FPopNo.Items.Add(FMnuNoExcluir);

  FPopAresta := TPopupMenu.Create(Self);
  FMnuArestaEditar := TMenuItem.Create(FPopAresta);
  FMnuArestaEditar.Caption := 'Editar seta...';
  FMnuArestaEditar.OnClick := @MnuArestaEditarClick;
  FPopAresta.Items.Add(FMnuArestaEditar);

  FMnuArestaInverter := TMenuItem.Create(FPopAresta);
  FMnuArestaInverter.Caption := 'Inverter direção';
  FMnuArestaInverter.OnClick := @MnuArestaInverterClick;
  FPopAresta.Items.Add(FMnuArestaInverter);

  FMnuArestaExcluir := TMenuItem.Create(FPopAresta);
  FMnuArestaExcluir.Caption := 'Remover seta';
  FMnuArestaExcluir.OnClick := @MnuArestaExcluirClick;
  FPopAresta.Items.Add(FMnuArestaExcluir);

  FPopFundo := TPopupMenu.Create(Self);
  FMnuFundoNovoNo := TMenuItem.Create(FPopFundo);
  FMnuFundoNovoNo.Caption := '+ Novo nó aqui...';
  FMnuFundoNovoNo.OnClick := @MnuFundoNovoNoClick;
  FPopFundo.Items.Add(FMnuFundoNovoNo);

  FMnuFundoOrganizar := TMenuItem.Create(FPopFundo);
  FMnuFundoOrganizar.Caption := 'Organizar em camadas';
  FMnuFundoOrganizar.OnClick := @MnuFundoOrganizarClick;
  FPopFundo.Items.Add(FMnuFundoOrganizar);

  FMnuFundoAjustar := TMenuItem.Create(FPopFundo);
  FMnuFundoAjustar.Caption := 'Ajustar tela';
  FMnuFundoAjustar.OnClick := @MnuFundoAjustarClick;
  FPopFundo.Items.Add(FMnuFundoAjustar);
end;

procedure TOrganogramaCanvas.SetCaso(AValue: TCaso);
begin
  FCaso := AValue;
  LimparSelecaoEInteracao;
  InvalidarRotas;
  Invalidate;
end;

procedure TOrganogramaCanvas.SetTemaEscuro(AValue: Boolean);
begin
  if FTemaEscuro = AValue then Exit;
  FTemaEscuro := AValue;
  Invalidate;
end;

procedure TOrganogramaCanvas.SetMostrarGrade(AValue: Boolean);
begin
  if FMostrarGrade = AValue then Exit;
  FMostrarGrade := AValue;
  Invalidate;
end;

procedure TOrganogramaCanvas.SetSnapGrade(AValue: Boolean);
begin
  FSnapGrade := AValue;
end;

procedure TOrganogramaCanvas.SetTamanhoFonteBase(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 8, 18);
  if FTamanhoFonteBase = AValue then Exit;
  FTamanhoFonteBase := AValue;
  Invalidate;
end;

procedure TOrganogramaCanvas.SetModoConectar(AValue: Boolean);
begin
  if FModoConectar = AValue then Exit;
  FModoConectar := AValue;
  if not FModoConectar then
  begin
    FConectandoOrigemId := '';
    FNoAlvoConexaoId := '';
    Cursor := crDefault;
  end
  else
    Cursor := crCross;
  if Assigned(FOnModoConectarAlterado) then
    FOnModoConectarAlterado(Self);
  Invalidate;
end;

function TOrganogramaCanvas.GetNoSelecionado: TNoOrganograma;
begin
  Result := nil;
  if (FCaso <> nil) and (FNoSelecionadoId <> '') then
    Result := FCaso.Organograma.BuscarNoPorId(FNoSelecionadoId);
end;

function TOrganogramaCanvas.GetArestaSelecionada: TArestaOrganograma;
begin
  Result := nil;
  if (FCaso <> nil) and (FArestaSelecionadaId <> '') then
    Result := FCaso.Organograma.BuscarArestaPorId(FArestaSelecionadaId);
end;

function TOrganogramaCanvas.ScreenToWorldX(SX: Integer): Double;
begin
  Result := (SX - FOffsetX) / FZoom;
end;

function TOrganogramaCanvas.ScreenToWorldY(SY: Integer): Double;
begin
  Result := (SY - FOffsetY) / FZoom;
end;

function TOrganogramaCanvas.WorldToScreenX(WX: Double): Integer;
begin
  Result := Round(WX * FZoom + FOffsetX);
end;

function TOrganogramaCanvas.WorldToScreenY(WY: Double): Integer;
begin
  Result := Round(WY * FZoom + FOffsetY);
end;

function TOrganogramaCanvas.CapturarSnap: string;
begin
  if Assigned(FOnCapturarSnapshot) then
    Result := FOnCapturarSnapshot()
  else
    Result := '';
end;

procedure TOrganogramaCanvas.RegistrarUndo(const SnapAnt: string);
begin
  if (SnapAnt <> '') and Assigned(FOnRegistrarUndo) then
    FOnRegistrarUndo(SnapAnt);
end;

procedure TOrganogramaCanvas.DispararAlterado;
begin
  if Assigned(FOnAlterado) then
    FOnAlterado(Self);
end;

procedure TOrganogramaCanvas.DispararSelecaoAlterada;
begin
  if Assigned(FOnSelecaoAlterada) then
    FOnSelecaoAlterada(Self);
end;

procedure TOrganogramaCanvas.InvalidarRotas;
begin
  FRotasSujas := True;
end;

procedure TOrganogramaCanvas.GarantirRotasCache;
var
  I, Total: Integer;
  Aresta: TArestaOrganograma;
begin
  if not FRotasSujas then Exit;
  FRotasSujas := False;
  if (FCaso = nil) or (FCaso.Organograma = nil) then
  begin
    SetLength(FRotasCache, 0);
    Exit;
  end;

  Total := FCaso.Organograma.Arestas.Count;
  SetLength(FRotasCache, Total);
  for I := 0 to Total - 1 do
  begin
    Aresta := FCaso.Organograma.Arestas[I];
    FRotasCache[I].ArestaId := Aresta.Id;
    FRotasCache[I].OrigemId := Aresta.OrigemId;
    FRotasCache[I].DestinoId := Aresta.DestinoId;
    FRotasCache[I].TipoSeta := Aresta.TipoSeta;
    FRotasCache[I].Rotulo := Aresta.Rotulo;
    CalcularPontosRotaOrganograma(FCaso, Aresta, FRotasCache[I].Pontos);
    FRotasCache[I].PontoMedio := PontoMedioPolilinha(FRotasCache[I].Pontos);
  end;
end;

function TOrganogramaCanvas.HitTestAlcaNo(SX, SY: Integer): TNoOrganograma;
var
  I, AX, AY, Raio: Integer;
  No: TNoOrganograma;
begin
  Result := nil;
  if (FCaso = nil) or (FZoom < 0.45) then Exit;
  Raio := Max(9, Round((ALCA_RAIO_WORLD + 3.0) * FZoom));
  for I := FCaso.Organograma.Nos.Count - 1 downto 0 do
  begin
    No := FCaso.Organograma.Nos[I];
    if (No.Id <> FNoSelecionadoId) and (No.Id <> FNoHoverId) then Continue;
    AX := WorldToScreenX(No.X + No.Largura);
    AY := WorldToScreenY(No.Y + No.Altura * 0.5);
    if Sqr(SX - AX) + Sqr(SY - AY) <= Sqr(Raio) then
      Exit(No);
  end;
end;

function TOrganogramaCanvas.HitTestNo(SX, SY: Integer): TNoOrganograma;
var
  I: Integer;
  WX, WY: Double;
  No: TNoOrganograma;
begin
  Result := nil;
  if FCaso = nil then Exit;
  WX := ScreenToWorldX(SX);
  WY := ScreenToWorldY(SY);
  for I := FCaso.Organograma.Nos.Count - 1 downto 0 do
  begin
    No := FCaso.Organograma.Nos[I];
    if (WX >= No.X) and (WX <= No.X + No.Largura) and
       (WY >= No.Y) and (WY <= No.Y + No.Altura) then
      Exit(No);
  end;
end;

function TOrganogramaCanvas.HitTestAresta(SX, SY: Integer): TArestaOrganograma;
var
  I, J: Integer;
  Dist, MelhorDist, Limiar: Double;
  AX, AY, BX, BY: Double;
  MelhorId: string;
begin
  Result := nil;
  if FCaso = nil then Exit;
  GarantirRotasCache;
  Limiar := 9.0;
  MelhorDist := Limiar + 1.0;
  MelhorId := '';

  for I := 0 to High(FRotasCache) do
  begin
    if Length(FRotasCache[I].Pontos) < 2 then Continue;
    for J := 0 to Length(FRotasCache[I].Pontos) - 2 do
    begin
      AX := FRotasCache[I].Pontos[J].X * FZoom + FOffsetX;
      AY := FRotasCache[I].Pontos[J].Y * FZoom + FOffsetY;
      BX := FRotasCache[I].Pontos[J + 1].X * FZoom + FOffsetX;
      BY := FRotasCache[I].Pontos[J + 1].Y * FZoom + FOffsetY;
      Dist := Sqrt(DistanciaPontoSegmentoSq(SX, SY, AX, AY, BX, BY));
      if (Dist <= Limiar) and (Dist < MelhorDist) then
      begin
        MelhorDist := Dist;
        MelhorId := FRotasCache[I].ArestaId;
      end;
    end;
  end;

  if MelhorId <> '' then
    Result := FCaso.Organograma.BuscarArestaPorId(MelhorId);
end;

procedure TOrganogramaCanvas.OrganizarEmCamadas;
var
  SnapAnt: string;
begin
  if (FCaso = nil) or (FCaso.Organograma.Nos.Count = 0) then Exit;
  SnapAnt := CapturarSnap;
  if OrganizarOrganogramaEmCamadas(FCaso) then
  begin
    InvalidarRotas;
    RegistrarUndo(SnapAnt);
    AjustarTela;
    DispararAlterado;
  end;
end;

procedure TOrganogramaCanvas.AjustarTela;
var
  I: Integer;
  MinX, MinY, MaxX, MaxY, W, H, Margem, ZX, ZY: Double;
  No: TNoOrganograma;
begin
  if (FCaso = nil) or (FCaso.Organograma.Nos.Count = 0) or (Width < 20) or (Height < 20) then
  begin
    FZoom := 1.0;
    FOffsetX := 24.0;
    FOffsetY := 24.0;
    Invalidate;
    Exit;
  end;

  MinX := 1e18; MinY := 1e18;
  MaxX := -1e18; MaxY := -1e18;
  for I := 0 to FCaso.Organograma.Nos.Count - 1 do
  begin
    No := FCaso.Organograma.Nos[I];
    if No.X < MinX then MinX := No.X;
    if No.Y < MinY then MinY := No.Y;
    if No.X + No.Largura > MaxX then MaxX := No.X + No.Largura;
    if No.Y + No.Altura > MaxY then MaxY := No.Y + No.Altura;
  end;

  W := Max(120.0, MaxX - MinX);
  H := Max(100.0, MaxY - MinY);
  Margem := 48.0;
  ZX := (Width - Margem * 2.0) / W;
  ZY := (Height - Margem * 2.0) / H;
  FZoom := EnsureRange(Min(ZX, ZY), 0.30, 1.35);
  FOffsetX := (Width - W * FZoom) * 0.5 - MinX * FZoom;
  FOffsetY := (Height - H * FZoom) * 0.5 - MinY * FZoom;
  Invalidate;
end;

procedure TOrganogramaCanvas.ZoomIn;
var
  CX, CY, WX, WY: Double;
begin
  CX := Width * 0.5;
  CY := Height * 0.5;
  WX := ScreenToWorldX(Round(CX));
  WY := ScreenToWorldY(Round(CY));
  FZoom := EnsureRange(FZoom * 1.15, 0.25, 2.50);
  FOffsetX := CX - WX * FZoom;
  FOffsetY := CY - WY * FZoom;
  Invalidate;
end;

procedure TOrganogramaCanvas.ZoomOut;
var
  CX, CY, WX, WY: Double;
begin
  CX := Width * 0.5;
  CY := Height * 0.5;
  WX := ScreenToWorldX(Round(CX));
  WY := ScreenToWorldY(Round(CY));
  FZoom := EnsureRange(FZoom / 1.15, 0.25, 2.50);
  FOffsetX := CX - WX * FZoom;
  FOffsetY := CY - WY * FZoom;
  Invalidate;
end;

procedure TOrganogramaCanvas.ResetZoom;
begin
  FZoom := 1.0;
  FOffsetX := 24.0;
  FOffsetY := 24.0;
  Invalidate;
end;

procedure TOrganogramaCanvas.LimparSelecaoEInteracao;
begin
  FNoSelecionadoId := '';
  FArestaSelecionadaId := '';
  FNoHoverId := '';
  FArrastandoNo := False;
  FNoArrastadoId := '';
  FPanning := False;
  FConectandoArrasto := False;
  FConectandoOrigemId := '';
  FNoAlvoConexaoId := '';
  if FModoConectar then
    SetModoConectar(False);
  Cursor := crDefault;
  DispararSelecaoAlterada;
end;

procedure TOrganogramaCanvas.ObterCentroVisivelWorld(out WX, WY: Double);
begin
  if (Width > 20) and (Height > 20) then
  begin
    WX := ScreenToWorldX(Width div 2) - LARGURA_NO_ORGANOGRAMA * 0.5;
    WY := ScreenToWorldY(Height div 2) - ALTURA_NO_ORGANOGRAMA * 0.5;
  end
  else
  begin
    WX := 80.0;
    WY := 80.0;
  end;
end;

procedure TOrganogramaCanvas.IniciarModoConectar(Origem: TNoOrganograma = nil);
begin
  FModoConectar := True;
  if Origem <> nil then
    FConectandoOrigemId := Origem.Id
  else
    FConectandoOrigemId := '';
  FNoAlvoConexaoId := '';
  Cursor := crCross;
  if Assigned(FOnModoConectarAlterado) then
    FOnModoConectarAlterado(Self);
  Invalidate;
end;

procedure TOrganogramaCanvas.CancelarModoConectar;
begin
  FConectandoArrasto := False;
  FConectandoOrigemId := '';
  FNoAlvoConexaoId := '';
  if FModoConectar then
    SetModoConectar(False)
  else
  begin
    Cursor := crDefault;
    Invalidate;
  end;
end;

function TOrganogramaCanvas.RemoverSelecao: Boolean;
var
  SnapAnt: string;
begin
  Result := False;
  if FCaso = nil then Exit;

  if FArestaSelecionadaId <> '' then
  begin
    if FCaso.Organograma.BuscarArestaPorId(FArestaSelecionadaId) <> nil then
    begin
      SnapAnt := CapturarSnap;
      FCaso.Organograma.RemoverArestaPorId(FArestaSelecionadaId);
      FArestaSelecionadaId := '';
      InvalidarRotas;
      RegistrarUndo(SnapAnt);
      DispararSelecaoAlterada;
      DispararAlterado;
      Invalidate;
      Exit(True);
    end;
  end;

  if FNoSelecionadoId <> '' then
  begin
    if FCaso.Organograma.BuscarNoPorId(FNoSelecionadoId) <> nil then
    begin
      SnapAnt := CapturarSnap;
      FCaso.Organograma.RemoverNoPorId(FNoSelecionadoId);
      FNoSelecionadoId := '';
      InvalidarRotas;
      RegistrarUndo(SnapAnt);
      DispararSelecaoAlterada;
      DispararAlterado;
      Invalidate;
      Exit(True);
    end;
  end;
end;

function TOrganogramaCanvas.InverterArestaSelecionada: Boolean;
var
  Aresta: TArestaOrganograma;
  SnapAnt, TempId: string;
begin
  Result := False;
  Aresta := GetArestaSelecionada;
  if Aresta = nil then Exit;
  SnapAnt := CapturarSnap;
  TempId := Aresta.OrigemId;
  Aresta.OrigemId := Aresta.DestinoId;
  Aresta.DestinoId := TempId;
  InvalidarRotas;
  RegistrarUndo(SnapAnt);
  DispararAlterado;
  Invalidate;
  Result := True;
end;

procedure TOrganogramaCanvas.SelecionarNoPorId(const AId: string);
begin
  FNoSelecionadoId := AId;
  FArestaSelecionadaId := '';
  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TOrganogramaCanvas.SelecionarArestaPorId(const AId: string);
begin
  FArestaSelecionadaId := AId;
  FNoSelecionadoId := '';
  DispararSelecaoAlterada;
  Invalidate;
end;

procedure TOrganogramaCanvas.Paint;
var
  OrigNo: TNoOrganograma;
  SX, SY, EX, EY: Double;
  CorPrev: TColor;
  MsgTopo: string;
  WMsg: Integer;
begin
  GarantirRotasCache;
  RenderizarOrganogramaEmCanvas(
    Canvas, FCaso, FOffsetX, FOffsetY, FZoom,
    FTemaEscuro, FMostrarGrade, FTamanhoGrade,
    Width, Height,
    FNoSelecionadoId, FArestaSelecionadaId, FNoHoverId, FNoAlvoConexaoId,
    FTamanhoFonteBase, FRotasCache, True
  );

  // Linha de prévia durante conexão
  if (FConectandoArrasto or (FModoConectar and (FConectandoOrigemId <> ''))) and (FCaso <> nil) then
  begin
    OrigNo := FCaso.Organograma.BuscarNoPorId(FConectandoOrigemId);
    if OrigNo <> nil then
    begin
      SX := OrigNo.X + OrigNo.Largura;
      SY := OrigNo.Y + OrigNo.Altura * 0.5;
      EX := ScreenToWorldX(FMouseAtualX);
      EY := ScreenToWorldY(FMouseAtualY);
      if FTemaEscuro then CorPrev := $00F0B866 else CorPrev := $00D86F1D;
      DesenharSetaBezier(
        Canvas, SX, SY, SX + 50, SY, EX - 50, EY, EX, EY,
        FOffsetX, FOffsetY, FZoom, CorPrev, 2, psDash
      );
    end;
  end;

  // Faixa de dica quando em modo conectar por clique
  if FModoConectar then
  begin
    if FConectandoOrigemId = '' then
      MsgTopo := 'Modo conectar: clique no nó de ORIGEM (Esc cancela)'
    else
      MsgTopo := 'Modo conectar: agora clique no nó de DESTINO (Esc cancela)';
    Canvas.Font.Size := Max(8, FTamanhoFonteBase - 1);
    Canvas.Font.Style := [fsBold];
    WMsg := LarguraTextoAC(Canvas, MsgTopo) + 24;
    if FTemaEscuro then
      Canvas.Brush.Color := $003C2F24
    else
      Canvas.Brush.Color := $00FFF3E0;
    Canvas.Brush.Style := bsSolid;
    Canvas.Pen.Color := $00D86F1D;
    Canvas.Pen.Width := 1;
    Canvas.RoundRect(12, 10, 12 + WMsg, 36, 8, 8);
    Canvas.Brush.Style := bsClear;
    if FTemaEscuro then
      Canvas.Font.Color := $00FCEBD8
    else
      Canvas.Font.Color := $006E3A0D;
    Canvas.TextOut(24, 15, MsgTopo);
  end;
end;

procedure TOrganogramaCanvas.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  NoAlca, NoHit, NoOrig: TNoOrganograma;
  ArestaHit: TArestaOrganograma;
  PtTela: TPoint;
begin
  inherited MouseDown(Button, Shift, X, Y);
  SetFocus;
  FMouseAtualX := X;
  FMouseAtualY := Y;

  if FCaso = nil then Exit;

  if Button = mbRight then
  begin
    if FModoConectar or FConectandoArrasto then
    begin
      CancelarModoConectar;
      Exit;
    end;
    PtTela := ClientToScreen(Point(X, Y));
    NoHit := HitTestNo(X, Y);
    if NoHit <> nil then
    begin
      FNoSelecionadoId := NoHit.Id;
      FArestaSelecionadaId := '';
      DispararSelecaoAlterada;
      Invalidate;
      FPopNo.PopUp(PtTela.X, PtTela.Y);
      Exit;
    end;
    ArestaHit := HitTestAresta(X, Y);
    if ArestaHit <> nil then
    begin
      FArestaSelecionadaId := ArestaHit.Id;
      FNoSelecionadoId := '';
      DispararSelecaoAlterada;
      Invalidate;
      FPopAresta.PopUp(PtTela.X, PtTela.Y);
      Exit;
    end;
    FPopupWorldX := ScreenToWorldX(X) - LARGURA_NO_ORGANOGRAMA * 0.5;
    FPopupWorldY := ScreenToWorldY(Y) - ALTURA_NO_ORGANOGRAMA * 0.5;
    FPopFundo.PopUp(PtTela.X, PtTela.Y);
    Exit;
  end;

  if Button = mbMiddle then
  begin
    FPanning := True;
    FPanInicioX := X;
    FPanInicioY := Y;
    FPanOffsetInicialX := FOffsetX;
    FPanOffsetInicialY := FOffsetY;
    Cursor := crSizeAll;
    Exit;
  end;

  if Button <> mbLeft then Exit;

  // Modo conectar por 2 cliques
  if FModoConectar then
  begin
    NoHit := HitTestNo(X, Y);
    if NoHit = nil then
    begin
      CancelarModoConectar;
      Exit;
    end;
    if FConectandoOrigemId = '' then
    begin
      FConectandoOrigemId := NoHit.Id;
      FNoSelecionadoId := NoHit.Id;
      FArestaSelecionadaId := '';
      DispararSelecaoAlterada;
      Invalidate;
    end
    else
    begin
      NoOrig := FCaso.Organograma.BuscarNoPorId(FConectandoOrigemId);
      CancelarModoConectar;
      if (NoOrig <> nil) and (NoOrig.Id <> NoHit.Id) and Assigned(FOnConectarNos) then
        FOnConectarNos(Self, NoOrig, NoHit);
    end;
    Exit;
  end;

  // 1. Alça de conexão "+"
  NoAlca := HitTestAlcaNo(X, Y);
  if NoAlca <> nil then
  begin
    FConectandoArrasto := True;
    FConectandoOrigemId := NoAlca.Id;
    FNoAlvoConexaoId := '';
    FNoSelecionadoId := NoAlca.Id;
    FArestaSelecionadaId := '';
    Cursor := crCross;
    DispararSelecaoAlterada;
    Invalidate;
    Exit;
  end;

  // 2. Clique em nó -> seleciona e prepara arrasto
  NoHit := HitTestNo(X, Y);
  if NoHit <> nil then
  begin
    FNoSelecionadoId := NoHit.Id;
    FArestaSelecionadaId := '';
    FArrastandoNo := True;
    FNoArrastadoId := NoHit.Id;
    FArrastoOffsetWorldX := ScreenToWorldX(X) - NoHit.X;
    FArrastoOffsetWorldY := ScreenToWorldY(Y) - NoHit.Y;
    FArrastoMoveu := False;
    FEstadoAntesArrasto := CapturarSnap;
    Cursor := crSizeAll;
    DispararSelecaoAlterada;
    Invalidate;
    Exit;
  end;

  // 3. Clique em aresta
  ArestaHit := HitTestAresta(X, Y);
  if ArestaHit <> nil then
  begin
    FArestaSelecionadaId := ArestaHit.Id;
    FNoSelecionadoId := '';
    DispararSelecaoAlterada;
    Invalidate;
    Exit;
  end;

  // 4. Fundo vazio -> limpa seleção e inicia pan
  FNoSelecionadoId := '';
  FArestaSelecionadaId := '';
  DispararSelecaoAlterada;
  FPanning := True;
  FPanInicioX := X;
  FPanInicioY := Y;
  FPanOffsetInicialX := FOffsetX;
  FPanOffsetInicialY := FOffsetY;
  Cursor := crSizeAll;
  Invalidate;
end;

procedure TOrganogramaCanvas.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  No, NoHover: TNoOrganograma;
  NovoX, NovoY: Double;
  NovoAlvoId, NovoHoverId: string;
begin
  inherited MouseMove(Shift, X, Y);
  FMouseAtualX := X;
  FMouseAtualY := Y;

  if FPanning then
  begin
    FOffsetX := FPanOffsetInicialX + (X - FPanInicioX);
    FOffsetY := FPanOffsetInicialY + (Y - FPanInicioY);
    Invalidate;
    Exit;
  end;

  if FConectandoArrasto or (FModoConectar and (FConectandoOrigemId <> '')) then
  begin
    NoHover := HitTestNo(X, Y);
    if (NoHover <> nil) and (NoHover.Id <> FConectandoOrigemId) then
      NovoAlvoId := NoHover.Id
    else
      NovoAlvoId := '';
    if NovoAlvoId <> FNoAlvoConexaoId then
      FNoAlvoConexaoId := NovoAlvoId;
    Invalidate;
    Exit;
  end;

  if FArrastandoNo and (FCaso <> nil) then
  begin
    No := FCaso.Organograma.BuscarNoPorId(FNoArrastadoId);
    if No <> nil then
    begin
      NovoX := ScreenToWorldX(X) - FArrastoOffsetWorldX;
      NovoY := ScreenToWorldY(Y) - FArrastoOffsetWorldY;
      if FSnapGrade and FMostrarGrade and (FTamanhoGrade >= 8) then
      begin
        NovoX := Round(NovoX / FTamanhoGrade) * FTamanhoGrade;
        NovoY := Round(NovoY / FTamanhoGrade) * FTamanhoGrade;
      end;
      if (Abs(NovoX - No.X) > 0.5) or (Abs(NovoY - No.Y) > 0.5) then
      begin
        No.X := NovoX;
        No.Y := NovoY;
        FArrastoMoveu := True;
        InvalidarRotas;
        Invalidate;
      end;
    end;
    Exit;
  end;

  // Hover normal
  NoHover := HitTestNo(X, Y);
  if NoHover <> nil then
    NovoHoverId := NoHover.Id
  else if HitTestAlcaNo(X, Y) <> nil then
    NovoHoverId := HitTestAlcaNo(X, Y).Id
  else
    NovoHoverId := '';

  if NovoHoverId <> FNoHoverId then
  begin
    FNoHoverId := NovoHoverId;
    Invalidate;
  end;

  if not FModoConectar then
  begin
    if HitTestAlcaNo(X, Y) <> nil then
      Cursor := crCross
    else if (NoHover <> nil) or (HitTestAresta(X, Y) <> nil) then
      Cursor := crHandPoint
    else
      Cursor := crDefault;
  end;
end;

procedure TOrganogramaCanvas.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  NoOrig, NoDest: TNoOrganograma;
begin
  inherited MouseUp(Button, Shift, X, Y);

  if FPanning then
  begin
    FPanning := False;
    Cursor := crDefault;
    Exit;
  end;

  if FConectandoArrasto then
  begin
    FConectandoArrasto := False;
    Cursor := crDefault;
    NoOrig := nil;
    if FCaso <> nil then
      NoOrig := FCaso.Organograma.BuscarNoPorId(FConectandoOrigemId);
    NoDest := HitTestNo(X, Y);
    FConectandoOrigemId := '';
    FNoAlvoConexaoId := '';
    Invalidate;
    if (NoOrig <> nil) and (NoDest <> nil) and (NoOrig.Id <> NoDest.Id) and Assigned(FOnConectarNos) then
      FOnConectarNos(Self, NoOrig, NoDest);
    Exit;
  end;

  if FArrastandoNo then
  begin
    FArrastandoNo := False;
    FNoArrastadoId := '';
    Cursor := crDefault;
    if FArrastoMoveu then
    begin
      RegistrarUndo(FEstadoAntesArrasto);
      DispararAlterado;
    end;
    FEstadoAntesArrasto := '';
    FArrastoMoveu := False;
  end;
end;

procedure TOrganogramaCanvas.DblClick;
var
  Pt: TPoint;
  NoHit: TNoOrganograma;
  ArestaHit: TArestaOrganograma;
begin
  inherited DblClick;
  if FCaso = nil then Exit;
  Pt := ScreenToClient(Mouse.CursorPos);

  NoHit := HitTestNo(Pt.X, Pt.Y);
  if NoHit <> nil then
  begin
    FNoSelecionadoId := NoHit.Id;
    FArestaSelecionadaId := '';
    DispararSelecaoAlterada;
    if Assigned(FOnEditarNo) then
      FOnEditarNo(Self, NoHit);
    Exit;
  end;

  ArestaHit := HitTestAresta(Pt.X, Pt.Y);
  if ArestaHit <> nil then
  begin
    FArestaSelecionadaId := ArestaHit.Id;
    FNoSelecionadoId := '';
    DispararSelecaoAlterada;
    if Assigned(FOnEditarAresta) then
      FOnEditarAresta(Self, ArestaHit);
    Exit;
  end;

  if Assigned(FOnCriarNoEm) then
    FOnCriarNoEm(
      Self,
      ScreenToWorldX(Pt.X) - LARGURA_NO_ORGANOGRAMA * 0.5,
      ScreenToWorldY(Pt.Y) - ALTURA_NO_ORGANOGRAMA * 0.5
    );
end;

function TOrganogramaCanvas.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
var
  WX, WY, Fator: Double;
begin
  Result := True;
  WX := ScreenToWorldX(MousePos.X);
  WY := ScreenToWorldY(MousePos.Y);
  if WheelDelta > 0 then
    Fator := 1.12
  else
    Fator := 1.0 / 1.12;
  FZoom := EnsureRange(FZoom * Fator, 0.25, 2.50);
  FOffsetX := MousePos.X - WX * FZoom;
  FOffsetY := MousePos.Y - WY * FZoom;
  Invalidate;
end;

procedure TOrganogramaCanvas.KeyDown(var Key: Word; Shift: TShiftState);
var
  No: TNoOrganograma;
  Aresta: TArestaOrganograma;
begin
  inherited KeyDown(Key, Shift);

  if (Key = VK_ESCAPE) and (FModoConectar or FConectandoArrasto) then
  begin
    CancelarModoConectar;
    Key := 0;
    Exit;
  end;

  if Key = VK_DELETE then
  begin
    if RemoverSelecao then
      Key := 0;
    Exit;
  end;

  if Key = VK_RETURN then
  begin
    No := GetNoSelecionado;
    if (No <> nil) and Assigned(FOnEditarNo) then
    begin
      FOnEditarNo(Self, No);
      Key := 0;
      Exit;
    end;
    Aresta := GetArestaSelecionada;
    if (Aresta <> nil) and Assigned(FOnEditarAresta) then
    begin
      FOnEditarAresta(Self, Aresta);
      Key := 0;
    end;
  end;
end;

procedure TOrganogramaCanvas.MnuNoEditarClick(Sender: TObject);
var
  No: TNoOrganograma;
begin
  No := GetNoSelecionado;
  if (No <> nil) and Assigned(FOnEditarNo) then
    FOnEditarNo(Self, No);
end;

procedure TOrganogramaCanvas.MnuNoConectarClick(Sender: TObject);
var
  No: TNoOrganograma;
begin
  No := GetNoSelecionado;
  if No <> nil then
    IniciarModoConectar(No);
end;

procedure TOrganogramaCanvas.MnuNoExcluirClick(Sender: TObject);
begin
  RemoverSelecao;
end;

procedure TOrganogramaCanvas.MnuArestaEditarClick(Sender: TObject);
var
  Aresta: TArestaOrganograma;
begin
  Aresta := GetArestaSelecionada;
  if (Aresta <> nil) and Assigned(FOnEditarAresta) then
    FOnEditarAresta(Self, Aresta);
end;

procedure TOrganogramaCanvas.MnuArestaInverterClick(Sender: TObject);
begin
  InverterArestaSelecionada;
end;

procedure TOrganogramaCanvas.MnuArestaExcluirClick(Sender: TObject);
begin
  RemoverSelecao;
end;

procedure TOrganogramaCanvas.MnuFundoNovoNoClick(Sender: TObject);
begin
  if Assigned(FOnCriarNoEm) then
    FOnCriarNoEm(Self, FPopupWorldX, FPopupWorldY);
end;

procedure TOrganogramaCanvas.MnuFundoOrganizarClick(Sender: TObject);
begin
  OrganizarEmCamadas;
end;

procedure TOrganogramaCanvas.MnuFundoAjustarClick(Sender: TObject);
begin
  AjustarTela;
end;

end.
